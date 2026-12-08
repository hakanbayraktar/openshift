#!/usr/bin/env bash
#
# restore-helper.sh - revert the LAB-18-13 fault recorded by break-helper.sh
# and check that the M18 helper is healthy again.
#
# Purpose:
#   Reads /root/.local/state/m18-helper/fault.state and undoes only what
#   break-helper.sh changed, line by line (other edits stay):
#     ptr        '12 IN PTR master2.' back to master1, serial +1, rndc reload
#     api-int    the commented api-int line active again (serial +1 for BIND,
#                restart for dnsmasq)
#     lb-port    22623/tcp (or the rich rule) added back to the RUNTIME zone;
#                other runtime changes are kept (no firewall-cmd --reload)
#     lb-selinux haproxy_connect_any on, haproxy restarted
#     backend    fake worker0 HTTP servers started again (fake-backend.sh)
#     ntp-allow  the commented allow line active again, chronyd restarted
#     clock      chronyd started; waits until chrony has stepped the clock
#   When the learner already repaired the fault, nothing is changed for it.
#   Then runs read-only health checks (DNS, firewalld, HAProxy/SELinux,
#   chrony, fake backend) and removes the record once the revert succeeded.
#
# Usage:
#   sudo restore-helper.sh            read-only: health checks; says whether a
#                                     fault is recorded (without naming it)
#   sudo restore-helper.sh --show     also name the recorded fault (spoiler)
#   sudo restore-helper.sh --apply    revert the recorded fault, then check
#   restore-helper.sh --help
#
# Constants (LAB-18-02..04 design): helper 192.168.100.10, cluster
# ocp.lab.example.com, master1 192.168.100.12, MCS port 22623/tcp.
#
# Exit codes: 0 healthy (and reverted if --apply), 1 a revert step or a
#             health check failed, 2 usage error, 3 not supported.

set -euo pipefail

readonly HELPER_IP="192.168.100.10"
readonly API_INT="api-int.ocp.lab.example.com"
readonly MASTER1_IP="192.168.100.12"
readonly MASTER1_PTR="master1.ocp.lab.example.com."
readonly MCS_PORT="22623/tcp"
readonly EXIT_UNSUPPORTED=3

usage() {
  cat <<'EOF'
restore-helper.sh - revert the break-helper.sh fault and check the M18 helper

Usage:
  sudo restore-helper.sh            health checks only (read-only); tells
                                    whether a fault is recorded, not which
  sudo restore-helper.sh --show     also name the recorded fault (spoiler)
  sudo restore-helper.sh --apply    revert the recorded fault, then check
  restore-helper.sh -h | --help

Only the line or setting break-helper.sh changed is reverted; a fault that
was already repaired is left alone. No firewall-cmd --reload, no SELinux or
firewalld disabling. State: /root/.local/state/m18-helper/.
Exit codes: 0 healthy, 1 a revert step or check failed, 2 usage error,
3 not supported.
EOF
}

MODE="check"
SHOW=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --apply) MODE="apply"; shift ;;
    --show) SHOW=1; shift ;;
    *) printf 'ERROR: unknown argument: %s\n' "$1" >&2; echo "Run 'restore-helper.sh --help' for usage." >&2; exit 2 ;;
  esac
done

PASS_N=0
WARN_N=0
FAIL_N=0
if [ -t 1 ]; then
  C_OK=$'\033[32m'; C_WARN=$'\033[33m'; C_FAIL=$'\033[31m'; C_OFF=$'\033[0m'
else
  C_OK=""; C_WARN=""; C_FAIL=""; C_OFF=""
