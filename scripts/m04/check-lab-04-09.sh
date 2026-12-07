#!/usr/bin/env bash
#
# check-lab-04-09.sh - read-only checker for LAB-04-09 ("fix broken manifests").
#
# Purpose:
#   Checks the expected end state of the "shop" application from the lab's
#   Verification section:
#     - ConfigMap shop-settings exists and has the SHOP_TITLE key
#     - Deployment shop has 2 desired replicas and 2 ready replicas
#     - every non-terminating Pod with label app=shop is Ready
#     - the EndpointSlice of Service shop has ready endpoints on port 8080
#     - http://shop answers with HTTP 200
#     - SHOP_TITLE inside a shop Pod equals "M04 Shop"
#   It does not reveal which fault is still present; it only reports which
#   expected property is missing.
#
# Usage:
#   check-lab-04-09.sh [options]
#   check-lab-04-09.sh --help
#
# Read-only: the script only runs get/exec/port-forward. It never creates,
# changes or deletes cluster objects. "exec" runs curl/printenv inside
# existing Pods, exactly as the lab's Verification section does.
#
# Requirements: kubectl (or oc) configured for the lab cluster; curl on the
# host only for --method port-forward. Works with bash 3.2 (macOS) and later.

set -euo pipefail

readonly APP="shop"
readonly CONFIGMAP="shop-settings"
readonly EXPECTED_REPLICAS="2"
readonly CONTAINER_PORT="8080"
readonly SERVICE_PORT="80"

NAMESPACE=""
CONTEXT=""
METHOD="auto"
CLIENT_POD="client"
LOCAL_PORT="18089"
EXPECTED_TITLE="M04 Shop"
KUBECTL="${KUBECTL:-}"

PF_PID=""
PF_LOG=""
FAILS=0

usage() {
  cat <<'EOF'
check-lab-04-09.sh - read-only checker for LAB-04-09 ("fix broken manifests")

Usage:
  check-lab-04-09.sh [options]

Options:
  -n, --namespace NS       Namespace to check (default: namespace of the
                           current kubeconfig context, else "default").
      --context CTX        kubeconfig context to use (default: current context).
      --method METHOD      How to send the HTTP request to Service shop:
                             exec          kubectl exec CLIENT -- curl http://shop
                                           (the method used in the lab)
                             port-forward  kubectl port-forward svc/shop and curl
                                           from this machine
                             auto          exec if the client Pod is Running,
                                           otherwise port-forward (default)
      --client POD         Client Pod used by --method exec (default: client).
      --local-port PORT    Local port for --method port-forward (default: 18089).
      --expected-title T   Expected SHOP_TITLE value (default: "M04 Shop").
  -h, --help               Show this help.

Environment:
  KUBECTL                  CLI to use (default: kubectl, or oc if kubectl is
                           not installed).

Exit codes:
  0  every check passed
  1  at least one check failed
  2  usage error or missing prerequisite

The script is read-only: it never creates, changes or deletes cluster objects.
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 2
}

pass() { printf 'PASS  %s\n' "$*"; }
fail() { printf 'FAIL  %s\n' "$*"; FAILS=$((FAILS + 1)); }
info() { printf 'INFO  %s\n' "$*"; }

cleanup() {
  if [ -n "${PF_PID}" ]; then
    kill "${PF_PID}" >/dev/null 2>&1 || true
    wait "${PF_PID}" 2>/dev/null || true
  fi
  if [ -n "${PF_LOG}" ]; then
    rm -f "${PF_LOG}"
  fi
}
trap cleanup EXIT

need_value() {
  # $1 = option name, $2 = number of remaining arguments
  if [ "$2" -lt 2 ]; then
    die "option $1 needs a value (see --help)"
  fi
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      -h|--help) usage; exit 0 ;;
      -n|--namespace) need_value "$1" "$#"; NAMESPACE="$2"; shift 2 ;;
      --context) need_value "$1" "$#"; CONTEXT="$2"; shift 2 ;;
      --method) need_value "$1" "$#"; METHOD="$2"; shift 2 ;;
      --client) need_value "$1" "$#"; CLIENT_POD="$2"; shift 2 ;;
      --local-port) need_value "$1" "$#"; LOCAL_PORT="$2"; shift 2 ;;
      --expected-title) need_value "$1" "$#"; EXPECTED_TITLE="$2"; shift 2 ;;
      *) die "unknown argument: $1 (see --help)" ;;
    esac
  done

  case "${METHOD}" in
    auto|exec|port-forward) ;;
    *) die "--method must be auto, exec or port-forward" ;;
  esac
  case "${LOCAL_PORT}" in
    ''|*[!0-9]*) die "--local-port must be a number" ;;
  esac
  if [ "${LOCAL_PORT}" -lt 1024 ] || [ "${LOCAL_PORT}" -gt 65535 ]; then
    die "--local-port must be between 1024 and 65535"
  fi
}

