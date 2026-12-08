#!/usr/bin/env bash
#
# preflight-baremetal.sh - pre-installation checks for an OpenShift bare
# metal cluster built with the M18 helper (LAB-18-06, LAB-18-13).
#
# Purpose:
#   Runs every check a node will depend on before you boot it, from the
#   helper or any host on the node network:
#     1. host       OS release, SELinux mode, required tools
#     2. services   DNS, chronyd, httpd, haproxy active (helper only, --local)
#     3. DNS        scripts/m18/verify-dns.sh
#     4. LB         scripts/m18/verify-lb.sh (skipped for --variant vip / sno)
#     5. NTP        scripts/m18/verify-ntp.sh
#     6. HTTP       the helper file server answers on HTTP_BASE_URL
#     7. Ignition   (--ignition FILE) served copy has the same sha512sum as
#                   the local file, file parses as JSON, file age: WARN after
#                   12 h, FAIL after 24 h
#     8. install dir (--install-dir DIR) install-config.yaml / agent-config.yaml
#                   static checks: placeholders replaced, names match the
#                   plan, apiVersion of AgentConfig, rendezvousIP, location
#                   outside a git repository, file permissions
#     9. free IPs   (--check-free-ips) node and VIP addresses do not answer
#                   ping yet (address conflict before installation)
#
# Usage:
#   preflight-baremetal.sh [--env FILE] [--topology ha|compact|upi|sno]
#                          [--variant haproxy|vip] [--local] [--zone ZONE]
#                          [--offline]
#                          [--install-dir DIR] [--ignition FILE]...
#                          [--check-free-ips]
#   preflight-baremetal.sh --help
#
# Read-only: queries DNS, opens TCP/HTTP connections, sends ICMP echo with
# --check-free-ips, reads files. Never prints the content of the pull secret,
# Ignition files or other secrets. Changes nothing.
# Requirements: bash, curl, dig, sha512sum (or shasum), awk, grep;
# chronyd for the NTP query; python3 or jq to parse Ignition JSON.
#
# Exit codes: 0 no failed check (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-m18.sh
. "${SCRIPT_DIR}/lib-m18.sh"

usage() {
  cat <<'EOF'
preflight-baremetal.sh - pre-installation checks for the M18 bare metal cluster

Usage:
  preflight-baremetal.sh [options]

Options:
  --env FILE          cluster.env with the IP/DNS plan (see verify-dns.sh).
  --topology T        ha (default), compact, upi or sno. Passed to verify-dns.sh.
  --variant V         haproxy (V2, default) or vip (V1, platform baremetal; the
                      helper load balancer is not used, LB checks are skipped).
  --local             Also run the helper-side checks (services, haproxy -c,
                      firewalld, chrony server). Use sudo for the full set.
  --zone ZONE         firewalld zone for the --local checks (passed to
                      verify-lb.sh and verify-ntp.sh). Default: the zone
                      firewalld uses for the machine network traffic.
  --offline           Disconnected lab: skip the public-name recursion check.
  --install-dir DIR   Static checks of DIR/install-config.yaml and
                      DIR/agent-config.yaml before "agent create image".
  --ignition FILE     Compare FILE with the copy served at
                      HTTP_BASE_URL/<basename> (sha512sum). Repeatable.
  --check-free-ips    Ping every node address (and the VIPs for --variant vip);
                      an answer before installation means an address conflict.
  -h, --help          Show this help and exit.

Read-only; secrets are never printed.
Exit codes: 0 no failed check (warnings allowed), 1 a check failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'preflight-baremetal.sh --help' for usage." >&2
  exit 2
}

ENV_FILE=""
TOPOLOGY="ha"
VARIANT="haproxy"
LOCAL=0
ZONE=""
OFFLINE=0
INSTALL_DIR=""
IGNITION_FILES=""
CHECK_FREE_IPS=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --env) [ "$#" -ge 2 ] || die_usage "--env needs a file"; ENV_FILE="$2"; shift 2 ;;
    --topology) [ "$#" -ge 2 ] || die_usage "--topology needs a value"; TOPOLOGY="$2"; shift 2 ;;
    --variant) [ "$#" -ge 2 ] || die_usage "--variant needs a value"; VARIANT="$2"; shift 2 ;;
    --local) LOCAL=1; shift ;;
    --zone) [ "$#" -ge 2 ] || die_usage "--zone needs a zone name"; ZONE="$2"; shift 2 ;;
    --offline) OFFLINE=1; shift ;;
    --install-dir) [ "$#" -ge 2 ] || die_usage "--install-dir needs a directory"; INSTALL_DIR="$2"; shift 2 ;;
    --ignition)
      [ "$#" -ge 2 ] || die_usage "--ignition needs a file"
      case "$2" in *' '*) die_usage "Ignition file paths with spaces are not supported: $2" ;; esac
      IGNITION_FILES="${IGNITION_FILES} $2"; shift 2 ;;
    --check-free-ips) CHECK_FREE_IPS=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
