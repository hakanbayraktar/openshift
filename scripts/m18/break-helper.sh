#!/usr/bin/env bash
#
# break-helper.sh - inject one reversible LAB-18-13 fault into the M18 helper.
#
# Purpose:
#   Applies exactly one fault card of LAB-18-13 (appendix A, plus the api-int
#   fault of LAB-18-06) and records what restore-helper.sh needs to undo it
#   surgically (only the changed line or setting is reverted):
#     ptr        card 1   PTR of 192.168.100.12 points to master2 (BIND)
#     api-int    18-06 A  api-int.ocp A record commented out (BIND or dnsmasq)
#     lb-port    card 2A  22623/tcp removed from the RUNTIME firewalld zone
#     lb-selinux card 2B  SELinux boolean haproxy_connect_any off + restart
#     backend    -        fake worker0 HTTP servers of LAB-18-04 stopped
#                         (fake-backend.sh must be set up; ingress 1 of 2 DOWN)
#     ntp-allow  card 3B  chrony 'allow' line commented out (safe on crc-host)
#     clock      card 3A  chronyd stopped and the clock set 15 minutes ahead;
#                         ONLY with --dedicated-helper and never on a host
#                         that has OpenShift Local (crc)
#     random              one applicable fault, the choice is not shown
#                         (clock is a candidate only with --dedicated-helper)
#   It never disables SELinux or firewalld and never stops named/dnsmasq.
#
# Usage:
#   sudo break-helper.sh FAULT                  show the plan only (default)
#   sudo break-helper.sh FAULT --confirm        apply after typing "break"
#   sudo break-helper.sh clock --dedicated-helper --confirm
#   break-helper.sh --help
#
# Undo:  sudo restore-helper.sh --apply
#
# State: /root/.local/state/m18-helper/ (root's home; directory 700, files 600)
#   fault.state   KEY=VALUE record read by restore-helper.sh
#   *.before      copy of each changed file (for diff only)
#   Reading this directory before the diagnosis spoils the challenge.
#
# Safety: one fault at a time; refuses while a fault is recorded. Plan-only
# without --confirm; --confirm also asks for the word "break" on the terminal.
#
# Requirements: RHEL 10 helper built in LAB-18-02..04 (zone files
# /var/named/lab.example.com.zone and /var/named/100.168.192.in-addr.arpa.zone,
# or /etc/dnsmasq.d/ocp-dns.conf; firewalld; haproxy; chrony), root (sudo).
#
# Exit codes: 0 plan shown or fault applied, 1 error or refused,
#             2 usage error, 3 not supported.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly REPO_ROOT="${SCRIPT_DIR}/../.."
readonly FAKE_BACKEND="${REPO_ROOT}/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-04/fake-backend.sh"
readonly FWD_ZONE="/var/named/lab.example.com.zone"
readonly REV_ZONE="/var/named/100.168.192.in-addr.arpa.zone"
readonly DNSMASQ_CONF="/etc/dnsmasq.d/ocp-dns.conf"
readonly CHRONY_CONF="/etc/chrony.conf"
readonly MCS_PORT="22623/tcp"
readonly EXIT_UNSUPPORTED=3
readonly ALL_FAULTS="ptr api-int lb-port lb-selinux backend ntp-allow clock"

usage() {
  cat <<'EOF'
break-helper.sh - inject one reversible LAB-18-13 fault into the M18 helper

Usage:
  sudo break-helper.sh FAULT [--dedicated-helper] [--confirm]
  break-helper.sh -h | --help

FAULT:
  ptr          Card 1: PTR of 192.168.100.12 -> master2 (BIND).
  api-int      LAB-18-06 fault A: api-int.ocp A record commented out.
  lb-port      Card 2A: 22623/tcp removed from the runtime firewalld zone.
  lb-selinux   Card 2B: haproxy_connect_any off, haproxy restarted.
  backend      Fake worker0 HTTP servers (LAB-18-04 fake-backend.sh) stopped.
  ntp-allow    Card 3B: chrony 'allow' line commented out (safe on crc-host).
  clock        Card 3A: chronyd stopped, clock +15 min. Needs --dedicated-helper;
               refused on a host with OpenShift Local (crc).
  random       One applicable fault; the choice is not shown.

Options:
  --dedicated-helper  This VM is a throw-away helper with no cluster and no
                      OpenShift Local; allows the clock fault.
  --confirm           Apply the fault. You are asked to type "break" first.
                      Without --confirm only the plan is shown.
  -h, --help          Show this help and exit.

Undo with:  sudo restore-helper.sh --apply
State: /root/.local/state/m18-helper/ (do not read it before the diagnosis).
Never disables SELinux or firewalld. One fault at a time.
Exit codes: 0 plan shown or fault applied, 1 error or refused, 2 usage error,
3 not supported.
EOF
}

