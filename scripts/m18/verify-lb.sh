#!/usr/bin/env bash
#
# verify-lb.sh - check the API and ingress load balancer of an OpenShift
# bare metal installation (LAB-18-04, LAB-18-06, LAB-18-13).
#
# Purpose:
#   Remote checks (from any host on the node network, default):
#     - TCP 6443 on api, 22623 on api-int, 443 and 80 on a name under *.apps
#   Local checks on the HAProxy helper (--local):
#     - haproxy service active, configuration valid (haproxy -c)
#     - listeners on 6443, 22623, 80, 443 (ss)
#     - SELinux enforcing; boolean haproxy_connect_any on, or (with sudo)
#       6443 and 22623 labelled http_port_t
#     - firewalld opens the four ports in the zone that handles the node
#       traffic (source zone of MACHINE_NETWORK, else the zone of the
#       interface that carries API_IP / API_INT_IP, else the default zone)
#     - backend server states from the stats page: WARN when a listener has
#       UP and DOWN servers at the same time (all DOWN is normal before the
#       installation; with --readyz it is a FAIL)
#   After installation (--readyz):
#     - https://api:6443/readyz returns 200 through the load balancer
#     - the console route answers through the ingress load balancer
#
# A successful TCP connection proves the HAProxy listener, not a healthy
# backend: HAProxy accepts the connection even while every server is DOWN.
# Before the cluster exists, DOWN backends are expected.
#
# Usage:
#   verify-lb.sh [--env FILE] [--local] [--readyz] [--timeout SEC] [--zone ZONE]
#   verify-lb.sh --help
#
# Read-only: opens TCP connections and HTTPS GET requests, runs status
# commands. Changes nothing. --local works best as root (sudo) because
# "haproxy -c" and "firewall-cmd" need it; without root those checks are
# reported as skipped.
# Requirements: bash, curl; ss, systemctl, getsebool for --local.
#
# Exit codes: 0 all checks passed (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-m18.sh
. "${SCRIPT_DIR}/lib-m18.sh"

usage() {
  cat <<'EOF'
verify-lb.sh - check the API and ingress load balancer (HAProxy, V2 variant)

Usage:
  verify-lb.sh [options]

Options:
  --env FILE      cluster.env file with the IP/DNS plan (see verify-dns.sh).
  --local         Also run the checks that only make sense on the HAProxy
                  helper itself (service, haproxy -c, ss, SELinux, firewalld,
                  stats page). Run with sudo for the full set.
  --readyz        After installation: require HTTP 200 from /readyz on the
                  API through the load balancer and an answer from the console
                  route through the ingress load balancer.
  --timeout SEC   TCP/HTTP timeout per check (default 3).
  --zone ZONE     firewalld zone to check with --local. Default: the zone
                  firewalld uses for MACHINE_NETWORK -> API_IP traffic.
  -h, --help      Show this help and exit.

Ports checked: 6443 (api), 22623 (api-int), 443 and 80 (*.apps).
Read-only: changes nothing on the host or in the cluster.
Exit codes: 0 passed (warnings allowed), 1 a check failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'verify-lb.sh --help' for usage." >&2
  exit 2
}

ENV_FILE=""
LOCAL=0
READYZ=0
TMO=3
ZONE=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --env) [ "$#" -ge 2 ] || die_usage "--env needs a file"; ENV_FILE="$2"; shift 2 ;;
    --local) LOCAL=1; shift ;;
    --readyz) READYZ=1; shift ;;
    --timeout) [ "$#" -ge 2 ] || die_usage "--timeout needs a number"; TMO="$2"; shift 2 ;;
    --zone) [ "$#" -ge 2 ] || die_usage "--zone needs a zone name"; ZONE="$2"; shift 2 ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
case "${TMO}" in
  ''|*[!0-9]*) die_usage "--timeout must be a whole number of seconds" ;;
esac

have curl || { echo "ERROR: curl not found" >&2; exit 2; }

load_env "$(resolve_env_file "${ENV_FILE}")" || exit 2
require_vars CLUSTER_NAME BASE_DOMAIN

