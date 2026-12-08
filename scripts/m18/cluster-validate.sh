#!/usr/bin/env bash
#
# cluster-validate.sh - post-installation health check of a freshly
# installed OpenShift cluster (LAB-18-11; also usable after LAB-17-06).
#
# Purpose:
#   Read-only checks with "oc" against the cluster of the current kubeconfig:
#     - logged in, which API server and user
#     - API /readyz
#     - ClusterVersion: Available=True, Progressing=False, Failing not True
#     - nodes: all Ready, counts per role match --masters / --workers
#     - ClusterOperators: Available=True, Progressing=False, Degraded=False
#     - MachineConfigPools: Updated=True, Degraded=False
#     - pending CertificateSigningRequests (should be 0 after installation)
#
# Usage:
#   cluster-validate.sh [--masters N] [--workers N]
#   cluster-validate.sh --help
#
# Uses the kubeconfig from $KUBECONFIG or ~/.kube/config; needs a user that
# can read cluster-scoped objects (cluster-admin right after installation,
# e.g. KUBECONFIG=<install-dir>/auth/kubeconfig). The kubeconfig and the
# kubeadmin password are secrets: keep them outside any git repository.
#
# Read-only: only "oc get", "oc whoami" and a GET on /readyz. It never
# approves CSRs or changes any object; it prints the command to run instead.
#
# Exit codes: 0 all checks passed (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-m18.sh
. "${SCRIPT_DIR}/lib-m18.sh"

usage() {
  cat <<'EOF'
cluster-validate.sh - post-installation health check (read-only)

Usage:
  cluster-validate.sh [options]

Options:
  --masters N   Expected control plane nodes (default 3; 1 for single node).
  --workers N   Expected nodes that carry only the worker role (default 2;
                0 for compact 3-node and single node).
  -h, --help    Show this help and exit.

Uses $KUBECONFIG (or ~/.kube/config). Only reads; prints the commands to
fix what it finds instead of running them.
Exit codes: 0 passed (warnings allowed), 1 a check failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'cluster-validate.sh --help' for usage." >&2
  exit 2
}

WANT_MASTERS=3
WANT_WORKERS=2
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --masters) [ "$#" -ge 2 ] || die_usage "--masters needs a number"; WANT_MASTERS="$2"; shift 2 ;;
    --workers) [ "$#" -ge 2 ] || die_usage "--workers needs a number"; WANT_WORKERS="$2"; shift 2 ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
for n in "${WANT_MASTERS}" "${WANT_WORKERS}"; do
  case "${n}" in ''|*[!0-9]*) die_usage "--masters/--workers must be whole numbers" ;; esac
done

have oc || { echo "ERROR: oc not found in PATH" >&2; exit 2; }

section "Session"
if user="$(oc whoami 2>/dev/null)"; then
  pass "logged in as ${user} on $(oc whoami --show-server 2>/dev/null || echo '?')"
else
  fail "not logged in (export KUBECONFIG=<install-dir>/auth/kubeconfig or oc login)"
  summary "cluster-validate" || exit 1
fi

section "API"
if [ "$(oc get --raw /readyz 2>/dev/null || true)" = "ok" ]; then
  pass "/readyz -> ok"
else
  fail "/readyz did not return ok"
fi

section "ClusterVersion"
cv="$(oc get clusterversion version -o jsonpath='{.status.desired.version}{"|"}{range .status.conditions[*]}{.type}={.status}{";"}{end}' 2>/dev/null || true)"
if [ -z "${cv}" ]; then
  fail "cannot read clusterversion/version"
else
  ver="${cv%%|*}"; conds="${cv#*|}"
  case "${conds}" in
    *"Available=True;"*) pass "version ${ver}: Available=True" ;;
    *) fail "version ${ver}: not Available (oc get clusterversion; oc describe clusterversion version)" ;;
  esac
  case "${conds}" in
    *"Progressing=False;"*) pass "version ${ver}: Progressing=False" ;;
    *) warn "version ${ver}: still Progressing (installation or update not finished)" ;;
  esac
  case "${conds}" in
    *"Failing=True;"*) fail "version ${ver}: Failing=True (oc adm upgrade; oc describe clusterversion version)" ;;
  esac
fi

