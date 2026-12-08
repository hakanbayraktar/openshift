#!/usr/bin/env bash
#
# pod-cases.sh - set up, check and reset the LAB-09-05 challenge cases.
#
# Purpose:
#   Module M09 (OpenShift architecture), LAB-09-05 "Who changed my Pod, who
#   rejected it?". The script builds the four challenge cases in a dedicated
#   project, reports their state without giving the answer, and removes the
#   project again. It creates exactly the objects listed in
#   modules/M09-openshift-architecture/instructor/challenge-solutions.md,
#   appendix A (instructor only; students should not read this script
#   before the challenge is over).
#
#   setup  (cluster-admin) creates project m09-lab05-<user> (label
#          course-lab=lab-09-05), LimitRange m09-lab05-limits,
#          ResourceQuota m09-lab05-quota, RoleBinding m09-lab05-student-admin
#          (ClusterRole admin for the developer user, in this project only)
#          and the Deployments case-1-web, case-3-api, case-4-legacy. It waits
#          until each of these three has a Pod, and only then creates
#          case-2-report: the order is part of the challenge. Re-running is
#          safe: existing objects are kept, missing ones are created.
#   check  (read-only, works as the developer user) prints READY or NOT READY
#          for each workload and whether the project rules are unchanged.
#          It never prints events, reasons or hints.
#   reset  (cluster-admin) dry run by default; with --yes and an interactive
#          confirmation it deletes the project, waits for it to disappear and
#          checks that no cluster-scoped object named m09-lab05* exists
#          (the script never creates one; this is a safety net).
#
# Usage:
#   pod-cases.sh setup|check|reset [options]
#   pod-cases.sh --help
#
# Safety:
#   - Only projects named m09-lab05-* are accepted; default, kube-*,
#     openshift and openshift-* are always refused.
#   - setup refuses a project that exists without the course-lab=lab-09-05
#     label; reset deletes only a project that carries it.
#   - setup and reset require cluster-admin rights (oc auth can-i '*' '*'
#     --all-namespaces); check does not.
#   - No cluster-scoped object is created. Tokens are never printed.
#
# Requirements: oc. Works with bash 3.2 (macOS) and later.

set -euo pipefail

CONTEXT=""
PROJECT=""
TARGET_USER=""
DO_DELETE=0
USE_UBI9=0
TIMEOUT=180
DIAGNOSIS_FILE="${HOME:-.}/m09/lab-09-05/diagnosis.md"
OC="${OC:-oc}"
POLL_INTERVAL="${M09_POLL_INTERVAL:-3}"

LAB_LABEL_KEY="course-lab"
LAB_LABEL_VALUE="lab-09-05"
PROJECT_PREFIX="m09-lab05-"
DEFAULT_TARGET_USER="developer"
LIMITRANGE="m09-lab05-limits"
QUOTA="m09-lab05-quota"
ROLEBINDING="m09-lab05-student-admin"
CASES="case-1-web case-2-report case-3-api case-4-legacy"
FIRST_CASES="case-1-web case-3-api case-4-legacy"

# Images: versions.yaml m04_lab_images (ubi10 default, ubi9 fallback for
# x86_64 CPUs below x86-64-v3).
HTTPD_IMAGE="registry.access.redhat.com/ubi10/httpd-24:10.3"
MINIMAL_IMAGE="registry.access.redhat.com/ubi10/ubi-minimal:10.3"
HTTPD_IMAGE_UBI9="registry.access.redhat.com/ubi9/httpd-24:9.8"
MINIMAL_IMAGE_UBI9="registry.access.redhat.com/ubi9/ubi-minimal:9.8"

# Expected project rules, as printed by the jsonpath queries in rules_state.
EXPECTED_LIMITS="Container;100m;128Mi;200m;256Mi;1;1Gi"
EXPECTED_QUOTA="10;2;1Gi"

PASSES=0
WARNS=0
FAILS=0