info() { printf '%s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
die_usage() {
  printf 'ERROR: %s\n' "$*" >&2
  echo "Run 'break-helper.sh --help' for usage." >&2
  exit 2
}
have() { command -v "$1" >/dev/null 2>&1; }

FAULT=""
CONFIRM=0
DEDICATED=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --confirm) CONFIRM=1; shift ;;
    --dedicated-helper) DEDICATED=1; shift ;;
    ptr|api-int|lb-port|lb-selinux|backend|ntp-allow|clock|random)
      [ -z "${FAULT}" ] || die_usage "only one FAULT allowed"
      FAULT="$1"; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
[ -n "${FAULT}" ] || die_usage "missing FAULT (${ALL_FAULTS// /, } or random)"

# ---------------------------------------------------------------- preflight

[ "$(uname -s)" = "Linux" ] || { echo "NOT SUPPORTED: the M18 helper is a Linux host." >&2; exit "${EXIT_UNSUPPORTED}"; }
[ "$(id -u)" -eq 0 ] || die "run as root: sudo $0 ${FAULT}"
for c in awk sed grep getent sha256sum systemctl; do
  have "${c}" || die "missing command: ${c}"
done
ROOT_HOME="$(getent passwd root | cut -d: -f6)"
readonly STATE_DIR="${ROOT_HOME:-/root}/.local/state/m18-helper"
readonly STATE_FILE="${STATE_DIR}/fault.state"
[ ! -e "${STATE_FILE}" ] || die "a fault is already recorded in ${STATE_FILE}. Revert it first: sudo restore-helper.sh --apply"

sha() { sha256sum "$1" | awk '{print $1}'; }
is_active() { [ "$(systemctl is-active "$1" 2>/dev/null || true)" = "active" ]; }

# zone_serial FILE - the serial number (line marked "; serial").
zone_serial() { awk '/;[[:space:]]*serial/ {print $1; exit}' "$1"; }

# ---------------------------------------------------------------- applicability
# Each can_* prints the reason when the fault cannot be applied and sets the
# variables the apply step needs.

DNS_KIND=""
can_ptr() {
  is_active named || { echo "named is not active (the ptr fault needs BIND; dnsmasq PTRs are not covered)"; return 1; }
  [ -f "${REV_ZONE}" ] || { echo "${REV_ZONE} not found"; return 1; }
  grep -Eq '^12[[:space:]]+IN[[:space:]]+PTR[[:space:]]+master1\.' "${REV_ZONE}" \
    || { echo "no '12 IN PTR master1.' line in ${REV_ZONE} (already broken or another layout)"; return 1; }
  [ -n "$(zone_serial "${REV_ZONE}")" ] || { echo "no '; serial' line in ${REV_ZONE}"; return 1; }
  if ! have named-checkzone || ! have rndc; then echo "named-checkzone or rndc not found"; return 1; fi
  return 0
}

API_INT_LINE=""
can_api_int() {
  if is_active named; then
    DNS_KIND="bind"
    [ -f "${FWD_ZONE}" ] || { echo "${FWD_ZONE} not found"; return 1; }
    API_INT_LINE="$(grep -E -m1 '^api-int\.ocp[[:space:]]' "${FWD_ZONE}" || true)"
    [ -n "${API_INT_LINE}" ] || { echo "no active 'api-int.ocp' line in ${FWD_ZONE}"; return 1; }
    [ -n "$(zone_serial "${FWD_ZONE}")" ] || { echo "no '; serial' line in ${FWD_ZONE}"; return 1; }
    if ! have named-checkzone || ! have rndc; then echo "named-checkzone or rndc not found"; return 1; fi
  elif is_active dnsmasq; then
    DNS_KIND="dnsmasq"
    [ -f "${DNSMASQ_CONF}" ] || { echo "${DNSMASQ_CONF} not found"; return 1; }
    API_INT_LINE="$(grep -E -m1 '^address=/api-int\.ocp\.' "${DNSMASQ_CONF}" || true)"
    [ -n "${API_INT_LINE}" ] || { echo "no active 'address=/api-int.ocp.' line in ${DNSMASQ_CONF}"; return 1; }
  else
    echo "neither named nor dnsmasq is active"; return 1
  fi
  return 0
}