case "${TOPOLOGY}" in ha|compact|upi|sno) ;; *) die_usage "--topology must be ha, compact, upi or sno" ;; esac
case "${VARIANT}" in haproxy|vip) ;; *) die_usage "--variant must be haproxy or vip" ;; esac
if [ "${VARIANT}" = "vip" ] && [ "${TOPOLOGY}" = "upi" ]; then
  die_usage "--variant vip does not apply to the UPI reference (platform none)"
fi

RESOLVED_ENV="$(resolve_env_file "${ENV_FILE}")"
load_env "${RESOLVED_ENV}" || exit 2
require_vars CLUSTER_NAME BASE_DOMAIN HTTP_BASE_URL

# sha512 FILE|- - print the hex digest.
sha512() {
  if have sha512sum; then
    sha512sum "$1" | awk '{print $1}'
  elif have shasum; then
    shasum -a 512 "$1" | awk '{print $1}'
  else
    return 1
  fi
}

# run_sub NAME CMD... - run a verify-* script, print its output and count
# its result once: FAIL if it failed, WARN if it reported warnings (so they
# show up in the final summary), else PASS.
run_sub() {
  local name="$1" out rc=0 warns
  shift
  out="$("$@" 2>&1)" || rc=$?
  printf '%s\n' "${out}"
  warns="$(printf '%s\n' "${out}" | sed -n 's/^.*: [0-9]* passed, \([0-9]*\) warnings, [0-9]* failed$/\1/p' | tail -n 1)"
  if [ "${rc}" -ne 0 ]; then
    fail "${name}: at least one check failed (see the lines above)"
  elif [ -n "${warns}" ] && [ "${warns}" -gt 0 ]; then
    warn "${name}: no failed check, ${warns} warning(s) (see the lines above)"
  else
    pass "${name}: no failed check"
  fi
}

# ---- 1. Host ---------------------------------------------------------------
section "1. Host"
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  os_id="$(. /etc/os-release && printf '%s' "${ID:-}")"
  # shellcheck disable=SC1091
  os_ver="$(. /etc/os-release && printf '%s' "${VERSION_ID:-}")"
  case "${os_id}:${os_ver}" in
    rhel:10*) pass "OS: RHEL ${os_ver}" ;;
    *) warn "OS: ${os_id} ${os_ver}; the M18 helper is planned on RHEL 10" ;;
  esac
else
  warn "OS: /etc/os-release not found (not a Linux helper?)"
fi

if have getenforce; then
  mode="$(getenforce 2>/dev/null || true)"
  if [ "${mode}" = "Enforcing" ]; then
    pass "SELinux: Enforcing"
  else
    warn "SELinux: ${mode}; keep it Enforcing and fix policy issues with booleans/contexts"
  fi
fi

for c in dig curl awk grep; do
  if have "${c}"; then pass "tool: ${c}"; else fail "tool: ${c} missing"; fi
done
for c in openshift-install oc nmstatectl chronyd; do
  if have "${c}"; then
    pass "tool: ${c}"
  else
    warn "tool: ${c} not found (needed on the machine that creates the agent ISO / runs checks)"
  fi
done
if ! have sha512sum && ! have shasum; then
  fail "tool: sha512sum (coreutils) missing"
fi

# ---- 2. Services (helper only) ---------------------------------------------
if [ "${LOCAL}" -eq 1 ]; then
  section "2. Helper services"
  if have systemctl; then
    if systemctl is-active --quiet named; then
      pass "DNS: named.service active"
    elif systemctl is-active --quiet dnsmasq; then
      pass "DNS: dnsmasq.service active"
    else
      fail "DNS: neither named nor dnsmasq is active"
    fi
    if systemctl is-active --quiet named && systemctl is-active --quiet dnsmasq; then
      warn "DNS: named and dnsmasq both active; only one may own port 53 on the helper address"
    fi
    svcs="chronyd httpd"
    [ "${VARIANT}" = "haproxy" ] && [ "${TOPOLOGY}" != "sno" ] && svcs="${svcs} haproxy"
    for s in ${svcs}; do
      if systemctl is-active --quiet "${s}"; then
        pass "service: ${s} active"
      else
        fail "service: ${s} not active"
      fi
    done
    if [ "${VARIANT}" = "vip" ] && systemctl is-active --quiet haproxy; then
      warn "service: haproxy active although --variant vip; VIP clusters do not use the helper load balancer"
    fi
  else
    warn "systemctl not found; services not checked"
  fi
else
  section "2. Helper services"
  info "skipped (add --local on the helper)"
fi