usage() {
  cat <<'EOF'
pod-cases.sh - set up, check and reset the LAB-09-05 challenge cases

Usage:
  pod-cases.sh setup [options]    create the project, its rules and the four cases
  pod-cases.sh check [options]    read-only: READY / NOT READY per case, rules unchanged?
  pod-cases.sh reset [options]    dry run; with --yes delete the project (asks first)

Options:
      --project NAME     Project to use; must start with m09-lab05-
                         (default: m09-lab05-<user>, see below).
      --user USER        OpenShift user who gets the admin role in the project
                         (setup; default: developer). Also used to build the
                         default project name on shared clusters.
      --yes              reset only: delete. Without it reset only lists.
                         With it reset still asks you to type the project name.
      --ubi9             setup only: use the UBI 9 images (CPUs below x86-64-v3).
      --timeout SEC      setup/reset: seconds to wait for Pods or project
                         deletion (default: 180).
      --diagnosis FILE   check only: notes file to look at
                         (default: ~/m09/lab-09-05/diagnosis.md).
      --context CTX      kubeconfig context to use (default: current context).
  -h, --help             Show this help.

Default project name:
  m09-lab05-<--user value> when --user is given, otherwise m09-lab05-$USER
  (your Linux user name), lower-cased; characters other than a-z, 0-9 and "-"
  become "-". Use the same options for setup, check and reset.

Environment:
  OC                     oc binary to use (default: oc).
  M09_POLL_INTERVAL      Seconds between polls while waiting (default: 3).

Exit codes:
  0  setup done / check found the project rules unchanged and all four
     workloads present (NOT READY is reported, not judged) / reset dry run
     finished or project deleted with nothing left
  1  not logged in, cluster or API problem, timeout, rules changed,
     workload or project missing, or a leftover found after reset
  2  usage error or refused (system or non-lab project, missing
     cluster-admin rights, no terminal or no confirmation for reset)

Rights: setup and reset need cluster-admin (kubeadmin); check works with
the developer user (project admin).
EOF
}

pass() { PASSES=$((PASSES + 1)); printf 'PASS  %s\n' "$1"; }
warn() { WARNS=$((WARNS + 1)); printf 'WARN  %s\n' "$1"; }
fail() { FAILS=$((FAILS + 1)); printf 'FAIL  %s\n' "$1"; }
info() { printf 'INFO  %s\n' "$1"; }
die()  { printf 'error: %s\n' "$2" >&2; exit "$1"; }

summary_and_exit() {
  echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
  if [ "$FAILS" -gt 0 ]; then
    exit 1
  fi
  exit 0
}

need_value() {
  [ $# -ge 2 ] && [ -n "$2" ] || die 2 "$1 needs a value"
}

# ---------------------------------------------------------------------------
# Arguments
# ---------------------------------------------------------------------------
ACTION=""
while [ $# -gt 0 ]; do
  case "$1" in
    setup|check|reset)
      [ -z "$ACTION" ] || die 2 "only one action allowed (got '${ACTION}' and '$1')"
      ACTION="$1"; shift ;;
    --project)   need_value "$@"; PROJECT="$2"; shift 2 ;;
    --user)      need_value "$@"; TARGET_USER="$2"; shift 2 ;;
    --yes)       DO_DELETE=1; shift ;;
    --ubi9)      USE_UBI9=1; shift ;;
    --timeout)   need_value "$@"; TIMEOUT="$2"; shift 2 ;;
    --diagnosis) need_value "$@"; DIAGNOSIS_FILE="$2"; shift 2 ;;
    --context)   need_value "$@"; CONTEXT="$2"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

if [ -z "$ACTION" ]; then
  echo "error: missing action (setup, check or reset)" >&2
  usage >&2
  exit 2
fi
if [ "$DO_DELETE" -eq 1 ] && [ "$ACTION" != "reset" ]; then
  die 2 "--yes is only valid with reset"
fi
if [ "$USE_UBI9" -eq 1 ] && [ "$ACTION" != "setup" ]; then
  die 2 "--ubi9 is only valid with setup"
fi
case "$TIMEOUT" in
  ''|*[!0-9]*) die 2 "--timeout must be a whole number of seconds" ;;
esac
case "$POLL_INTERVAL" in
  ''|*[!0-9]*) die 2 "M09_POLL_INTERVAL must be a whole number of seconds" ;;
esac
if [ "$USE_UBI9" -eq 1 ]; then
  HTTPD_IMAGE="$HTTPD_IMAGE_UBI9"
  MINIMAL_IMAGE="$MINIMAL_IMAGE_UBI9"
fi

# OpenShift user names: letters, digits and . _ @ + - (covers htpasswd and
# e-mail style names). "system:" users and groups contain ":" and are refused.
if [ -n "$TARGET_USER" ]; then
  case "$TARGET_USER" in
    *[!A-Za-z0-9._@+-]*) die 2 "--user '${TARGET_USER}' contains characters that are not allowed (system: users are refused)" ;;
  esac
