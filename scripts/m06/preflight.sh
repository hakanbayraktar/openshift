#!/usr/bin/env bash
#
# preflight.sh - read-only pre-lab check for module M06 (OpenShift first steps).
#
# Purpose:
#   Answers "where am I and can I start the lab?" before any M06 lab:
#     - oc is installed and on PATH
#     - you are logged in (oc whoami)
#     - which API server / context / project is active
#     - the active cluster is OpenShift (route.openshift.io API group exists),
#       not the local kind cluster from M04
#     - oc client and server minor versions match (or differ by how much)
#     - you are not working as a cluster-admin user (kubeadmin, system:admin)
#     - the active project is not a default/system project
#     - HTTPS_PROXY is not pointing at the ENV-01 SOCKS tunnel while you talk
#       to another cluster (Developer Sandbox)
#     - you can create Deployments in the active project (oc auth can-i)
#
# Usage:
#   preflight.sh [options]
#   preflight.sh --help
#
# Read-only: the script only runs "oc version", "oc whoami", "oc project",
# "oc api-resources" and "oc auth can-i" (including "oc whoami --show-context").
# It never creates, changes or deletes cluster objects and never prints tokens.
#
# Requirements: oc. Works with bash 3.2 (macOS) and later.

set -euo pipefail

CONTEXT=""
EXPECT_USER=""
OC="${OC:-oc}"

PASSES=0
WARNS=0
FAILS=0

usage() {
  cat <<'EOF'
preflight.sh - read-only pre-lab check for module M06

Usage:
  preflight.sh [options]

Options:
      --context CTX        kubeconfig context to check (default: current context).
      --expect-user USER   Warn if the logged-in user is not USER
                           (e.g. --expect-user developer on OpenShift Local).
  -h, --help               Show this help.

Environment:
  OC                       oc binary to use (default: oc).

Exit codes:
  0  no failed check (warnings may exist)
  1  at least one check failed
  2  usage error

The script is read-only: it never creates, changes or deletes cluster objects
and never prints tokens.
EOF
}

pass() { PASSES=$((PASSES + 1)); printf 'PASS  %s\n' "$1"; }
warn() { WARNS=$((WARNS + 1)); printf 'WARN  %s\n' "$1"; }
fail() { FAILS=$((FAILS + 1)); printf 'FAIL  %s\n' "$1"; }
info() { printf 'INFO  %s\n' "$1"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --context)
      [ $# -ge 2 ] || { echo "error: --context needs a value" >&2; exit 2; }
      CONTEXT="$2"; shift 2 ;;
    --expect-user)
      [ $# -ge 2 ] || { echo "error: --expect-user needs a value" >&2; exit 2; }
      EXPECT_USER="$2"; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

# Build the oc command with an optional --context.
oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

# minor_of "5.0.3" -> "5.0" ; minor_of "v1.36.5" -> "1.36"
minor_of() {
  printf '%s\n' "$1" | sed -E 's/^v//; s/^([0-9]+)\.([0-9]+).*/\1.\2/'
}

echo "== M06 preflight =="

# 1. oc on PATH
if ! command -v "$OC" >/dev/null 2>&1; then
  fail "oc not found on PATH (ENV-01 VM: run 'eval \$(crc oc-env)'; ENV-00: see LAB-06-02)"
  echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
  exit 1
fi
pass "oc found: $(command -v "$OC")"

CLIENT_VERSION_OUT="$("$OC" version --client 2>/dev/null || true)"
CLIENT_VERSION="$(printf '%s\n' "$CLIENT_VERSION_OUT" | sed -n 's/^Client Version: //p' | head -n 1 || true)"
if [ -n "$CLIENT_VERSION" ]; then
  info "oc client version: ${CLIENT_VERSION}"
else
  warn "could not read the oc client version"
fi

# 2. logged in?
if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  fail "not logged in (run 'oc login', see LAB-06-02) or the cluster is unreachable"
  echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
  exit 1
fi
pass "logged in as: ${USER_NAME}"

SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"
ACTIVE_CONTEXT="$(oc_cmd whoami --show-context 2>/dev/null || true)"
info "API server: ${SERVER:-unknown}"
info "context: ${ACTIVE_CONTEXT:-unknown}"

# 3. environment hint
case "$SERVER" in
  *api.crc.testing*) info "environment: looks like ENV-01 (OpenShift Local)" ;;
  *127.0.0.1*|*localhost*) warn "API server is local (${SERVER}); this may be the M04 kind cluster, not OpenShift" ;;
  *) info "environment: remote cluster (ENV-00 Developer Sandbox or another OpenShift)" ;;
