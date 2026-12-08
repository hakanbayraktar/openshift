#!/usr/bin/env bash
#
# verify-dns.sh - check the DNS records an OpenShift bare metal installation
# needs (LAB-18-02, LAB-18-06, LAB-18-13).
#
# Purpose:
#   Queries the helper DNS server with dig and compares the answers with
#   the IP/DNS plan in cluster.env:
#     - api, api-int        -> load balancer (A) and reverse (PTR)
#     - *.apps (wildcard)   -> ingress load balancer, tested with a random name
#     - every node          -> A record and matching PTR record
#     - recursion           -> a public name (quay.io) resolves, unless --offline
#
# Usage:
#   verify-dns.sh [--env FILE] [--server IP] [--topology ha|compact|upi|sno]
#                 [--offline]
#   verify-dns.sh --help
#
# Read-only: only sends DNS queries. Runs as a normal user on any host that
# can reach the DNS server (helper or a machine on the node network).
# Requirements: dig (bind-utils). Works with bash 3.2+.
#
# Exit codes: 0 all checks passed (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-m18.sh
. "${SCRIPT_DIR}/lib-m18.sh"

usage() {
  cat <<'EOF'
verify-dns.sh - check the DNS records needed by an OpenShift bare metal install

Usage:
  verify-dns.sh [options]

Options:
  --env FILE        cluster.env file with the IP/DNS plan. Default: $CLUSTER_ENV,
                    then labs/files/common/cluster.env, then cluster.env.example
                    of module M18.
  --server IP       DNS server to query. Default: DNS_SERVER from the env file.
  --topology T      ha (3 control plane + workers, default), compact (3 nodes,
                    no workers), upi (ha + bootstrap record), sno (single node,
                    uses the SNO_* values).
  --offline         Skip the recursion check (disconnected lab network).
  -h, --help        Show this help and exit.

Checks:
  A    api, api-int, a random name under *.apps, every node of the topology
  PTR  API address -> api and api-int names; every node IP -> node name
  RR   recursion for quay.io through the same server (skipped with --offline)

Read-only: sends DNS queries only.
Exit codes: 0 passed (warnings allowed), 1 a check failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'verify-dns.sh --help' for usage." >&2
  exit 2
}

ENV_FILE=""
SERVER=""
TOPOLOGY="ha"
OFFLINE=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --env) [ "$#" -ge 2 ] || die_usage "--env needs a file"; ENV_FILE="$2"; shift 2 ;;
    --server) [ "$#" -ge 2 ] || die_usage "--server needs an IP"; SERVER="$2"; shift 2 ;;
    --topology) [ "$#" -ge 2 ] || die_usage "--topology needs a value"; TOPOLOGY="$2"; shift 2 ;;
    --offline) OFFLINE=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
case "${TOPOLOGY}" in
  ha|compact|upi|sno) ;;
  *) die_usage "--topology must be ha, compact, upi or sno" ;;
esac

have dig || { echo "ERROR: dig not found (install the bind-utils package)" >&2; exit 2; }

load_env "$(resolve_env_file "${ENV_FILE}")" || exit 2
require_vars BASE_DOMAIN DNS_SERVER
SERVER="${SERVER:-${DNS_SERVER}}"

# dns_a NAME - print the IPv4 answers (CNAME targets are followed by dig).
dns_a() {
  dig +short +time=2 +tries=1 @"${SERVER}" "$1" A 2>/dev/null \
    | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true
}

# dns_ptr IP - print the PTR answers without the trailing dot.
dns_ptr() {
  dig +short +time=2 +tries=1 @"${SERVER}" -x "$1" 2>/dev/null \
    | sed -e 's/\.$//' | grep -v '^;' || true
}

# check_a NAME EXPECTED_IP
check_a() {
  local name="$1" want="$2" got
  got="$(dns_a "${name}")"
  if [ -z "${got}" ]; then
    fail "A    ${name}: no answer (expected ${want})"
  elif printf '%s\n' "${got}" | grep -qx "${want}"; then
    if [ "$(printf '%s\n' "${got}" | wc -l | tr -d ' ')" -gt 1 ]; then
      warn "A    ${name}: ${want} plus other addresses: $(printf '%s' "${got}" | tr '\n' ' ')"
    else
      pass "A    ${name} -> ${want}"
    fi
  else
    fail "A    ${name}: got $(printf '%s\n' "${got}" | tr '\n' ' ')(expected ${want})"
  fi
}

# check_ptr IP EXPECTED_NAME
check_ptr() {
  local ip="$1" want="$2" got
  got="$(dns_ptr "${ip}")"
  if [ -z "${got}" ]; then
    fail "PTR  ${ip}: no answer (expected ${want})"
  elif printf '%s\n' "${got}" | grep -qxi "${want}"; then
    pass "PTR  ${ip} -> ${want}"
  else
    fail "PTR  ${ip}: got $(printf '%s\n' "${got}" | tr '\n' ' ')(expected ${want})"
  fi
}

