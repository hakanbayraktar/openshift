#!/usr/bin/env bash
#
# verify-ntp.sh - check the NTP service the cluster nodes will use
# (LAB-18-03, LAB-18-06, LAB-18-13).
#
# Purpose:
#   Query mode (default, from any host on the node network):
#     - asks the NTP server for the time once with "chronyd -Q" (measure
#       the offset only, never set the clock) and reports the offset
#   Local checks on the helper (--local):
#     - chronyd active, synchronised to an upstream source (chronyc tracking)
#     - /etc/chrony.conf serves the machine network ("allow" line)
#     - firewalld lets NTP in, in the zone that handles the node traffic
#       (source zone of MACHINE_NETWORK, else the zone of the interface that
#       carries NTP_SERVER, else the default zone; --zone overrides)
#
# Clock skew breaks certificate validation and etcd; the threshold used here
# for a WARN is 1 second, for a FAIL 5 seconds. These are lab thresholds,
# not product limits.
#
# Usage:
#   verify-ntp.sh [--env FILE] [--server IP] [--local] [--zone ZONE]
#   verify-ntp.sh --help
#
# Read-only: never changes the clock or the chrony configuration.
# Requirements: chrony (chronyd, chronyc), awk.
#
# Exit codes: 0 all checks passed (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-m18.sh
. "${SCRIPT_DIR}/lib-m18.sh"

usage() {
  cat <<'EOF'
verify-ntp.sh - check the NTP server used by the cluster nodes

Usage:
  verify-ntp.sh [options]

Options:
  --env FILE    cluster.env file with the IP/DNS plan (see verify-dns.sh).
  --server IP   NTP server to query. Default: NTP_SERVER from the env file.
  --local       Also check chronyd on this host as an NTP server (run on the
                helper; firewalld check needs sudo).
  --zone ZONE   firewalld zone to check with --local. Default: the zone
                firewalld uses for MACHINE_NETWORK -> NTP_SERVER traffic
                (source binding, else interface of NTP_SERVER, else the
                default zone).
  -h, --help    Show this help and exit.

Query mode uses "chronyd -Q", which prints the offset and never sets the
clock. Offset > 1 s gives WARN, > 5 s gives FAIL (lab thresholds).
Read-only. Exit codes: 0 passed (warnings allowed), 1 a check failed,
2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'verify-ntp.sh --help' for usage." >&2
  exit 2
}

ENV_FILE=""
SERVER=""
LOCAL=0
ZONE=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --env) [ "$#" -ge 2 ] || die_usage "--env needs a file"; ENV_FILE="$2"; shift 2 ;;
    --server) [ "$#" -ge 2 ] || die_usage "--server needs an IP"; SERVER="$2"; shift 2 ;;
    --local) LOCAL=1; shift ;;
    --zone) [ "$#" -ge 2 ] || die_usage "--zone needs a zone name"; ZONE="$2"; shift 2 ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done

load_env "$(resolve_env_file "${ENV_FILE}")" || exit 2
require_vars NTP_SERVER
SERVER="${SERVER:-${NTP_SERVER}}"

# ---- Query the server --------------------------------------------------------
section "NTP server ${SERVER}"
if have chronyd; then
  # -Q: query only, print the offset, do not set the clock; -d: stay in the
  # foreground and log to the terminal; -t: give up after 10 s.
  # chronyd reports "System clock wrong by <seconds> seconds (ignored)".
  # Checked on RHEL 10.3 (chrony 4.8): runs as a normal user next to an
  # active chronyd and prints exactly that message.
  if out="$(chronyd -Q -d -t 10 "server ${SERVER} iburst maxsamples 1" 2>&1)"; then
    offset="$(printf '%s\n' "${out}" | sed -n 's/.*wrong by \([-+]*[0-9.]*\) seconds.*/\1/p' | head -n 1)"
    if [ -z "${offset}" ]; then
      fail "no offset in the chronyd -Q output: ${out}"
    else
      abs="$(printf '%s\n' "${offset}" | awk '{v=$1; if (v<0) v=-v; print v}')"
      if awk -v a="${abs}" 'BEGIN{exit !(a>5)}'; then
        fail "offset to ${SERVER}: ${offset} s (more than 5 s)"
      elif awk -v a="${abs}" 'BEGIN{exit !(a>1)}'; then
        warn "offset to ${SERVER}: ${offset} s (more than 1 s)"
      else
        pass "offset to ${SERVER}: ${offset} s"
      fi
    fi
  else
    # Keep only chronyd's last meaningful line (e.g. "Timeout reached").
    reason="$(printf '%s\n' "${out}" | grep -v 'chronyd exiting' | tail -n 1 | sed 's/^[0-9T:.-]*Z //')"
    fail "no NTP answer from ${SERVER} (${reason:-no output}; chronyd running there? 'allow' line? firewalld ntp open?)"
  fi
else
  warn "chronyd not found on this host; cannot query ${SERVER} (dnf install chrony)"
fi

# ---- Local server checks -----------------------------------------------------
if [ "${LOCAL}" -eq 1 ]; then
  section "chronyd on this host"
  if have systemctl && systemctl is-active --quiet chronyd; then
    pass "chronyd.service is active"
  else
    fail "chronyd.service is not active"
  fi

  if have chronyc; then
    tracking="$(chronyc -n tracking 2>/dev/null || true)"
    leap="$(printf '%s\n' "${tracking}" | awk -F': ' '/^Leap status/ {print $2}')"
    stratum="$(printf '%s\n' "${tracking}" | awk -F': ' '/^Stratum/ {print $2}')"
    if [ "${leap}" = "Normal" ]; then
      pass "synchronised (stratum ${stratum:-?})"
    else
      warn "not synchronised to an upstream source (Leap status: ${leap:-unknown}); nodes still get time if 'local stratum' is set"
    fi
    info "sources:"
    chronyc -n sources 2>/dev/null | sed 's/^/      /' || true
  else
    fail "chronyc not found"
  fi

  if [ -r /etc/chrony.conf ]; then
    if grep -Eq '^[[:space:]]*allow([[:space:]]|$)' /etc/chrony.conf; then
      pass "/etc/chrony.conf has an 'allow' line: $(grep -E '^[[:space:]]*allow' /etc/chrony.conf | head -n 1)"
    else
      fail "/etc/chrony.conf has no 'allow' line; chronyd does not serve other hosts"
    fi
  else
    warn "/etc/chrony.conf not readable"
  fi

  if have firewall-cmd && is_root; then
    if ! firewall-cmd --state >/dev/null 2>&1; then
      warn "firewalld is not running; the lab expects it running with explicit rules"
    else
      zone="${ZONE:-$(fw_zone_for "${MACHINE_NETWORK:-}" "${SERVER}")}"
      if fw_allows "${zone}" ntp 123/udp; then
        if fw_accepts_all "${zone}"; then
          pass "firewalld zone ${zone} accepts all traffic (target ACCEPT, no reject rule), NTP included"
        else
          pass "firewalld zone ${zone} opens ntp (123/udp)"
        fi
      else
        fail "firewalld zone ${zone}: ntp (123/udp) not open (sudo firewall-cmd --permanent --zone=${zone} --add-service=ntp; sudo firewall-cmd --reload)"
      fi
    fi
  else
    info "firewalld check skipped (needs firewall-cmd and root)"
  fi
fi

summary "verify-ntp"
