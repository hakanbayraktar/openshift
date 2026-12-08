#!/usr/bin/env bash
#
# fake-backend.sh - a fake "worker0" ingress backend for LAB-18-04.
#
# Purpose:
#   Before the cluster exists every HAProxy backend is DOWN. This script puts
#   one fake node on the worker0 address so that the ingress listeners (80,
#   443) of HAProxy can be seen turning UP, and DOWN again when it stops:
#     - network namespace m18fake, veth pair m18veth0 (helper) / m18veth1
#       (namespace), worker0 address as /32 inside the namespace
#     - a /32 route on the helper to that address, source = helper address
#     - two "python3 -m http.server" processes started with nsenter inside the
#       namespace, on 80 and 443 (both plain HTTP; HAProxy only does TCP
#       checks on the ingress listeners)
#   Every step is checked before it runs; teardown undoes all of it.
#   Used by LAB-18-04: setup/status in Step 5, stop-http/start-http in
#   Step 7, teardown in the cleanup section (LAB-18-13 "backend" fault
#   also needs setup done).
#
# Usage:
#   sudo fake-backend.sh status              show what exists (read-only, default)
#   sudo fake-backend.sh setup [--ip IP] [--helper-ip IP]
#   sudo fake-backend.sh stop-http [--ip IP] stop only the HTTP servers (backend DOWN)
#   sudo fake-backend.sh start-http [--ip IP] start them again (backend UP)
#   sudo fake-backend.sh teardown            remove everything setup created
#   fake-backend.sh --help
#
# Defaults: --ip 192.168.100.21 (worker0), --helper-ip 192.168.100.10.
# Files: /srv/m18fake/index.html, logs /run/m18fake/http-80.log and
# http-443.log. Nothing else on the host is changed; teardown only removes
# the objects named above.
#
# Requirements: RHEL 10 helper from LAB-18-02..04, root (sudo), iproute
# (ip), util-linux (nsenter), python3.
#
# Exit codes: 0 ok, 1 error or refused, 2 usage error.

set -euo pipefail

readonly NS="m18fake"
readonly VETH_HOST="m18veth0"
readonly VETH_NS="m18veth1"
readonly WEB_DIR="/srv/m18fake"
readonly LOG_DIR="/run/m18fake"
FAKE_IP="192.168.100.21"
HELPER_IP="192.168.100.10"

usage() {
  cat <<'EOF'
fake-backend.sh - a fake "worker0" ingress backend for LAB-18-04

Usage:
  sudo fake-backend.sh [status]                 show what exists (read-only)
  sudo fake-backend.sh setup [--ip IP] [--helper-ip IP]
  sudo fake-backend.sh stop-http [--ip IP]      stop the two HTTP servers only
  sudo fake-backend.sh start-http [--ip IP]     start them again (netns must exist)
  sudo fake-backend.sh teardown                 remove everything setup created

Options:
  --ip IP          fake node address (default 192.168.100.21, worker0)
  --helper-ip IP   helper address that already exists on this host
                   (default 192.168.100.10)
  -h, --help       show this help

setup creates: netns m18fake, veth m18veth0/m18veth1, route IP/32 via
m18veth0, /srv/m18fake/index.html and two python3 http.server processes on
IP:80 and IP:443 (plain HTTP). Logs: /run/m18fake/http-80.log, http-443.log.
teardown removes exactly these objects.
Exit codes: 0 ok, 1 error or refused, 2 usage error.
EOF
}

die() { echo "ERROR: $*" >&2; exit 1; }
die_usage() { echo "ERROR: $*" >&2; echo "Run 'fake-backend.sh --help' for usage." >&2; exit 2; }
have() { command -v "$1" >/dev/null 2>&1; }

valid_ip() {
  case "$1" in
    *[!0-9.]*|'') return 1 ;;
  esac
  [ "$(printf '%s\n' "$1" | awk -F. 'NF==4 && $1<256 && $2<256 && $3<256 && $4<256' )" = "$1" ]
}

CMD="status"
if [ "$#" -gt 0 ]; then
  case "$1" in
    -h|--help) usage; exit 0 ;;
    status|setup|stop-http|start-http|teardown) CMD="$1"; shift ;;
    *) die_usage "unknown command: $1" ;;
  esac
fi
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --ip) [ "$#" -ge 2 ] || die_usage "--ip needs an address"; FAKE_IP="$2"; shift 2 ;;
    --helper-ip) [ "$#" -ge 2 ] || die_usage "--helper-ip needs an address"; HELPER_IP="$2"; shift 2 ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
valid_ip "${FAKE_IP}" || die_usage "--ip is not an IPv4 address: ${FAKE_IP}"
valid_ip "${HELPER_IP}" || die_usage "--helper-ip is not an IPv4 address: ${HELPER_IP}"

[ "$(id -u)" -eq 0 ] || die "run as root: sudo $0 ${CMD}"
for c in ip nsenter python3 awk pgrep pkill; do
  have "${c}" || die "missing command: ${c}"