# Context-only wrapper (no namespace), used before the namespace is known.
kc() {
  if [ -n "${CONTEXT}" ]; then
    "${KUBECTL}" --context "${CONTEXT}" "$@"
  else
    "${KUBECTL}" "$@"
  fi
}

# Context + namespace wrapper for every namespaced call.
k() {
  kc --namespace "${NAMESPACE}" "$@"
}

pick_cli() {
  if [ -n "${KUBECTL}" ]; then
    command -v "${KUBECTL}" >/dev/null 2>&1 || die "KUBECTL=${KUBECTL} not found in PATH"
  elif command -v kubectl >/dev/null 2>&1; then
    KUBECTL="kubectl"
  elif command -v oc >/dev/null 2>&1; then
    KUBECTL="oc"
  else
    die "neither kubectl nor oc found in PATH (see LAB-04-01 Step 3)"
  fi
}

resolve_target() {
  local current_ctx
  current_ctx="$(kc config current-context 2>/dev/null || true)"
  if [ -z "${CONTEXT}" ] && [ -z "${current_ctx}" ]; then
    die "no current kubeconfig context; create the cluster first (LAB-04-01)"
  fi
  if [ -z "${NAMESPACE}" ]; then
    NAMESPACE="$(kc config view --minify -o jsonpath='{..namespace}' 2>/dev/null || true)"
    if [ -z "${NAMESPACE}" ]; then
      NAMESPACE="default"
    fi
  fi
  info "cli=${KUBECTL} context=${CONTEXT:-${current_ctx}} namespace=${NAMESPACE}"
}

check_configmap() {
  local title
  if ! k get configmap "${CONFIGMAP}" -o name >/dev/null 2>&1; then
    fail "ConfigMap ${CONFIGMAP} not found"
    return 0
  fi
  title="$(k get configmap "${CONFIGMAP}" -o jsonpath='{.data.SHOP_TITLE}' 2>/dev/null || true)"
  if [ -n "${title}" ]; then
    pass "ConfigMap ${CONFIGMAP} has key SHOP_TITLE"
  else
    fail "ConfigMap ${CONFIGMAP} has no SHOP_TITLE key (or it is empty)"
  fi
}

check_deployment() {
  local desired ready
  if ! k get deployment "${APP}" -o name >/dev/null 2>&1; then
    fail "Deployment ${APP} not found (check the kubectl apply output)"
    return 0
  fi
  desired="$(k get deployment "${APP}" -o jsonpath='{.spec.replicas}' 2>/dev/null || true)"
  ready="$(k get deployment "${APP}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || true)"
  desired="${desired:-0}"
  ready="${ready:-0}"
  if [ "${desired}" = "${EXPECTED_REPLICAS}" ] && [ "${ready}" = "${EXPECTED_REPLICAS}" ]; then
    pass "Deployment ${APP}: ${ready}/${desired} replicas ready"
  else
    fail "Deployment ${APP}: ${ready}/${desired} replicas ready (expected ${EXPECTED_REPLICAS}/${EXPECTED_REPLICAS})"
  fi
}

check_pods() {
  local rows total=0 ready=0 restarts=0 name phase cond deleting rc
  rows="$(k get pods -l "app=${APP}" -o jsonpath='{range .items[*]}{.metadata.name}{"|"}{.status.phase}{"|"}{.status.conditions[?(@.type=="Ready")].status}{"|"}{.metadata.deletionTimestamp}{"\n"}{end}' 2>/dev/null || true)"
  while IFS='|' read -r name phase cond deleting; do
    [ -n "${name}" ] || continue
    # Pods of an old ReplicaSet that are being deleted do not count.
    [ -z "${deleting}" ] || continue
    total=$((total + 1))
    if [ "${phase}" = "Running" ] && [ "${cond}" = "True" ]; then
      ready=$((ready + 1))
    fi
  done <<EOF
${rows}
EOF
  if [ "${total}" -gt 0 ] && [ "${ready}" -eq "${total}" ]; then
    pass "Pods app=${APP}: ${ready}/${total} Running and Ready"
  else
    fail "Pods app=${APP}: ${ready}/${total} Running and Ready (run: kubectl get pods -l app=${APP})"
  fi
  rc="$(k get pods -l "app=${APP}" -o jsonpath='{range .items[*]}{range .status.containerStatuses[*]}{.restartCount}{"\n"}{end}{end}' 2>/dev/null || true)"
  while read -r name; do
    [ -n "${name}" ] || continue
    restarts=$((restarts + name))
  done <<EOF
${rc}
EOF
  info "total container restarts in app=${APP} Pods: ${restarts} (lab expects 0)"
}