# ---- 3-5. DNS, LB, NTP -----------------------------------------------------
section "3. DNS"
dns_args=(--env "${RESOLVED_ENV}" --topology "${TOPOLOGY}")
[ "${OFFLINE}" -eq 1 ] && dns_args+=(--offline)
run_sub "verify-dns" bash "${SCRIPT_DIR}/verify-dns.sh" "${dns_args[@]}"

section "4. Load balancer"
if [ "${VARIANT}" = "vip" ] || [ "${TOPOLOGY}" = "sno" ]; then
  info "skipped: no external load balancer for --variant vip or a single-node cluster"
else
  lb_args=(--env "${RESOLVED_ENV}")
  [ "${LOCAL}" -eq 1 ] && lb_args+=(--local)
  [ -n "${ZONE}" ] && lb_args+=(--zone "${ZONE}")
  run_sub "verify-lb" bash "${SCRIPT_DIR}/verify-lb.sh" "${lb_args[@]}"
fi

section "5. NTP"
ntp_args=(--env "${RESOLVED_ENV}")
[ "${LOCAL}" -eq 1 ] && ntp_args+=(--local)
[ -n "${ZONE}" ] && ntp_args+=(--zone "${ZONE}")
run_sub "verify-ntp" bash "${SCRIPT_DIR}/verify-ntp.sh" "${ntp_args[@]}"

# ---- 6. HTTP file server ---------------------------------------------------
section "6. HTTP file server"
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "${HTTP_BASE_URL%/}/" || true)"
case "${code}" in
  200) pass "GET ${HTTP_BASE_URL%/}/ -> 200" ;;
  403) warn "GET ${HTTP_BASE_URL%/}/ -> 403 (directory listing off, or this host is outside 'Require ip')" ;;
  *) fail "GET ${HTTP_BASE_URL%/}/ -> '${code:-no answer}' (httpd on ${HTTP_PORT:-8080}? firewalld? SELinux context?)" ;;
esac

# ---- 7. Ignition files -----------------------------------------------------
section "7. Ignition files"
if [ -z "${IGNITION_FILES}" ]; then
  info "skipped (UPI only: --ignition <dir>/bootstrap.ign --ignition <dir>/master.ign ...)"
else
  tmp_dl="$(mktemp)"
  trap 'rm -f "${tmp_dl}"' EXIT
  for f in ${IGNITION_FILES}; do
    base="$(basename "${f}")"
    url="${HTTP_BASE_URL%/}/${base}"
    if [ ! -r "${f}" ]; then
      fail "${base}: local file not readable: ${f}"
      continue
    fi
    # JSON syntax (content is never printed).
    if have python3; then
      if python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "${f}" 2>/dev/null; then
        pass "${base}: valid JSON"
      else
        fail "${base}: not valid JSON"
      fi
    elif have jq; then
      if jq -e . "${f}" >/dev/null 2>&1; then pass "${base}: valid JSON"; else fail "${base}: not valid JSON"; fi
    else
      info "${base}: JSON syntax not checked (no python3 or jq)"
    fi
    # The docs: use Ignition config files within 12 hours; the certificates
    # in them are renewed after 24 hours.
    if [ -n "$(find "${f}" -mmin +1440 2>/dev/null)" ]; then
      fail "${base}: older than 24 hours; its certificates may have expired (regenerate)"
    elif [ -n "$(find "${f}" -mmin +720 2>/dev/null)" ]; then
      warn "${base}: older than 12 hours; the docs say to use Ignition files within 12 hours (install soon or regenerate)"
    else
      pass "${base}: younger than 12 hours"
    fi
    # Served copy must be byte-identical.
    if curl -fsS --max-time 15 -o "${tmp_dl}" "${url}" 2>/dev/null; then
      if [ "$(sha512 "${f}")" = "$(sha512 "${tmp_dl}")" ]; then
        pass "${base}: served copy matches (sha512) at ${url}"
      else
        fail "${base}: served copy differs from the local file at ${url}"
      fi
    else
      fail "${base}: cannot download ${url} (file copied? mode 0644? SELinux context: restorecon -Rv /var/www/html/ocp)"
    fi
    if [ "$(find "${f}" -perm -o=r 2>/dev/null)" = "${f}" ]; then
      info "${base}: local copy is world-readable; it holds cluster credentials, keep the install dir private"
    fi
  done
  rm -f "${tmp_dl}"
  trap - EXIT
fi

# ---- 8. Install directory --------------------------------------------------
section "8. Install directory"
if [ -z "${INSTALL_DIR}" ]; then
  info "skipped (--install-dir DIR)"