fi

sanitize_name() {
  # lower-case; anything outside a-z0-9- becomes "-"; squeeze and trim "-"
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9-]/-/g' -e 's/--*/-/g' -e 's/^-//' -e 's/-$//'
}

if [ -z "$PROJECT" ]; then
  NAME_SOURCE="${TARGET_USER:-${USER:-}}"
  if [ -z "$NAME_SOURCE" ]; then
    NAME_SOURCE="$(id -un 2>/dev/null || true)"
  fi
  SUFFIX="$(sanitize_name "$NAME_SOURCE")"
  [ -n "$SUFFIX" ] || die 2 "cannot build a project name from the user name; use --project m09-lab05-<name>"
  PROJECT="${PROJECT_PREFIX}${SUFFIX}"
  # DNS-1123 label: at most 63 characters, must not end with "-".
  PROJECT="$(printf '%s' "$PROJECT" | cut -c1-63 | sed -e 's/-*$//')"
fi
[ -n "$TARGET_USER" ] || TARGET_USER="$DEFAULT_TARGET_USER"

case "$PROJECT" in
  default|kube-*|openshift|openshift-*)
    die 2 "refusing to use the default/system project '${PROJECT}'" ;;
esac
case "$PROJECT" in
  "${PROJECT_PREFIX}"?*) ;;
  *) die 2 "project '${PROJECT}' does not start with ${PROJECT_PREFIX}; this script only works on LAB-09-05 projects" ;;
esac
if [ "${#PROJECT}" -gt 63 ] || ! printf '%s\n' "$PROJECT" | grep -Eq '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$'; then
  die 2 "project '${PROJECT}' is not a valid name (lower-case a-z, 0-9, '-', at most 63 characters)"
fi

oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

# ---------------------------------------------------------------------------
# Common checks
# ---------------------------------------------------------------------------
USER_NAME=""
SERVER=""

require_login() {
  if ! command -v "$OC" >/dev/null 2>&1; then
    die 1 "oc not found on PATH (ENV-01 VM: run 'eval \$(crc oc-env)')"
  fi
  if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
    die 1 "not logged in (oc login) or the cluster is unreachable"
  fi
  SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"
  info "user: ${USER_NAME}"
  info "API server: ${SERVER:-unknown}"
  info "project: ${PROJECT}"
}

is_cluster_admin() {
  local out
  out="$(oc_cmd auth can-i '*' '*' --all-namespaces 2>/dev/null || true)"
  [ "$(printf '%s\n' "$out" | head -n 1)" = "yes" ]
}

require_cluster_admin() {
  if ! is_cluster_admin; then
    die 2 "${ACTION} needs cluster-admin rights ('oc auth can-i \"*\" \"*\" --all-namespaces' is not yes); log in as kubeadmin"
  fi
  pass "cluster-admin rights (oc auth can-i '*' '*' --all-namespaces: yes)"
}

project_exists() {
  oc_cmd get project "$PROJECT" -o name >/dev/null 2>&1
}

project_label() {
  oc_cmd get namespace "$PROJECT" -o "jsonpath={.metadata.labels.${LAB_LABEL_KEY}}" 2>/dev/null || true
}

project_phase() {
  oc_cmd get namespace "$PROJECT" -o 'jsonpath={.status.phase}' 2>/dev/null || true
}

# rules_state -> sets LIMITS_STATE and QUOTA_STATE (empty if missing)
LIMITS_STATE=""
QUOTA_STATE=""
rules_state() {
  LIMITS_STATE="$(oc_cmd get limitrange "$LIMITRANGE" -n "$PROJECT" \
    -o 'jsonpath={range .spec.limits[*]}{.type};{.defaultRequest.cpu};{.defaultRequest.memory};{.default.cpu};{.default.memory};{.max.cpu};{.max.memory}{"\n"}{end}' \
    2>/dev/null || true)"
  QUOTA_STATE="$(oc_cmd get resourcequota "$QUOTA" -n "$PROJECT" \
    -o 'jsonpath={.spec.hard.pods};{.spec.hard.requests\.cpu};{.spec.hard.requests\.memory}' \
    2>/dev/null || true)"
  LIMITS_STATE="$(printf '%s\n' "$LIMITS_STATE" | sed '/^$/d')"
}

