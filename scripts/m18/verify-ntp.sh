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
#     - firewalld opens the ntp service
#
# Clock skew breaks certificate validation and etcd; the threshold used here
# for a WARN is 1 second, for a FAIL 5 seconds. These are lab thresholds,
# not product limits.
#
# Usage:
#   verify-ntp.sh [--env FILE] [--server IP] [--local]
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
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --env) [ "$#" -ge 2 ] || die_usage "--env needs a file"; ENV_FILE="$2"; shift 2 ;;
    --server) [ "$#" -ge 2 ] || die_usage "--server needs an IP"; SERVER="$2"; shift 2 ;;
    --local) LOCAL=1; shift ;;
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
  # verify: on RHEL 10 that "chronyd -Q" runs next to an active chronyd as a
  # normal user (the man page says -Q disables server ports and needs no
  # root) and that the message text above is unchanged.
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
    fail "no NTP answer from ${SERVER} (chronyd running there? 'allow' line? firewalld ntp open?): ${out}"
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
    if firewall-cmd --list-services 2>/dev/null | tr ' ' '\n' | grep -qx ntp; then
      pass "firewalld opens the ntp service (default zone)"
    else
      fail "firewalld: ntp service not open in the default zone"
    fi
  else
    info "firewalld check skipped (needs firewall-cmd and root)"
  fi
fi

summary "verify-ntp"