FW_ZONE=""
FW_RICH=""
can_lb_port() {
  local z t
  have firewall-cmd || { echo "firewall-cmd not found"; return 1; }
  [ "$(firewall-cmd --state 2>/dev/null || true)" = "running" ] || { echo "firewalld is not running"; return 1; }
  FW_ZONE=""; FW_RICH=""
  for z in $(firewall-cmd --get-active-zones 2>/dev/null | awk '/^[^[:space:]]/ {print $1}'); do
    if firewall-cmd --zone="${z}" --query-port="${MCS_PORT}" >/dev/null 2>&1; then
      FW_ZONE="${z}"; break
    fi
    t="$(firewall-cmd --zone="${z}" --list-rich-rules 2>/dev/null | grep -m1 'port port="22623" protocol="tcp" accept' || true)"
    if [ -n "${t}" ]; then FW_ZONE="${z}"; FW_RICH="${t}"; break; fi
  done
  [ -n "${FW_ZONE}" ] || { echo "22623/tcp is not opened by a port or rich rule in any active zone (LAB-18-03)"; return 1; }
  t="$(firewall-cmd --permanent --zone="${FW_ZONE}" --get-target 2>/dev/null || true)"
  case "${t}" in
    ACCEPT) echo "zone ${FW_ZONE} accepts all traffic (target ACCEPT); removing the port changes nothing"; return 1 ;;
  esac
  return 0
}

HAPROXY_WAS_ACTIVE=0
can_lb_selinux() {
  if ! have getsebool || ! have setsebool; then echo "getsebool/setsebool not found"; return 1; fi
  is_active haproxy || { echo "haproxy is not active"; return 1; }
  HAPROXY_WAS_ACTIVE=1
  getsebool haproxy_connect_any 2>/dev/null | grep -q -- '--> on$' \
    || { echo "haproxy_connect_any is already off"; return 1; }
  if have semanage && semanage port -l 2>/dev/null | awk '$1=="http_port_t"' | grep -Eq '(^|[ ,])(6443|22623)(,|$)'; then
    echo "6443/22623 carry the http_port_t label; the boolean is not what lets haproxy bind"; return 1
  fi
  return 0
}

FAKE_IP=""
can_backend() {
  [ -f "${FAKE_BACKEND}" ] || { echo "${FAKE_BACKEND} not found"; return 1; }
  have pgrep || { echo "pgrep not found"; return 1; }
  ip netns list 2>/dev/null | awk '{print $1}' | grep -qx m18fake \
    || { echo "fake backend not set up (LAB-18-04: sudo fake-backend.sh setup)"; return 1; }
  FAKE_IP="$(pgrep -af 'http\.server (80|443) --bind ' 2>/dev/null | sed -n 's/.*--bind \([0-9.]*\).*/\1/p' | head -n 1)"
  [ -n "${FAKE_IP}" ] || { echo "fake backend HTTP servers are not running (sudo fake-backend.sh start-http)"; return 1; }
  return 0
}

ALLOW_LINE=""
can_ntp_allow() {
  [ -f "${CHRONY_CONF}" ] || { echo "${CHRONY_CONF} not found"; return 1; }
  is_active chronyd || { echo "chronyd is not active"; return 1; }
  ALLOW_LINE="$(grep -E -m1 '^allow[[:space:]]+[0-9]' "${CHRONY_CONF}" || true)"
  [ -n "${ALLOW_LINE}" ] || { echo "no active 'allow <network>' line in ${CHRONY_CONF}"; return 1; }
  [ "$(grep -Ec '^allow[[:space:]]' "${CHRONY_CONF}")" -eq 1 ] \
    || { echo "more than one active 'allow' line; card 3B expects exactly one"; return 1; }
  return 0
}

crc_present() {
  local u h
  for u in root "${SUDO_USER:-}"; do
    [ -n "${u}" ] || continue
    h="$(getent passwd "${u}" | cut -d: -f6)"
    if [ -n "${h}" ] && { [ -d "${h}/.crc" ] || [ -x "${h}/.local/bin/crc" ]; }; then return 0; fi
  done
  have crc && return 0
  if have virsh && virsh -c qemu:///system list --all --name 2>/dev/null | grep -qx crc; then return 0; fi
  return 1
}