# other_rules -> "type/name" of LimitRange/ResourceQuota objects other than
# the two lab rules, space separated (empty if none)
other_rules() {
  {
    oc_cmd get limitrange -n "$PROJECT" -o name 2>/dev/null | grep -vx "[^/]*/${LIMITRANGE}" || true
    oc_cmd get resourcequota -n "$PROJECT" -o name 2>/dev/null | grep -vx "[^/]*/${QUOTA}" || true
  } | tr '\n' ' ' | sed 's/ *$//'
}

# ---------------------------------------------------------------------------
# Manifests
# ---------------------------------------------------------------------------
rules_manifest() {
  cat <<EOF
apiVersion: v1
kind: LimitRange
metadata:
  name: ${LIMITRANGE}
  labels:
    ${LAB_LABEL_KEY}: ${LAB_LABEL_VALUE}
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: 100m
        memory: 128Mi
      default:
        cpu: 200m
        memory: 256Mi
      max:
        cpu: "1"
        memory: 1Gi
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: ${QUOTA}
  labels:
    ${LAB_LABEL_KEY}: ${LAB_LABEL_VALUE}
spec:
  hard:
    pods: "10"
    requests.cpu: "2"
    requests.memory: 1Gi
EOF
}

rolebinding_manifest() {
  # Same effect as: oc adm policy add-role-to-user admin USER -n PROJECT
  cat <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ${ROLEBINDING}
  labels:
    ${LAB_LABEL_KEY}: ${LAB_LABEL_VALUE}
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: admin
subjects:
  - apiGroup: rbac.authorization.k8s.io
    kind: User
    name: "${TARGET_USER}"
EOF
}

case_manifest() {
  case "$1" in
    case-1-web)
      # no resources: the LimitRange defaults are filled in at admission
      cat <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-1-web
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-1-web
  template:
    metadata:
      labels:
        app: case-1-web
    spec:
      containers:
        - name: web
          image: ${HTTPD_IMAGE}
          ports:
            - containerPort: 8080
EOF
      ;;
    case-2-report)
      # requests more memory than the quota has left once cases 1, 3, 4 run
      cat <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-2-report
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-2-report
  template:
    metadata:
      labels:
        app: case-2-report
    spec:
      containers:
        - name: report
          image: ${HTTPD_IMAGE}
          ports:
            - containerPort: 8080
          resources:
            requests:
              memory: 1Gi
            limits:
              memory: 1Gi
EOF
      ;;
    case-3-api)
      # nodeSelector that no node is expected to match
      cat <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-3-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-3-api
  template:
    metadata:
      labels:
        app: case-3-api
    spec:
      nodeSelector:
        disktype: ssd
      containers:
        - name: api
          image: ${HTTPD_IMAGE}
          ports:
            - containerPort: 8080
EOF
      ;;
    case-4-legacy)
      # the app insists on uid 0; the restricted SCC assigns a project UID
      cat <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-4-legacy
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-4-legacy
  template:
    metadata:
      labels:
        app: case-4-legacy
    spec:
      containers:
        - name: legacy
          image: ${MINIMAL_IMAGE}
          command:
            - sh
            - -c
            - 'if [ "\$(id -u)" != "0" ]; then echo "ERROR: this app must run as root (uid=\$(id -u))"; exit 1; fi; sleep infinity'
EOF
      ;;
    *) die 1 "internal error: unknown case $1" ;;
  esac
}

deployment_exists() {
  oc_cmd get deployment "$1" -n "$PROJECT" -o name >/dev/null 2>&1
}