fi
pass() { PASS_N=$((PASS_N + 1)); printf '%sPASS%s  %s\n' "${C_OK}" "${C_OFF}" "$*"; }
warn() { WARN_N=$((WARN_N + 1)); printf '%sWARN%s  %s\n' "${C_WARN}" "${C_OFF}" "$*"; }
fail() { FAIL_N=$((FAIL_N + 1)); printf '%sFAIL%s  %s\n' "${C_FAIL}" "${C_OFF}" "$*"; }
info() { printf 'INFO  %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
is_active() { [ "$(systemctl is-active "$1" 2>/dev/null || true)" = "active" ]; }

[ "$(uname -s)" = "Linux" ] || { echo "NOT SUPPORTED: the M18 helper is a Linux host." >&2; exit "${EXIT_UNSUPPORTED}"; }
[ "$(id -u)" -eq 0 ] || die "run as root: sudo $0"
for c in awk sed grep getent systemctl; do
  have "${c}" || die "missing command: ${c}"
done
ROOT_HOME="$(getent passwd root | cut -d: -f6)"
readonly STATE_DIR="${ROOT_HOME:-/root}/.local/state/m18-helper"
readonly STATE_FILE="${STATE_DIR}/fault.state"

state_get() { sed -n "s/^$1=//p" "${STATE_FILE}" | head -n 1; }
zone_serial() { awk '/;[[:space:]]*serial/ {print $1; exit}' "$1"; }
bump_serial() {
  local old new
  old="$(zone_serial "$1")"
  new=$((old + 1))
  sed -i -E "s/^([[:space:]]*)${old}([[:space:]]+;[[:space:]]*serial)/\1${new}\2/" "$1"
}

# uncomment_exact FILE PREFIX LINE - turn the first line equal to PREFIX+LINE
# back into LINE. Writes through the existing file (owner, mode, label stay).
uncomment_exact() {
  local file="$1" prefix="$2" line="$3" tmp
  tmp="$(mktemp)"
  awk -v want="${prefix}${line}" -v repl="${line}" \
    '!done && $0 == want {print repl; done = 1; next} {print}' "${file}" > "${tmp}"
  cat "${tmp}" > "${file}"
  rm -f "${tmp}"
}

REVERT_OK=1
revert_fail() { fail "$*"; REVERT_OK=0; }

# ---------------------------------------------------------------- revert

revert() {
  local fault file zone line z rich port ip fb
  fault="$(state_get FAULT)"
  echo "== Revert: ${fault} (recorded $(state_get CREATED)) =="
  case "${fault}" in
    ptr)
      file="$(state_get FILE)"; zone="$(state_get ZONE)"
      if grep -Eq '^12[[:space:]]+IN[[:space:]]+PTR[[:space:]]+master2\.' "${file}"; then
        sed -i -E 's/^12([[:space:]]+IN[[:space:]]+PTR[[:space:]]+)master2\./12\1master1./' "${file}"
        bump_serial "${file}"
        if named-checkzone "${zone}" "${file}" >/dev/null && rndc reload "${zone}" >/dev/null; then
          pass "PTR 12 -> master1 restored, serial $(zone_serial "${file}"), zone reloaded"
        else
          revert_fail "zone ${zone} does not load; see named-checkzone ${zone} ${file}"
        fi
      else
        info "PTR line already repaired; ${file} not changed"
      fi ;;
    api-int)
      file="$(state_get FILE)"; line="$(state_get LINE)"
      if grep -Fxq -- "${line}" "${file}"; then
        info "api-int line already active; ${file} not changed"
      elif [ "$(state_get DNS_KIND)" = "bind" ]; then
        if grep -Fxq -- ";${line}" "${file}"; then
          uncomment_exact "${file}" ";" "${line}"
          bump_serial "${file}"
          zone="$(state_get ZONE)"
          if named-checkzone "${zone}" "${file}" >/dev/null && rndc reload "${zone}" >/dev/null; then
            pass "api-int record active again, serial $(zone_serial "${file}"), zone reloaded"
          else
            revert_fail "zone ${zone} does not load; see named-checkzone ${zone} ${file}"
          fi
        else
          revert_fail "neither the api-int line nor its commented form found in ${file}; compare with ${STATE_DIR}/forward.zone.before"
        fi
      else
        if grep -Fxq -- "#${line}" "${file}"; then
          uncomment_exact "${file}" "#" "${line}"
          if systemctl restart dnsmasq; then pass "api-int address line active again, dnsmasq restarted"; else revert_fail "dnsmasq does not restart; journalctl -u dnsmasq -n 20"; fi
        else
          revert_fail "neither the api-int line nor its commented form found in ${file}; compare with ${STATE_DIR}/ocp-dns.conf.before"
        fi
      fi ;;
    lb-port)
      z="$(state_get FW_ZONE)"; rich="$(state_get FW_RICH)"; port="$(state_get FW_PORT)"
      if [ -n "${rich}" ]; then
        if firewall-cmd --zone="${z}" --query-rich-rule="${rich}" >/dev/null 2>&1; then
          info "rich rule already present in zone ${z} (runtime)"
        elif firewall-cmd --zone="${z}" --add-rich-rule="${rich}" >/dev/null; then
          pass "rich rule for 22623/tcp added back to zone ${z} (runtime)"
        else
          revert_fail "could not add the rich rule back to zone ${z}"
        fi
      else
        if firewall-cmd --zone="${z}" --query-port="${port}" >/dev/null 2>&1; then
          info "${port} already open in zone ${z} (runtime)"
        elif firewall-cmd --zone="${z}" --add-port="${port}" >/dev/null; then
          pass "${port} added back to zone ${z} (runtime)"
        else
          revert_fail "could not add ${port} back to zone ${z}"
        fi
      fi ;;
    lb-selinux)
      if getsebool haproxy_connect_any 2>/dev/null | grep -q -- '--> on$'; then
        info "haproxy_connect_any already on"
      else
        if setsebool -P haproxy_connect_any 1; then pass "haproxy_connect_any on (persistent)"; else revert_fail "setsebool failed"; fi
      fi
      if [ "$(state_get HAPROXY_WAS_ACTIVE)" = "1" ] && ! is_active haproxy; then
        systemctl restart haproxy || true
      fi ;;
    backend)
      ip="$(state_get FAKE_IP)"; fb="$(state_get FAKE_BACKEND)"
      if ! ip netns list 2>/dev/null | awk '{print $1}' | grep -qx m18fake; then
        revert_fail "netns m18fake is gone; recreate it: sudo ${fb} setup --ip ${ip}"
      elif bash "${fb}" start-http --ip "${ip}" >/dev/null; then
        pass "fake worker0 HTTP servers running again on ${ip}:80 and :443"
      else
        revert_fail "fake-backend.sh start-http failed; see /run/m18fake/http-*.log"
      fi ;;
    ntp-allow)
      file="$(state_get FILE)"; line="$(state_get LINE)"
      if grep -Fxq -- "${line}" "${file}"; then
        info "allow line already active; ${file} not changed"
        is_active chronyd || systemctl start chronyd || true
      elif grep -Fxq -- "#${line}" "${file}"; then
        uncomment_exact "${file}" "#" "${line}"
        if systemctl restart chronyd; then pass "'${line}' active again, chronyd restarted"; else revert_fail "chronyd does not restart"; fi
      else
        revert_fail "neither '${line}' nor its commented form found in ${file}; compare with ${STATE_DIR}/chrony.conf.before"
      fi ;;
    clock)
      is_active chronyd || systemctl start chronyd || { revert_fail "chronyd does not start"; return; }
      # makestep 1.0 3 in the default chrony.conf steps the clock after the
      # first measurements; makestep below forces it once a source is usable.
      sleep 10
      chronyc makestep >/dev/null 2>&1 || true
      if chronyc waitsync 12 1 0 5 >/dev/null 2>&1; then
        pass "chronyd active and synchronised (offset below 1 s)"
      else
        revert_fail "chronyd not synchronised after ~60 s; check chronyc sources and run: sudo chronyc makestep"
      fi ;;
    *)
      revert_fail "unknown fault '${fault}' in ${STATE_FILE}" ;;
  esac
}