else
  ic="${INSTALL_DIR%/}/install-config.yaml"
  ac="${INSTALL_DIR%/}/agent-config.yaml"
  if [ ! -d "${INSTALL_DIR}" ]; then
    fail "install dir not found: ${INSTALL_DIR}"
  else
    if ! have git; then
      warn "git not found; cannot check that the install dir is outside a git work tree (keep it out of any repository)"
    elif git -C "${INSTALL_DIR}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      fail "install dir is inside a git work tree; move it out (pull secret, kubeconfig, Ignition must never be committed)"
    else
      pass "install dir is not inside a git work tree"
    fi
    if [ -f "${ic}" ]; then
      if grep -q '<PULL_SECRET_JSON>' "${ic}"; then fail "install-config.yaml: <PULL_SECRET_JSON> placeholder not replaced"; else pass "install-config.yaml: pull secret placeholder replaced"; fi
      if grep -q '<SSH_PUBLIC_KEY>' "${ic}"; then fail "install-config.yaml: <SSH_PUBLIC_KEY> placeholder not replaced"; else pass "install-config.yaml: SSH key placeholder replaced"; fi
      if grep -Eq '^sshKey:.*PRIVATE' "${ic}"; then fail "install-config.yaml: sshKey looks like a private key; use the .pub content"; fi
      want_name="${CLUSTER_NAME}"
      [ "${TOPOLOGY}" = "sno" ] && want_name="${SNO_CLUSTER_NAME:-sno}"
      if grep -Eq "^[[:space:]]+name:[[:space:]]*['\"]?${want_name}['\"]?[[:space:]]*\$" "${ic}"; then
        pass "install-config.yaml: metadata.name ${want_name} found"
      else
        warn "install-config.yaml: metadata.name ${want_name} not found (must match the DNS records)"
      fi
      if grep -Eq "^baseDomain:[[:space:]]*['\"]?${BASE_DOMAIN}['\"]?[[:space:]]*\$" "${ic}"; then
        pass "install-config.yaml: baseDomain ${BASE_DOMAIN}"
      else
        fail "install-config.yaml: baseDomain is not ${BASE_DOMAIN} (must match the DNS zone)"
      fi
      if grep -Eq 'cidr:[[:space:]]*10\.88\.' "${ic}"; then
        fail "install-config.yaml: a network overlaps 10.88.0.0/16 (Podman default network)"
      fi
      if grep -Eq '^[[:space:]]+(apiVIP|ingressVIP):' "${ic}"; then
        warn "install-config.yaml: singular apiVIP/ingressVIP are deprecated; use apiVIPs/ingressVIPs"
      fi
      if [ "$(find "${ic}" -perm -o=r 2>/dev/null)" = "${ic}" ]; then
        warn "install-config.yaml is world-readable and contains the pull secret (chmod 600)"
      fi
    else
      fail "install-config.yaml not found in ${INSTALL_DIR} (already consumed by a previous 'agent create image'?)"
    fi
    if [ "${TOPOLOGY}" != "upi" ]; then
      if [ -f "${ac}" ]; then
        if grep -Eq '^apiVersion:[[:space:]]*v1beta1[[:space:]]*$' "${ac}"; then
          pass "agent-config.yaml: apiVersion v1beta1"
        else
          warn "agent-config.yaml: apiVersion is not v1beta1"
        fi
        want_rv="${RENDEZVOUS_IP:-}"
        [ "${TOPOLOGY}" = "sno" ] && want_rv="${SNO_IP:-}"
        if [ -n "${want_rv}" ] && grep -Eq "^rendezvousIP:[[:space:]]*['\"]?${want_rv}['\"]?[[:space:]]*\$" "${ac}"; then
          pass "agent-config.yaml: rendezvousIP ${want_rv}"
        else
          fail "agent-config.yaml: rendezvousIP is not ${want_rv:-set in the env file}"
        fi
      else
        fail "agent-config.yaml not found in ${INSTALL_DIR}"
      fi
    fi
  fi
fi

# ---- 9. Free addresses -----------------------------------------------------
section "9. Address conflicts"
if [ "${CHECK_FREE_IPS}" -eq 0 ]; then
  info "skipped (--check-free-ips)"
elif ! have ping; then
  warn "ping not found; address conflicts not checked"
else
  if [ "${TOPOLOGY}" = "sno" ]; then
    ips="${SNO_IP:-}"
  else
    ips="${MASTER_IPS:-}"
    [ "${TOPOLOGY}" != "compact" ] && ips="${ips} ${WORKER_IPS:-}"
    [ "${TOPOLOGY}" = "upi" ] && ips="${ips} ${BOOTSTRAP_IP:-}"
    [ "${VARIANT}" = "vip" ] && ips="${ips} ${API_IP:-} ${APPS_IP:-}"
  fi
  for ip in ${ips}; do
    if ping -c 1 -W 1 "${ip}" >/dev/null 2>&1; then
      warn "${ip} answers ping: already in use (fine only if that node is installed already)"
    else
      pass "${ip} does not answer ping (looks free)"
    fi
  done
fi

summary "preflight-baremetal"