pods_of() {
  oc_cmd get pods -n "$PROJECT" -l "app=$1" -o name 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# setup
# ---------------------------------------------------------------------------
do_setup() {
  echo "== M09 LAB-09-05 setup =="
  require_login
  info "admin role for user: ${TARGET_USER}"
  info "images: ${HTTPD_IMAGE}, ${MINIMAL_IMAGE}"
  require_cluster_admin

  if ! oc_cmd api-resources --api-group=project.openshift.io -o name 2>/dev/null | grep -q '^projects'; then
    fail "project.openshift.io API group not found: the active context is not OpenShift"
    summary_and_exit
  fi

  # 1. Project
  if project_exists; then
    if [ "$(project_phase)" = "Terminating" ]; then
      fail "project ${PROJECT} is still being deleted; wait until 'oc get project ${PROJECT}' says NotFound, then run setup again"
      summary_and_exit
    fi
    if [ "$(project_label)" != "$LAB_LABEL_VALUE" ]; then
      die 2 "project ${PROJECT} exists but has no ${LAB_LABEL_KEY}=${LAB_LABEL_VALUE} label; it was not created by this script. Use another --project or delete it yourself"
    fi
    info "project ${PROJECT} already exists (label ${LAB_LABEL_KEY}=${LAB_LABEL_VALUE}); missing objects will be created"
  else
    if ! oc_cmd new-project "$PROJECT" --skip-config-write \
      --display-name="LAB-09-05 ${PROJECT}" \
      --description="M09 LAB-09-05 challenge cases (scripts/m09/pod-cases.sh)" >/dev/null; then
      fail "could not create project ${PROJECT} (see the oc error above)"
      summary_and_exit
    fi
    if ! oc_cmd label namespace "$PROJECT" "${LAB_LABEL_KEY}=${LAB_LABEL_VALUE}" --overwrite >/dev/null; then
      fail "project ${PROJECT} created but could not be labelled ${LAB_LABEL_KEY}=${LAB_LABEL_VALUE}; delete it with 'oc delete project ${PROJECT}' and run setup again"
      summary_and_exit
    fi
    pass "project ${PROJECT} created and labelled ${LAB_LABEL_KEY}=${LAB_LABEL_VALUE}"
  fi

  # 2. Rules (re-applied: setup restores them if they were changed)
  if ! rules_manifest | oc_cmd apply -n "$PROJECT" -f - >/dev/null; then
    fail "could not apply the project rules (see the oc error above)"
    summary_and_exit
  fi
  pass "project rules applied (LimitRange ${LIMITRANGE}, ResourceQuota ${QUOTA})"
  local extra
  extra="$(other_rules)"
  if [ -n "$extra" ]; then
    warn "other LimitRange/ResourceQuota objects exist in the project (project template?): ${extra}; the cases may behave differently"
  fi

  # 3. Project admin for the developer user (namespace-scoped RoleBinding)
  if ! rolebinding_manifest | oc_cmd apply -n "$PROJECT" -f - >/dev/null; then
    fail "could not create RoleBinding ${ROLEBINDING} (see the oc error above)"
    summary_and_exit
  fi
  pass "ClusterRole admin bound to user ${TARGET_USER} in ${PROJECT} only (RoleBinding ${ROLEBINDING})"
  if ! oc_cmd get user "$TARGET_USER" -o name >/dev/null 2>&1; then
    warn "user ${TARGET_USER} not found yet (normal before the first login); the RoleBinding applies once the user logs in"
  fi

  # 4. Nodes must not match case 3's nodeSelector
  local ssd
  ssd="$(oc_cmd get nodes -l disktype=ssd -o name 2>/dev/null || true)"
  if [ -n "$ssd" ]; then
    warn "some nodes carry the label disktype=ssd ($(printf '%s' "$ssd" | tr '\n' ' ')); case-3-api will not show its symptom"
  fi

  # 5. Cases 1, 3, 4 first
  local c created="" kept=""
  if deployment_exists case-2-report; then
    for c in $FIRST_CASES; do
      if ! deployment_exists "$c"; then
        warn "case-2-report already exists but ${c} does not: the case order cannot be guaranteed; run reset and setup for a fresh start"
        break
      fi
    done
  fi
  for c in $FIRST_CASES; do
    if deployment_exists "$c"; then
      kept="${kept}${c} "
    else
      if ! case_manifest "$c" | oc_cmd create -n "$PROJECT" -f - >/dev/null; then
        fail "could not create Deployment ${c} (see the oc error above)"
        summary_and_exit
      fi
      created="${created}${c} "
    fi
  done
  [ -z "$created" ] || pass "created: ${created}"
  [ -z "$kept" ] || info "already present, left unchanged: ${kept}(reset + setup for a fresh start)"

  # 6. Wait until each of them has a Pod (Pod admitted = counted in the quota)
  info "waiting up to ${TIMEOUT}s for a Pod of each: ${FIRST_CASES}"
  local start now missing
  start="$(date +%s)"
  while :; do
    missing=""
    for c in $FIRST_CASES; do
      if [ -z "$(pods_of "$c")" ]; then
        missing="${missing}${c} "
      fi
    done
    [ -n "$missing" ] || break
    now="$(date +%s)"
    if [ $((now - start)) -ge "$TIMEOUT" ]; then
      fail "no Pod after ${TIMEOUT}s for: ${missing}- case-2-report was NOT created (order matters). Check 'oc get events -n ${PROJECT}', then run setup again"
      summary_and_exit
    fi
    sleep "$POLL_INTERVAL"
  done
  pass "a Pod exists for each of: ${FIRST_CASES}"

  # 7. Case 2 last
  if deployment_exists case-2-report; then
    info "already present, left unchanged: case-2-report"
  else
    if ! case_manifest case-2-report | oc_cmd create -n "$PROJECT" -f - >/dev/null; then
      fail "could not create Deployment case-2-report (see the oc error above)"
      summary_and_exit
    fi
    pass "created: case-2-report"
  fi

  echo "== Setup done: project ${PROJECT} =="
  echo "Next: oc login -u ${TARGET_USER} <API server>; oc project ${PROJECT}"
  summary_and_exit
}

# ---------------------------------------------------------------------------
# check (read-only)
# ---------------------------------------------------------------------------
deployment_state() {
  # prints READY, NOT READY, NOT READY (replicas: 0) or MISSING
  local line spec total updated ready gen observed
  if ! line="$(oc_cmd get deployment "$1" -n "$PROJECT" \
      -o 'jsonpath={.spec.replicas}|{.status.replicas}|{.status.updatedReplicas}|{.status.readyReplicas}|{.metadata.generation}|{.status.observedGeneration}' \
      2>/dev/null)"; then
    echo "MISSING"
    return
  fi
  IFS='|' read -r spec total updated ready gen observed <<EOF
$line
EOF
  spec="${spec:-1}"; total="${total:-0}"; updated="${updated:-0}"; ready="${ready:-0}"
  gen="${gen:-0}"; observed="${observed:-0}"
  if [ "$spec" = "0" ]; then
    echo "NOT READY (replicas: 0)"
  elif [ "$observed" -ge "$gen" ] && [ "$ready" -ge "$spec" ] \
    && [ "$updated" -eq "$spec" ] && [ "$total" -eq "$spec" ]; then
    # Rollout finished: every Pod is from the current template and ready,
    # and no Pod from an older ReplicaSet is left.
    echo "READY"
  else
    echo "NOT READY"
  fi
}

do_check() {
  echo "== M09 LAB-09-05 check (read-only) =="
  require_login
  if is_cluster_admin; then
    warn "you are working with cluster-admin rights; do the diagnosis as the developer user (oc whoami)"
  fi

  if ! project_exists; then
    fail "project ${PROJECT} not found or not visible to ${USER_NAME} (run setup as kubeadmin, or pass --project / --user)"
    summary_and_exit
  fi

  local c state ready_count=0 present=0
  for c in $CASES; do
    state="$(deployment_state "$c")"
    printf '%-15s %s\n' "$c" "$state"
    case "$state" in
      READY)   ready_count=$((ready_count + 1)); present=$((present + 1)) ;;
      MISSING) ;;
      *)       present=$((present + 1)) ;;
    esac
  done

  rules_state
  local rules_ok=1 extra
  if [ "$LIMITS_STATE" != "$EXPECTED_LIMITS" ]; then
    rules_ok=0
  fi
  if [ "$QUOTA_STATE" != "$EXPECTED_QUOTA" ]; then
    rules_ok=0
  fi
  extra="$(other_rules)"
  if [ -n "$extra" ]; then
    rules_ok=0
  fi
  if [ "$rules_ok" -eq 1 ]; then
    printf '%-15s %s\n' "project rules" "UNCHANGED"
  else
    printf '%-15s %s\n' "project rules" "CHANGED"
  fi

  if [ "$present" -eq 4 ]; then
    pass "all four workloads present; ${ready_count}/4 READY"
  else
    fail "$((4 - present)) workload(s) MISSING; the challenge fixes the workloads, it does not delete them (reset + setup to start over)"
  fi
  if [ "$rules_ok" -eq 1 ]; then
    pass "project rules unchanged (LimitRange ${LIMITRANGE}, ResourceQuota ${QUOTA})"
  else
    fail "project rules CHANGED, missing or extended; the rules are not part of the fix (reset + setup to restore them)"
  fi
  if [ "$ready_count" -lt 4 ]; then
    info "every NOT READY workload needs either a fix or a written justification in your diagnosis table"
  fi

  if [ -f "$DIAGNOSIS_FILE" ]; then
    pass "diagnosis file found: ${DIAGNOSIS_FILE}"
    if grep -Eq 'sha256~[A-Za-z0-9_-]{20,}|kubeadmin-password|eyJhbGciOi' "$DIAGNOSIS_FILE"; then
      warn "${DIAGNOSIS_FILE} seems to contain a token or password reference; remove it"
    fi
  else
    warn "diagnosis file not found: ${DIAGNOSIS_FILE} (use --diagnosis FILE if it lives elsewhere)"
  fi
  summary_and_exit
}