DOMAIN="${CLUSTER_NAME}.${BASE_DOMAIN}"
API="api.${DOMAIN}"
API_INT="api-int.${DOMAIN}"
APPS_TEST="m18-check.apps.${DOMAIN}"
CONSOLE="console-openshift-console.apps.${DOMAIN}"
PORTS="6443 22623 443 80"

# ---- Remote checks -----------------------------------------------------------
section "Listeners through DNS names (from this host)"
check_tcp() {
  local host="$1" port="$2" what="$3"
  if tcp_open "${host}" "${port}" "${TMO}"; then
    pass "TCP  ${host}:${port} open (${what}; listener only, backend health not implied)"
  else
    fail "TCP  ${host}:${port} not reachable (${what}): DNS, firewalld, HAProxy running?"
  fi
}
check_tcp "${API}" 6443 "Kubernetes API"
check_tcp "${API_INT}" 22623 "Machine Config Server"
check_tcp "${APPS_TEST}" 443 "ingress HTTPS"
check_tcp "${APPS_TEST}" 80 "ingress HTTP"

# ---- Local checks on the helper ----------------------------------------------
if [ "${LOCAL}" -eq 1 ]; then
  section "HAProxy on this host"

  if have systemctl; then
    if systemctl is-active --quiet haproxy; then
      pass "haproxy.service is active"
    else
      fail "haproxy.service is not active (systemctl status haproxy; journalctl -u haproxy)"
    fi
  else
    warn "systemctl not found; service state not checked"
  fi

  if have haproxy; then
    if is_root; then
      if haproxy -c -f /etc/haproxy/haproxy.cfg >/dev/null 2>&1; then
        pass "haproxy -c: /etc/haproxy/haproxy.cfg is valid"
      else
        fail "haproxy -c reports errors: sudo haproxy -c -f /etc/haproxy/haproxy.cfg"
      fi
    else
      info "haproxy -c skipped (needs root to read the configuration; rerun with sudo)"
    fi
  else
    fail "haproxy command not found (dnf install haproxy)"
  fi

  if have ss; then
    LISTEN="$(ss -Hltn 2>/dev/null | awk '{print $4}' || true)"
    for p in ${PORTS}; do
      if printf '%s\n' "${LISTEN}" | grep -Eq "[:.]${p}\$"; then
        pass "ss   something listens on TCP ${p}"
      else
        fail "ss   nothing listens on TCP ${p}"
      fi
    done
    if is_root; then
      for p in ${PORTS}; do
        owner="$(ss -Hltnp "sport = :${p}" 2>/dev/null | grep -o 'users:(("[^"]*"' | head -n 1 | sed 's/.*"\(.*\)"/\1/' || true)"
        if [ -n "${owner}" ] && [ "${owner}" != "haproxy" ]; then
          fail "ss   TCP ${p} is owned by '${owner}', not haproxy (httpd still on 80?)"
        fi
      done
    fi
  else
    warn "ss not found; listeners not checked"
  fi

  if have getenforce; then
    mode="$(getenforce 2>/dev/null || true)"
    if [ "${mode}" = "Enforcing" ]; then
      pass "SELinux is Enforcing"
    else
      warn "SELinux is '${mode}'; the lab expects Enforcing (fix the policy, do not disable SELinux)"
    fi
  fi
  # HAProxy needs to bind and connect to 6443 and 22623 (unreserved_port_t).
  # Either the boolean or http_port_t labels on both ports allow it.
  if have getsebool; then
    if getsebool haproxy_connect_any 2>/dev/null | grep -q -- '--> on'; then
      pass "SELinux boolean haproxy_connect_any is on"
    else
      labelled=""
      if is_root && have semanage; then
        labelled="$(semanage port -l 2>/dev/null | awk '$1=="http_port_t" && $2=="tcp" {for (i=3; i<=NF; i++) {gsub(",", "", $i); print $i}}')"
      fi
      if printf '%s\n' "${labelled}" | grep -qx 6443 && printf '%s\n' "${labelled}" | grep -qx 22623; then
        pass "SELinux: haproxy_connect_any is off, but 6443 and 22623 are labelled http_port_t"
      elif is_root; then
        fail "SELinux: haproxy_connect_any is off and 6443/22623 are not http_port_t (sudo setsebool -P haproxy_connect_any=1, or semanage port -a -t http_port_t -p tcp 6443 and 22623)"
      else
        fail "SELinux boolean haproxy_connect_any is off (sudo setsebool -P haproxy_connect_any=1; rerun with sudo to also accept port labels)"
      fi
    fi
  else
    warn "getsebool not found; SELinux boolean not checked"
  fi

  if have firewall-cmd && is_root; then
    if firewall-cmd --state >/dev/null 2>&1; then
      for item in 6443:6443/tcp:API_IP 22623:22623/tcp:API_INT_IP https:443/tcp:APPS_IP http:80/tcp:APPS_IP; do
        svc="${item%%:*}"; rest="${item#*:}"; port="${rest%%:*}"; ipvar="${rest#*:}"
        # 6443 and 22623 have no firewalld service of their own: port only.
        case "${svc}" in [0-9]*) svc="" ;; esac
        zone="${ZONE:-$(fw_zone_for "${MACHINE_NETWORK:-}" "${!ipvar:-}")}"
        if fw_allows "${zone}" "${svc}" "${port}"; then
          if fw_accepts_all "${zone}"; then
            pass "firewalld zone ${zone} accepts all traffic (target ACCEPT, no reject rule), ${port} included"
          else
            pass "firewalld zone ${zone} opens ${port}${svc:+ (${svc})}"
          fi
        else
          fail "firewalld zone ${zone}: ${port} not open (see lab-18-03/firewalld-services.txt)"
        fi
      done
    else
      warn "firewalld is not running; the lab expects it running with explicit rules"
    fi
  else
    info "firewalld checks skipped (needs firewall-cmd and root)"
  fi

  section "Backend states (stats page)"
  if csv="$(curl -fsS --max-time "${TMO}" 'http://127.0.0.1:9000/stats;csv' 2>/dev/null)"; then
    # Columns: 1 pxname, 2 svname, 18 status. Skip FRONTEND/BACKEND rows.
    printf '%s\n' "${csv}" | awk -F, 'NR>1 && $2!="FRONTEND" && $2!="BACKEND" && $1!="stats" {printf "INFO  %-28s %-10s %s\n", $1, $2, $18}'
    # Per listener: all DOWN is normal before installation; a mix of UP and
    # DOWN means one node (or its service) is not answering.
    counts="$(printf '%s\n' "${csv}" | awk -F, 'NR>1 && $2!="FRONTEND" && $2!="BACKEND" && $1!="stats" {
        seen[$1]=1; if ($18 ~ /^UP/) up[$1]++; else if ($18 ~ /^DOWN/) down[$1]++ }
        END { for (p in seen) printf "%s %d %d\n", p, up[p]+0, down[p]+0 }' | sort)"
    while read -r px up down; do
      [ -n "${px}" ] || continue
      if [ "${up}" -gt 0 ] && [ "${down}" -gt 0 ]; then
        warn "${px}: ${down} of $((up + down)) backends DOWN (node off, service stopped or health check failing)"
      elif [ "${up}" -eq 0 ] && [ "${down}" -gt 0 ]; then
        if [ "${READYZ}" -eq 1 ]; then
          fail "${px}: every backend is DOWN"
        else
          info "${px}: every backend is DOWN (expected until the nodes are installed)"
        fi
      fi
    done <<EOF
${counts}
EOF
  else
    info "stats page http://127.0.0.1:9000/stats not reachable (only on the helper)"
  fi
fi

# ---- After installation ----------------------------------------------------
if [ "${READYZ}" -eq 1 ]; then
  section "Cluster behind the load balancer"
  code="$(curl -k -s -o /dev/null -w '%{http_code}' --max-time "${TMO}" "https://${API}:6443/readyz" || true)"
  if [ "${code}" = "200" ]; then
    pass "https://${API}:6443/readyz -> 200"
  else
    fail "https://${API}:6443/readyz -> '${code:-no answer}' (API not ready or no healthy backend)"
  fi
  code="$(curl -k -s -o /dev/null -w '%{http_code}' --max-time "${TMO}" "https://${CONSOLE}/" || true)"
  case "${code}" in
    2??|3??) pass "https://${CONSOLE}/ -> ${code} (ingress path works)" ;;
    *) fail "https://${CONSOLE}/ -> '${code:-no answer}' (router pods on the ingress backends?)" ;;
  esac
fi

summary "verify-lb"