done

ns_exists() { ip netns list 2>/dev/null | awk '{print $1}' | grep -qx "${NS}"; }
http_pattern() { printf 'http.server %s --bind %s' "$1" "${FAKE_IP}"; }

stop_http() {
  local p
  for p in 80 443; do
    if pgrep -f "$(http_pattern "${p}")" >/dev/null 2>&1; then
      pkill -f "$(http_pattern "${p}")" || true
      echo "stopped http.server on ${FAKE_IP}:${p}"
    fi
  done
}

status() {
  local p
  echo "== netns"
  if ns_exists; then echo "${NS} exists"; else echo "${NS} does not exist"; fi
  echo "== helper side"
  ip -br link show "${VETH_HOST}" 2>/dev/null || echo "${VETH_HOST} does not exist"
  ip route get "${FAKE_IP}" 2>/dev/null | head -n 1 || true
  if ns_exists; then
    echo "== inside ${NS}"
    ip -n "${NS}" -br addr show 2>/dev/null || true
    ip netns exec "${NS}" ss -ltn 2>/dev/null || true
  fi
  echo "== http servers"
  for p in 80 443; do
    if pgrep -f "$(http_pattern "${p}")" >/dev/null 2>&1; then
      echo "running: ${FAKE_IP}:${p} (pid $(pgrep -f "$(http_pattern "${p}")" | tr '\n' ' '))"
    else
      echo "not running: ${FAKE_IP}:${p}"
    fi
  done
}

setup() {
  local p
  ip -4 -o addr show | awk '{split($4, a, "/"); print a[1]}' | grep -qx "${HELPER_IP}" \
    || die "helper address ${HELPER_IP} is not on this host (LAB-18-02); nothing changed"
  if ip -4 -o addr show | awk '{split($4, a, "/"); print a[1]}' | grep -qx "${FAKE_IP}"; then
    die "${FAKE_IP} is already a local address on this host; nothing changed"
  fi
  if ns_exists || ip link show "${VETH_HOST}" >/dev/null 2>&1; then
    die "${NS} or ${VETH_HOST} already exists; run 'teardown' first or check 'status'"
  fi

  ip netns add "${NS}"
  ip link add "${VETH_HOST}" type veth peer name "${VETH_NS}"
  ip link set "${VETH_NS}" netns "${NS}"
  ip link set "${VETH_HOST}" up
  ip -n "${NS}" link set lo up
  ip -n "${NS}" addr add "${FAKE_IP}/32" dev "${VETH_NS}"
  ip -n "${NS}" link set "${VETH_NS}" up
  ip -n "${NS}" route add "${HELPER_IP}/32" dev "${VETH_NS}"
  ip route add "${FAKE_IP}/32" dev "${VETH_HOST}" src "${HELPER_IP}"

  start_http
  echo "fake backend ready on ${FAKE_IP}:80 and :443 (netns ${NS})"
  echo "check: curl -s http://${FAKE_IP}/   and the HAProxy stats page"
}

start_http() {
  local p started=0
  ns_exists || die "netns ${NS} does not exist; run 'setup' first"
  mkdir -p "${WEB_DIR}" "${LOG_DIR}"
  [ -f "${WEB_DIR}/index.html" ] || echo "worker0 fake backend (netns ${NS})" > "${WEB_DIR}/index.html"
  for p in 80 443; do
    if pgrep -f "$(http_pattern "${p}")" >/dev/null 2>&1; then
      echo "already running: ${FAKE_IP}:${p}"
      continue
    fi
    # setsid + nohup: the server keeps running after this script exits.
    setsid nohup nsenter --net="/run/netns/${NS}" \
      python3 -m http.server "${p}" --bind "${FAKE_IP}" --directory "${WEB_DIR}" \
      > "${LOG_DIR}/http-${p}.log" 2>&1 < /dev/null &
    started=1
  done
  [ "${started}" -eq 0 ] || sleep 2
  for p in 80 443; do
    pgrep -f "$(http_pattern "${p}")" >/dev/null 2>&1 \
      || die "http.server on ${FAKE_IP}:${p} did not start; see ${LOG_DIR}/http-${p}.log"
  done
}

teardown() {
  stop_http
  ip route del "${FAKE_IP}/32" dev "${VETH_HOST}" 2>/dev/null || true
  if ns_exists; then
    ip netns del "${NS}"
    echo "deleted netns ${NS} (the veth pair goes with it)"
  fi
  # The host end disappears with the namespace end; remove it if it stayed.
  ip link del "${VETH_HOST}" 2>/dev/null || true
  rm -rf "${WEB_DIR}" "${LOG_DIR}"
  echo "teardown done"
}

case "${CMD}" in
  status) status ;;
  setup) setup ;;
  stop-http) stop_http ;;
  start-http) start_http; echo "http.server running on ${FAKE_IP}:80 and :443" ;;
  teardown) teardown ;;
esac