# ---------------------------------------------------------------------------
# reset
# ---------------------------------------------------------------------------
LEFTOVER_TYPES="clusterrolebindings clusterroles securitycontextconstraints persistentvolumes priorityclasses mutatingwebhookconfigurations validatingwebhookconfigurations"

leftover_check() {
  # Cluster-scoped objects whose name contains m09-lab05. The script never
  # creates any; finding one means someone added it by hand.
  local t found total=0
  for t in $LEFTOVER_TYPES; do
    found="$(oc_cmd get "$t" -o name 2>/dev/null | grep 'm09-lab05' || true)"
    if [ -n "$found" ]; then
      printf '%s\n' "$found" | sed 's/^/  leftover: /'
      total=$((total + $(printf '%s\n' "$found" | grep -c .)))
    fi
  done
  if [ "$total" -eq 0 ]; then
    pass "no cluster-scoped object named *m09-lab05* (${LEFTOVER_TYPES// /, })"
  else
    fail "${total} cluster-scoped object(s) named *m09-lab05* found; review and delete them by hand"
  fi
}

do_reset() {
  local mode="dry run"
  [ "$DO_DELETE" -eq 0 ] || mode="delete"
  echo "== M09 LAB-09-05 reset (${mode}) =="
  require_login
  require_cluster_admin

  if ! project_exists; then
    info "project ${PROJECT} not found; nothing to delete"
    leftover_check
    summary_and_exit
  fi
  if [ "$(project_label)" != "$LAB_LABEL_VALUE" ]; then
    die 2 "project ${PROJECT} has no ${LAB_LABEL_KEY}=${LAB_LABEL_VALUE} label; it was not created by this script and is not deleted"
  fi
  if [ "$(project_phase)" = "Terminating" ]; then
    info "project ${PROJECT} is already being deleted"
  else
    info "would delete project ${PROJECT} and everything in it:"
    oc_cmd get deployments,pods,limitranges,resourcequotas,rolebindings -n "$PROJECT" -o name 2>/dev/null | sed 's/^/  /' || true
  fi

  if [ "$DO_DELETE" -eq 0 ]; then
    leftover_check
    echo "== Dry run: nothing was changed. Re-run with 'reset --yes' to delete project ${PROJECT}. =="
    summary_and_exit
  fi

  if [ "$(project_phase)" != "Terminating" ]; then
    if [ ! -t 0 ]; then
      die 2 "reset --yes needs an interactive terminal to confirm; nothing deleted"
    fi
    printf 'Type the project name (%s) to delete it: ' "$PROJECT"
    local answer=""
    read -r answer || answer=""
    if [ "$answer" != "$PROJECT" ]; then
      die 2 "not confirmed; nothing deleted"
    fi
    if ! oc_cmd delete project "$PROJECT" >/dev/null; then
      fail "could not delete project ${PROJECT} (see the oc error above)"
      summary_and_exit
    fi
    info "deletion of project ${PROJECT} requested"
  fi

  info "waiting up to ${TIMEOUT}s for project ${PROJECT} to disappear"
  local start now
  start="$(date +%s)"
  while oc_cmd get namespace "$PROJECT" -o name >/dev/null 2>&1; do
    now="$(date +%s)"
    if [ $((now - start)) -ge "$TIMEOUT" ]; then
      break
    fi
    sleep "$POLL_INTERVAL"
  done
  if oc_cmd get namespace "$PROJECT" -o name >/dev/null 2>&1; then
    warn "project ${PROJECT} is still $(project_phase || true) after ${TIMEOUT}s; deletion continues in the background (check 'oc get project ${PROJECT}' later)"
  else
    pass "project ${PROJECT} deleted"
  fi
  leftover_check
  summary_and_exit
}

case "$ACTION" in
  setup) do_setup ;;
  check) do_check ;;
  reset) do_reset ;;
esac