esac

# 4. is it OpenShift?
ROUTE_TYPES="$(oc_cmd api-resources --api-group=route.openshift.io -o name 2>/dev/null || true)"
if printf '%s\n' "$ROUTE_TYPES" | grep -q '^routes'; then
  pass "route.openshift.io API group found: this is an OpenShift cluster"
else
  fail "route.openshift.io API group not found: the active context is not OpenShift (check 'oc config get-contexts')"
fi

# 5. client/server version skew
VERSION_OUT="$(oc_cmd version 2>/dev/null || true)"
SERVER_VERSION="$(printf '%s\n' "$VERSION_OUT" | sed -n 's/^Server Version: //p' | head -n 1 || true)"
KUBE_VERSION="$(printf '%s\n' "$VERSION_OUT" | sed -n 's/^Kubernetes Version: //p' | head -n 1 || true)"
if [ -n "$SERVER_VERSION" ]; then
  info "OpenShift server version: ${SERVER_VERSION} (Kubernetes ${KUBE_VERSION:-unknown})"
  if [ -n "$CLIENT_VERSION" ]; then
    C_MINOR="$(minor_of "$CLIENT_VERSION")"
    S_MINOR="$(minor_of "$SERVER_VERSION")"
    if [ "$C_MINOR" = "$S_MINOR" ]; then
      pass "oc client ${C_MINOR} matches server ${S_MINOR}"
    else
      warn "oc client ${C_MINOR} differs from server ${S_MINOR}; download oc from the web console (? -> Command line tools)"
    fi
  fi
else
  warn "server version not readable (this is normal on some clusters for non-admin users)"
fi

# 6. not a cluster-admin identity
case "$USER_NAME" in
  kube:admin|kubeadmin|system:admin)
    warn "you are logged in as a cluster-admin user (${USER_NAME}); M06 labs use 'developer' (oc config use-context crc-developer)" ;;
  *)
    pass "not a cluster-admin login name" ;;
esac

if [ -n "$EXPECT_USER" ]; then
  if [ "$USER_NAME" = "$EXPECT_USER" ]; then
    pass "user matches --expect-user ${EXPECT_USER}"
  else
    warn "user is ${USER_NAME}, expected ${EXPECT_USER}"
  fi
fi

# 7. active project
PROJECT="$(oc_cmd project -q 2>/dev/null || true)"
if [ -z "$PROJECT" ]; then
  warn "no active project (ENV-01 'developer' has none until 'oc new-project')"
else
  case "$PROJECT" in
    default|kube-*|openshift|openshift-*)
      warn "active project '${PROJECT}' is a default/system project; do not run lab workloads here" ;;
    *)
      pass "active project: ${PROJECT}" ;;
  esac
fi

# 8. HTTPS_PROXY sanity
PROXY_VALUE="${HTTPS_PROXY:-${https_proxy:-}}"
if [ -n "$PROXY_VALUE" ]; then
  case "$SERVER" in
    *api.crc.testing*) info "HTTPS_PROXY is set (expected for ENV-01 from a Mac through the SOCKS tunnel)" ;;
    *) warn "HTTPS_PROXY is set (${PROXY_VALUE}) while talking to ${SERVER}; run 'unset HTTPS_PROXY' if this is the Sandbox" ;;
  esac
fi

# 9. can I work in this project?
if [ -n "$PROJECT" ]; then
  CAN_DEPLOY="$(oc_cmd auth can-i create deployments -n "$PROJECT" 2>/dev/null || true)"
  if [ "$CAN_DEPLOY" = "yes" ]; then
    pass "you can create Deployments in ${PROJECT}"
  else
    fail "you cannot create Deployments in ${PROJECT} (oc auth can-i returned '${CAN_DEPLOY:-error}')"
  fi
fi

echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
if [ "$FAILS" -gt 0 ]; then
  exit 1
fi
exit 0