can_clock() {
  [ "${DEDICATED}" -eq 1 ] || { echo "needs --dedicated-helper (card 3A changes the system clock)"; return 1; }
  if crc_present; then echo "OpenShift Local (crc) found on this host; card 3A is forbidden here, use ntp-allow"; return 1; fi
  is_active chronyd || { echo "chronyd is not active"; return 1; }
  have date || { echo "date not found"; return 1; }
  return 0
}

fn_of() { printf 'can_%s' "${1//-/_}"; }

# ---------------------------------------------------------------- choose

if [ "${FAULT}" = "random" ]; then
  candidates=""
  for f in ${ALL_FAULTS}; do
    if "$(fn_of "${f}")" >/dev/null 2>&1; then candidates="${candidates} ${f}"; fi
  done
  [ -n "${candidates}" ] || die "no fault is applicable on this helper (run break-helper.sh FAULT to see why)"
  if [ "${CONFIRM}" -eq 0 ]; then
    info "Plan: inject ONE random fault (the choice is not shown)."
    info "Applicable here: $(printf '%s' "${candidates}" | wc -w | tr -d ' ') fault(s)."
    info "Nothing was changed. Run again with --confirm to apply."
    exit 0
  fi
  read -r -a cand_list <<< "${candidates}"
  CHOSEN="${cand_list[$((RANDOM % ${#cand_list[@]}))]}"
  HIDDEN=1
else
  CHOSEN="${FAULT}"
  HIDDEN=0
  if ! reason="$("$(fn_of "${CHOSEN}")")"; then
    die "cannot apply the ${CHOSEN} fault: ${reason}"
  fi
fi
# Re-run the check in this shell so that its variables are set.
"$(fn_of "${CHOSEN}")" >/dev/null || die "the ${CHOSEN} fault is no longer applicable"

# ---------------------------------------------------------------- plan

if [ "${HIDDEN}" -eq 0 ]; then
  info "== Plan: ${CHOSEN} fault =="
  case "${CHOSEN}" in
    ptr)        info "${REV_ZONE}: '12 IN PTR master1.' -> master2, serial +1, rndc reload" ;;
    api-int)
      if [ "${DNS_KIND}" = "bind" ]; then
        info "${FWD_ZONE}: comment out '${API_INT_LINE}', serial +1, rndc reload"
      else
        info "${DNSMASQ_CONF}: comment out '${API_INT_LINE}', restart dnsmasq"
      fi ;;
    lb-port)
      if [ -n "${FW_RICH}" ]; then
        info "firewalld zone ${FW_ZONE} (runtime only): remove rich rule ${FW_RICH}"
      else
        info "firewalld zone ${FW_ZONE} (runtime only): remove port ${MCS_PORT}"
      fi ;;
    lb-selinux) info "setsebool -P haproxy_connect_any 0; systemctl restart haproxy (expected to fail)" ;;
    backend)    info "stop the fake worker0 HTTP servers on ${FAKE_IP}:80 and :443 (fake-backend.sh stop-http)" ;;
    ntp-allow)  info "${CHRONY_CONF}: comment out '${ALLOW_LINE}', restart chronyd" ;;
    clock)      info "systemctl stop chronyd; date -s '+15 minutes'" ;;
  esac
  info "Undo with: sudo restore-helper.sh --apply"
fi

if [ "${CONFIRM}" -eq 0 ]; then
  info "Nothing was changed. Run again with --confirm to apply."
  exit 0
fi

if [ ! -t 0 ] || [ ! -r /dev/tty ]; then
  die "interactive confirmation required, but no terminal is attached. Nothing was changed."
fi
printf "This deliberately breaks the M18 helper on THIS host (%s). Type 'break' to continue: " "$(hostname -s 2>/dev/null || hostname)" > /dev/tty
ANSWER=""
IFS= read -r ANSWER < /dev/tty || true
[ "${ANSWER}" = "break" ] || die "not confirmed. Nothing was changed."

# ---------------------------------------------------------------- record + apply

umask 077
mkdir -p "${STATE_DIR}"
chmod 700 "${STATE_DIR}"

write_state() {
  # One KEY=VALUE per line; values never contain newlines.
  {
    echo "# break-helper.sh fault record - do not edit; revert with restore-helper.sh --apply"
    echo "FAULT=${CHOSEN}"
    echo "CREATED=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf '%s\n' "$@"
  } > "${STATE_FILE}.tmp"
  mv -f "${STATE_FILE}.tmp" "${STATE_FILE}"
}