section "Nodes"
nodes="$(oc get nodes -o jsonpath='{range .items[*]}{.metadata.name}{" "}{range .status.conditions[?(@.type=="Ready")]}{.status}{end}{"\n"}{end}' 2>/dev/null || true)"
if [ -z "${nodes}" ]; then
  fail "cannot list nodes"
else
  notready=""
  while read -r name ready; do
    [ -n "${name}" ] || continue
    [ "${ready}" = "True" ] || notready="${notready} ${name}"
  done <<EOF
${nodes}
EOF
  if [ -z "${notready}" ]; then pass "all nodes Ready"; else fail "not Ready:${notready} (oc describe node <name>)"; fi
  # Role labels have empty values, so count with label selectors. In compact
  # and single-node clusters the control plane nodes also carry the worker
  # role; they are not counted as worker-only.
  masters="$(oc get nodes -l 'node-role.kubernetes.io/control-plane' -o name 2>/dev/null | wc -l | tr -d ' ' || true)"
  others="$(oc get nodes -l 'node-role.kubernetes.io/worker,!node-role.kubernetes.io/control-plane' -o name 2>/dev/null | wc -l | tr -d ' ' || true)"
  if [ "${masters}" -eq "${WANT_MASTERS}" ]; then
    pass "control plane nodes: ${masters}"
  else
    fail "control plane nodes: ${masters}, expected ${WANT_MASTERS}"
  fi
  if [ "${others}" -eq "${WANT_WORKERS}" ]; then
    pass "worker-only nodes: ${others}"
  else
    fail "worker-only nodes: ${others}, expected ${WANT_WORKERS} (pending CSRs? see below)"
  fi
fi

section "ClusterOperators"
cos="$(oc get clusteroperators -o jsonpath='{range .items[*]}{.metadata.name}{" "}{range .status.conditions[*]}{.type}={.status}{";"}{end}{"\n"}{end}' 2>/dev/null || true)"
if [ -z "${cos}" ]; then
  fail "cannot list clusteroperators"
else
  bad=0; total=0
  while read -r name conds; do
    [ -n "${name}" ] || continue
    total=$((total + 1))
    problem=""
    case "${conds}" in *"Available=True;"*) ;; *) problem="${problem} not-Available" ;; esac
    case "${conds}" in *"Degraded=True;"*) problem="${problem} Degraded" ;; esac
    case "${conds}" in *"Progressing=True;"*) problem="${problem} Progressing" ;; esac
    if [ -n "${problem}" ]; then
      bad=$((bad + 1))
      fail "clusteroperator ${name}:${problem} (oc describe clusteroperator ${name})"
    fi
  done <<EOF
${cos}
EOF
  [ "${bad}" -eq 0 ] && pass "all ${total} clusteroperators Available, not Progressing, not Degraded"
fi

section "MachineConfigPools"
mcps="$(oc get machineconfigpools -o jsonpath='{range .items[*]}{.metadata.name}{" "}{range .status.conditions[*]}{.type}={.status}{";"}{end}{"\n"}{end}' 2>/dev/null || true)"
if [ -z "${mcps}" ]; then
  fail "cannot list machineconfigpools"
else
  while read -r name conds; do
    [ -n "${name}" ] || continue
    case "${conds}" in
      *"Degraded=True;"*) fail "mcp ${name}: Degraded (oc describe mcp ${name})" ;;
      *"Updated=True;"*) pass "mcp ${name}: Updated" ;;
      *) warn "mcp ${name}: still updating" ;;
    esac
  done <<EOF
${mcps}
EOF
fi

section "Certificate signing requests"
# A CSR without any condition (Approved/Denied/Failed) is pending.
if ! csrs="$(oc get csr -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.conditions[*].type}{"\n"}{end}' 2>/dev/null)"; then
  csrs="__error__"
fi
pending="$(printf '%s\n' "${csrs}" | awk 'NF==1 && $1!="__error__"' | wc -l | tr -d ' ')"
if [ "${csrs}" = "__error__" ]; then
  fail "cannot list certificatesigningrequests"
elif [ "${pending}" = "0" ]; then
  pass "no pending CSRs"
else
  warn "${pending} pending CSR(s): review with 'oc get csr' and approve only the ones you expect (oc adm certificate approve <name>)"
fi

summary "cluster-validate"