# ---------------------------------------------------------------- checks

checks() {
  local got z perm_has run_has any=0
  echo "== DNS =="
  if have dig && { is_active named || is_active dnsmasq; }; then
    got="$(dig +short +time=2 +tries=1 -x "${MASTER1_IP}" @"${HELPER_IP}" 2>/dev/null | head -n 1)"
    if [ "${got}" = "${MASTER1_PTR}" ]; then pass "PTR ${MASTER1_IP} -> ${got}"; else fail "PTR ${MASTER1_IP}: got '${got}' (expected ${MASTER1_PTR})"; fi
    got="$(dig +short +time=2 +tries=1 "${API_INT}" @"${HELPER_IP}" 2>/dev/null | head -n 1)"
    if [ "${got}" = "${HELPER_IP}" ]; then pass "A ${API_INT} -> ${got}"; else fail "A ${API_INT}: got '${got}' (expected ${HELPER_IP})"; fi
  else
    info "no active DNS server or no dig; DNS checks skipped"
  fi

  echo "== firewalld (runtime vs permanent for ${MCS_PORT}) =="
  if have firewall-cmd && [ "$(firewall-cmd --state 2>/dev/null || true)" = "running" ]; then
    for z in $(firewall-cmd --get-active-zones 2>/dev/null | awk '/^[^[:space:]]/ {print $1}'); do
      perm_has=0; run_has=0
      if firewall-cmd --permanent --zone="${z}" --query-port="${MCS_PORT}" >/dev/null 2>&1 \
        || firewall-cmd --permanent --zone="${z}" --list-rich-rules 2>/dev/null | grep -q 'port port="22623" protocol="tcp" accept'; then perm_has=1; fi
      if firewall-cmd --zone="${z}" --query-port="${MCS_PORT}" >/dev/null 2>&1 \
        || firewall-cmd --zone="${z}" --list-rich-rules 2>/dev/null | grep -q 'port port="22623" protocol="tcp" accept'; then run_has=1; fi
      [ "${perm_has}${run_has}" = "00" ] && continue
      any=1
      if [ "${perm_has}" = "${run_has}" ]; then pass "zone ${z}: ${MCS_PORT} open in runtime and permanent"
      elif [ "${run_has}" = "0" ]; then fail "zone ${z}: ${MCS_PORT} permanent but missing in runtime"
      else warn "zone ${z}: ${MCS_PORT} runtime only (lost on reload)"; fi
    done
    [ "${any}" -eq 1 ] || info "no active zone opens ${MCS_PORT} explicitly (target ACCEPT zone or not configured)"
  else
    info "firewalld not running; checks skipped"
  fi

  echo "== HAProxy / SELinux =="
  if systemctl cat haproxy >/dev/null 2>&1; then
    if is_active haproxy; then pass "haproxy.service is active"; else fail "haproxy.service is not active"; fi
    if getsebool haproxy_connect_any 2>/dev/null | grep -q -- '--> on$'; then
      pass "haproxy_connect_any is on"
    elif have semanage && semanage port -l 2>/dev/null | awk '$1=="http_port_t"' | grep -Eq '(^|[ ,])6443(,|$)'; then
      pass "haproxy_connect_any is off, 6443 labelled http_port_t"
    else
      fail "haproxy_connect_any is off and 6443 has no http_port_t label"
    fi
  else
    info "haproxy not installed; checks skipped"
  fi

  echo "== chrony =="
  if is_active chronyd; then pass "chronyd is active"; else fail "chronyd is not active"; fi
  if grep -Eq '^allow[[:space:]]+[0-9]' /etc/chrony.conf 2>/dev/null; then
    pass "/etc/chrony.conf has an active allow line"
  else
    fail "/etc/chrony.conf has no active allow line"
  fi
  if have chronyc; then
    got="$(chronyc tracking 2>/dev/null | awk -F': *' '/^Leap status/ {print $2}')"
    if [ "${got}" = "Normal" ]; then pass "chronyc tracking: Leap status Normal"; else warn "chronyc tracking: Leap status '${got}' (not synchronised yet?)"; fi
  fi

  echo "== fake backend (LAB-18-04) =="
  if ip netns list 2>/dev/null | awk '{print $1}' | grep -qx m18fake; then
    if pgrep -f 'http\.server (80|443) --bind ' >/dev/null 2>&1; then pass "fake worker0 HTTP servers running"; else fail "netns m18fake exists but its HTTP servers are stopped"; fi
  else
    info "fake backend not set up; skipped"
  fi
}

# ---------------------------------------------------------------- main

if [ -e "${STATE_FILE}" ]; then
  if [ "${MODE}" = "apply" ]; then
    revert
  elif [ "${SHOW}" -eq 1 ]; then
    info "recorded fault: $(state_get FAULT) (since $(state_get CREATED))"
  else
    info "a fault is recorded (not shown). Diagnose it, or run with --show / --apply."
  fi
else
  info "no fault recorded in ${STATE_FILE}"
fi

checks

if [ "${MODE}" = "apply" ] && [ -e "${STATE_FILE}" ]; then
  if [ "${REVERT_OK}" -eq 1 ]; then
    rm -rf "${STATE_DIR}"
    info "fault record removed (${STATE_DIR})"
  else
    info "fault record kept; fix the FAIL above and run --apply again"
  fi
fi

printf '\nrestore-helper: %d passed, %d warnings, %d failed\n' "${PASS_N}" "${WARN_N}" "${FAIL_N}"
info "full check: sudo scripts/m18/preflight-baremetal.sh --topology ha --variant haproxy --local"
[ "${FAIL_N}" -eq 0 ] && [ "${REVERT_OK}" -eq 1 ]