# check_nodes CLUSTER_DOMAIN "NAMES" "IPS"
check_nodes() {
  local domain="$1" names="$2" ips="$3" i=0 name ip count
  # shellcheck disable=SC2086
  count="$(word_count ${names})"
  # shellcheck disable=SC2086
  if [ "${count}" -ne "$(word_count ${ips})" ]; then
    fail "env: the name list and the IP list have different lengths (${names} / ${ips})"
    return 0
  fi
  while [ "${i}" -lt "${count}" ]; do
    # shellcheck disable=SC2086
    name="$(nth_word "${i}" ${names})"
    # shellcheck disable=SC2086
    ip="$(nth_word "${i}" ${ips})"
    check_a "${name}.${domain}" "${ip}"
    check_ptr "${ip}" "${name}.${domain}"
    i=$((i + 1))
  done
}

# Random label for the wildcard test, so a cached or explicit record cannot
# hide a missing wildcard.
RAND_LABEL="m18-check-$$-${RANDOM}"

section "DNS server ${SERVER}"
# BIND serves an SOA for its primary zone; dnsmasq with "local=/<domain>/"
# answers the records but publishes no SOA. Both are fine, so the server
# check only needs a NOERROR reply; the SOA is reported for information.
soa_reply="$(dig +time=2 +tries=1 @"${SERVER}" "${BASE_DOMAIN}" SOA 2>/dev/null || true)"
soa_status="$(printf '%s\n' "${soa_reply}" | sed -n 's/.*status: \([A-Z]*\).*/\1/p' | head -n 1)"
case "${soa_status}" in
  NOERROR)
    if [ -n "$(dig +short +time=2 +tries=1 @"${SERVER}" "${BASE_DOMAIN}" SOA 2>/dev/null)" ]; then
      pass "SOA  ${BASE_DOMAIN} answered by ${SERVER}"
    else
      pass "DNS  ${SERVER} answers for ${BASE_DOMAIN} (no SOA record: normal for dnsmasq local=)"
    fi
    ;;
  REFUSED)
    fail "DNS  ${SERVER} refused the query (allow-query / allow-recursion does not include this host?)"
    summary "verify-dns" || exit 1
    ;;
  "")
    fail "DNS  no answer from ${SERVER} (service running? listening on this address? firewall dns open?)"
    summary "verify-dns" || exit 1
    ;;
  *)
    fail "DNS  ${SERVER} answered ${soa_status} for ${BASE_DOMAIN} (zone not loaded? check named-checkzone / dnsmasq --test)"
    summary "verify-dns" || exit 1
    ;;
esac

if [ "${TOPOLOGY}" = "sno" ]; then
  require_vars SNO_CLUSTER_NAME SNO_NODE_NAME SNO_IP
  DOMAIN="${SNO_CLUSTER_NAME}.${BASE_DOMAIN}"
  section "Cluster endpoints (${DOMAIN}, single node, no load balancer)"
  check_a "api.${DOMAIN}" "${SNO_IP}"
  check_a "api-int.${DOMAIN}" "${SNO_IP}"
  check_a "${RAND_LABEL}.apps.${DOMAIN}" "${SNO_IP}"
  section "Node"
  check_nodes "${DOMAIN}" "${SNO_NODE_NAME}" "${SNO_IP}"
else
  require_vars CLUSTER_NAME API_IP API_INT_IP APPS_IP MASTER_NAMES MASTER_IPS
  DOMAIN="${CLUSTER_NAME}.${BASE_DOMAIN}"
  section "Cluster endpoints (${DOMAIN})"
  check_a "api.${DOMAIN}" "${API_IP}"
  check_a "api-int.${DOMAIN}" "${API_INT_IP}"
  check_a "${RAND_LABEL}.apps.${DOMAIN}" "${APPS_IP}"
  check_ptr "${API_IP}" "api.${DOMAIN}"
  check_ptr "${API_INT_IP}" "api-int.${DOMAIN}"

  section "Control plane nodes"
  check_nodes "${DOMAIN}" "${MASTER_NAMES}" "${MASTER_IPS}"

  if [ "${TOPOLOGY}" != "compact" ]; then
    section "Compute nodes"
    if [ -n "${WORKER_NAMES:-}" ]; then
      check_nodes "${DOMAIN}" "${WORKER_NAMES}" "${WORKER_IPS:-}"
    else
      warn "no WORKER_NAMES in the env file; use --topology compact for 3 nodes"
    fi
  fi

  if [ "${TOPOLOGY}" = "upi" ]; then
    require_vars BOOTSTRAP_NAME BOOTSTRAP_IP
    section "Bootstrap machine (UPI)"
    check_nodes "${DOMAIN}" "${BOOTSTRAP_NAME}" "${BOOTSTRAP_IP}"
  fi
fi

section "Recursion"
if [ "${OFFLINE}" -eq 1 ]; then
  info "skipped (--offline)"
elif [ -n "$(dns_a quay.io)" ]; then
  pass "RR   quay.io resolves through ${SERVER} (nodes can reach public registries by name)"
else
  fail "RR   quay.io does not resolve through ${SERVER} (forwarders? recursion allowed for the node network?)"
fi

summary "verify-dns"