# bump_serial FILE - increase the zone serial by one, in place.
bump_serial() {
  local old new
  old="$(zone_serial "$1")"
  new=$((old + 1))
  sed -i -E "s/^([[:space:]]*)${old}([[:space:]]+;[[:space:]]*serial)/\1${new}\2/" "$1"
}

reload_zone() {
  # $1 zone name, $2 file
  named-checkzone "$1" "$2" >/dev/null || die "named-checkzone failed for $2; run restore-helper.sh --apply"
  rndc reload "$1" >/dev/null || die "rndc reload $1 failed; run restore-helper.sh --apply"
}

case "${CHOSEN}" in
  ptr)
    cp -p "${REV_ZONE}" "${STATE_DIR}/reverse.zone.before"
    write_state "FILE=${REV_ZONE}" "ZONE=100.168.192.in-addr.arpa"
    # sed -i keeps owner and mode; restorecon puts the named_zone_t label back.
    sed -i -E 's/^12([[:space:]]+IN[[:space:]]+PTR[[:space:]]+)master1\./12\1master2./' "${REV_ZONE}"
    bump_serial "${REV_ZONE}"
    restorecon "${REV_ZONE}" 2>/dev/null || true
    reload_zone 100.168.192.in-addr.arpa "${REV_ZONE}"
    ;;
  api-int)
    if [ "${DNS_KIND}" = "bind" ]; then
      cp -p "${FWD_ZONE}" "${STATE_DIR}/forward.zone.before"
      write_state "DNS_KIND=bind" "FILE=${FWD_ZONE}" "ZONE=lab.example.com" "LINE=${API_INT_LINE}"
      sed -i -E 's/^(api-int\.ocp[[:space:]])/;\1/' "${FWD_ZONE}"
      bump_serial "${FWD_ZONE}"
      restorecon "${FWD_ZONE}" 2>/dev/null || true
      reload_zone lab.example.com "${FWD_ZONE}"
    else
      cp -p "${DNSMASQ_CONF}" "${STATE_DIR}/ocp-dns.conf.before"
      write_state "DNS_KIND=dnsmasq" "FILE=${DNSMASQ_CONF}" "LINE=${API_INT_LINE}"
      sed -i -E 's|^(address=/api-int\.ocp\.)|#\1|' "${DNSMASQ_CONF}"
      restorecon "${DNSMASQ_CONF}" 2>/dev/null || true
      systemctl restart dnsmasq
    fi
    ;;
  lb-port)
    if [ -n "${FW_RICH}" ]; then
      write_state "FW_ZONE=${FW_ZONE}" "FW_RICH=${FW_RICH}"
      firewall-cmd --zone="${FW_ZONE}" --remove-rich-rule="${FW_RICH}" >/dev/null
    else
      write_state "FW_ZONE=${FW_ZONE}" "FW_PORT=${MCS_PORT}"
      firewall-cmd --zone="${FW_ZONE}" --remove-port="${MCS_PORT}" >/dev/null
    fi
    ;;
  lb-selinux)
    write_state "HAPROXY_WAS_ACTIVE=${HAPROXY_WAS_ACTIVE}"
    setsebool -P haproxy_connect_any 0
    systemctl restart haproxy 2>/dev/null || true
    ;;
  backend)
    write_state "FAKE_IP=${FAKE_IP}" "FAKE_BACKEND=${FAKE_BACKEND}"
    bash "${FAKE_BACKEND}" stop-http --ip "${FAKE_IP}" >/dev/null
    ;;
  ntp-allow)
    cp -p "${CHRONY_CONF}" "${STATE_DIR}/chrony.conf.before"
    write_state "FILE=${CHRONY_CONF}" "LINE=${ALLOW_LINE}"
    sed -i -E 's/^(allow[[:space:]]+[0-9])/#\1/' "${CHRONY_CONF}"
    restorecon "${CHRONY_CONF}" 2>/dev/null || true
    systemctl restart chronyd
    ;;
  clock)
    write_state "CHRONYD_WAS_ACTIVE=1" "SHIFT=+15 minutes" "BEFORE_UTC=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    systemctl stop chronyd
    date -s '+15 minutes' >/dev/null
    ;;
esac
for f in "${STATE_DIR}"/*; do
  [ -e "${f}" ] && chmod 600 "${f}"
done

if [ "${HIDDEN}" -eq 1 ]; then
  info "DONE  one fault injected (hidden). Start with preflight-baremetal.sh --local as in LAB-18-13."
else
  info "DONE  ${CHOSEN} fault injected."
fi
info "Undo when finished (or if diagnosis gets stuck): sudo restore-helper.sh --apply"