check_endpoints() {
  local ports ready_count=0 value has_port="no"
  ports="$(k get endpointslices -l "kubernetes.io/service-name=${APP}" -o jsonpath='{range .items[*]}{range .ports[*]}{.port}{"\n"}{end}{end}' 2>/dev/null || true)"
  while read -r value; do
    if [ "${value}" = "${CONTAINER_PORT}" ]; then
      has_port="yes"
    fi
  done <<EOF
${ports}
EOF
  value="$(k get endpointslices -l "kubernetes.io/service-name=${APP}" -o jsonpath='{range .items[*]}{range .endpoints[*]}{.conditions.ready}{"\n"}{end}{end}' 2>/dev/null || true)"
  ready_count="$(printf '%s\n' "${value}" | grep -c '^true$' || true)"
  if ! k get service "${APP}" -o name >/dev/null 2>&1; then
    fail "Service ${APP} not found"
    return 0
  fi
  if [ "${ready_count}" -ge "${EXPECTED_REPLICAS}" ] && [ "${has_port}" = "yes" ]; then
    pass "EndpointSlice of Service ${APP}: ${ready_count} ready endpoints on port ${CONTAINER_PORT}"
  else
    fail "EndpointSlice of Service ${APP}: ${ready_count} ready endpoints, port ${CONTAINER_PORT} present: ${has_port}"
  fi
}

http_via_exec() {
  k exec "${CLIENT_POD}" -- curl -s -m 3 -o /dev/null -w '%{http_code}' "http://${APP}" 2>/dev/null || true
}

http_via_port_forward() {
  local i
  command -v curl >/dev/null 2>&1 || { echo "nocurl"; return 0; }
  PF_LOG="$(mktemp "${TMPDIR:-/tmp}/check-lab-04-09.XXXXXX")"
  k port-forward "svc/${APP}" "${LOCAL_PORT}:${SERVICE_PORT}" >"${PF_LOG}" 2>&1 &
  PF_PID=$!
  i=0
  while [ "${i}" -lt 20 ]; do
    if grep -q 'Forwarding from' "${PF_LOG}" 2>/dev/null; then
      break
    fi
    if ! kill -0 "${PF_PID}" 2>/dev/null; then
      break
    fi
    sleep 0.5
    i=$((i + 1))
  done
  curl -s -m 3 -o /dev/null -w '%{http_code}' "http://127.0.0.1:${LOCAL_PORT}/" 2>/dev/null || true
}

check_http() {
  local method="${METHOD}" phase code
  if [ "${method}" = "auto" ]; then
    phase="$(k get pod "${CLIENT_POD}" -o jsonpath='{.status.phase}' 2>/dev/null || true)"
    if [ "${phase}" = "Running" ]; then
      method="exec"
    else
      method="port-forward"
      info "client Pod ${CLIENT_POD} is not Running; using port-forward"
    fi
  fi
  if [ "${method}" = "exec" ]; then
    code="$(http_via_exec)"
    code="${code:-000}"
    if [ "${code}" = "200" ]; then
      pass "HTTP ${code} from http://${APP} (exec in Pod ${CLIENT_POD})"
    else
      fail "HTTP ${code} from http://${APP} (exec in Pod ${CLIENT_POD}; 000 = no answer or Pod missing)"
    fi
  else
    code="$(http_via_port_forward)"
    if [ "${code}" = "nocurl" ]; then
      fail "curl not found on this machine; use --method exec"
      return 0
    fi
    code="${code:-000}"
    if [ "${code}" = "200" ]; then
      pass "HTTP ${code} from svc/${APP} (port-forward 127.0.0.1:${LOCAL_PORT})"
    else
      fail "HTTP ${code} from svc/${APP} (port-forward 127.0.0.1:${LOCAL_PORT}; 000 = no answer)"
      if [ -n "${PF_LOG}" ] && [ -s "${PF_LOG}" ]; then
        sed -e 's/^/      port-forward: /' "${PF_LOG}" | head -n 3
      fi
    fi
  fi
}

check_title() {
  local value
  value="$(k exec "deploy/${APP}" -- printenv SHOP_TITLE 2>/dev/null || true)"
  if [ "${value}" = "${EXPECTED_TITLE}" ]; then
    pass "SHOP_TITLE in a ${APP} Pod is \"${value}\""
  else
    fail "SHOP_TITLE in a ${APP} Pod is \"${value}\" (expected \"${EXPECTED_TITLE}\")"
  fi
}

main() {
  parse_args "$@"
  pick_cli
  resolve_target
  check_configmap
  check_deployment
  check_pods
  check_endpoints
  check_http
  check_title
  info "not checked here: 'delete -f . && apply -f .' gives the same result, and the diagnosis record (teshis-kaydi.md)"
  if [ "${FAILS}" -eq 0 ]; then
    echo "RESULT: all checks passed"
    exit 0
  fi
  echo "RESULT: ${FAILS} check(s) failed"
  exit 1
}

main "$@"
