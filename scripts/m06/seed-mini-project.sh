#!/usr/bin/env bash
#
# seed-mini-project.sh - seed or remove the M06 mini-project workloads.
#
# Purpose:
#   Prepares the active OpenShift project with three labeled workloads
#   (course-lab=m06-mini-project) so students can complete the M06 "Project
#   discovery report" mini-project (README section 13) using oc commands:
#     1. m06-web    - healthy external web Deployment (2 replicas, ubi10/httpd-24)
#                     + ClusterIP Service + edge TLS Route
#     2. m06-api    - healthy internal-only Deployment (1 replica, agnhost)
#                     + ClusterIP Service (no Route)
#     3. m06-broken - intentionally failing Deployment (1 replica, non-existent
#                     image tag -> ImagePullBackOff) for troubleshooting Q5
#
# Usage:
#   seed-mini-project.sh [options]           Read-only preview (default)
#   seed-mini-project.sh --apply [options]   Create/update the labeled workloads
#   seed-mini-project.sh --delete [options]  List and delete ONLY labeled workloads
#   seed-mini-project.sh --help              Show help and exit
#
# Safety:
#   - Refuses default and system projects (default, openshift, openshift-*, kube-*).
#   - Refuses cluster-admin logins (kubeadmin, kube:admin, system:admin) unless
#     --allow-cluster-admin is explicitly passed.
#   - --delete removes ONLY resources with label course-lab=m06-mini-project and
#     NEVER deletes the project/namespace itself.
#   - CPU/memory requests and limits fit comfortably within Developer Sandbox
#     LimitRange and ResourceQuota defaults.
#
# Requirements: oc. Works with bash 3.2 (macOS) and later.

set -euo pipefail

readonly LABEL_KEY="course-lab"
readonly LABEL_VAL="m06-mini-project"
readonly LABEL_SEL="${LABEL_KEY}=${LABEL_VAL}"

MODE="preview"
CONTEXT=""
ALLOW_ADMIN=0
ASSUME_YES=0
OC="${OC:-oc}"

usage() {
  cat <<'EOF'
seed-mini-project.sh - seed or clean up the M06 mini-project workloads

Usage:
  seed-mini-project.sh [options]                 Read-only preview (default).
  seed-mini-project.sh --apply [options]         Create/update the 3 workloads.
  seed-mini-project.sh --delete [options]        List and delete ONLY resources
                                                 labeled course-lab=m06-mini-project.
  seed-mini-project.sh -h | --help               Show this help and exit.

Options:
      --context CTX            kubeconfig context to use (default: current).
      --allow-cluster-admin    Allow running as kubeadmin/kube:admin/system:admin
                               (still refuses default/system projects).
  -y, --yes                    With --delete, skip the confirmation prompt.
  -h, --help                   Show this help and exit.

Environment:
  OC                           oc binary to use (default: oc).

Workloads created by --apply (all labeled course-lab=m06-mini-project):
  1. m06-web     Deployment (2 replicas, registry.access.redhat.com/ubi10/httpd-24:10.3)
                 + Service m06-web (ClusterIP :8080)
                 + Route m06-web (edge TLS, HTTP->HTTPS redirect)
  2. m06-api     Deployment (1 replica, registry.k8s.io/e2e-test-images/agnhost:2.68.0)
                 + Service m06-api (ClusterIP :8080, internal only - no Route)
  3. m06-broken  Deployment (1 replica, registry.access.redhat.com/ubi10/ubi-minimal:does-not-exist)
                 Intentionally fails with ImagePullBackOff for report question 5.

Safety:
  - Default mode is read-only: it never modifies cluster objects.
  - Refuses default, openshift, openshift-*, and kube-* projects.
  - Refuses cluster-admin logins unless --allow-cluster-admin is passed.
  - --delete NEVER deletes the project or namespace itself.

Exit codes:
  0  success
  1  runtime error, safety guard refusal, or cancelled deletion
  2  usage error
EOF
}

die_usage() {
  echo "error: $*" >&2
  echo "Run 'seed-mini-project.sh --help' for usage." >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)
      if [ "$MODE" = "delete" ]; then
        die_usage "--apply and --delete cannot be used together"
      fi
      MODE="apply"; shift ;;
    --delete)
      if [ "$MODE" = "apply" ]; then
        die_usage "--apply and --delete cannot be used together"
      fi
      MODE="delete"; shift ;;
    --context)
      [ $# -ge 2 ] || die_usage "--context needs a value"
      CONTEXT="$2"; shift 2 ;;
    --allow-cluster-admin)
      ALLOW_ADMIN=1; shift ;;
    -y|--yes)
      ASSUME_YES=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      die_usage "unknown option: $1" ;;
  esac
done

if [ "$ASSUME_YES" -eq 1 ] && [ "$MODE" != "delete" ]; then
  die_usage "--yes only applies with --delete"
fi

oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

render_manifests() {
  cat <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m06-web
  labels:
    app: m06-web
    course-lab: m06-mini-project
spec:
  replicas: 2
  selector:
    matchLabels:
      app: m06-web
  template:
    metadata:
      labels:
        app: m06-web
        course-lab: m06-mini-project
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: httpd
          image: registry.access.redhat.com/ubi10/httpd-24:10.3
          ports:
            - containerPort: 8080
              name: http
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            initialDelaySeconds: 5
            periodSeconds: 10
          resources:
            requests:
              cpu: 20m
              memory: 64Mi
            limits:
              cpu: 200m
              memory: 256Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop:
                - ALL
---
apiVersion: v1
kind: Service
metadata:
  name: m06-web
  labels:
    app: m06-web
    course-lab: m06-mini-project
spec:
  selector:
    app: m06-web
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m06-web
  labels:
    app: m06-web
    course-lab: m06-mini-project
spec:
  to:
    kind: Service
    name: m06-web
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m06-api
  labels:
    app: m06-api
    course-lab: m06-mini-project
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m06-api
  template:
    metadata:
      labels:
        app: m06-api
        course-lab: m06-mini-project
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: api
          image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
          args:
            - netexec
            - --http-port=8080
          ports:
            - containerPort: 8080
              name: http
          readinessProbe:
            httpGet:
              path: /hostname
              port: 8080
            initialDelaySeconds: 5
            periodSeconds: 10
          resources:
            requests:
              cpu: 20m
              memory: 64Mi
            limits:
              cpu: 200m
              memory: 256Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop:
                - ALL
---
apiVersion: v1
kind: Service
metadata:
  name: m06-api
  labels:
    app: m06-api
    course-lab: m06-mini-project
spec:
  selector:
    app: m06-api
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m06-broken
  labels:
    app: m06-broken
    course-lab: m06-mini-project
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m06-broken
  template:
    metadata:
      labels:
        app: m06-broken
        course-lab: m06-mini-project
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: broken
          image: registry.access.redhat.com/ubi10/ubi-minimal:does-not-exist
          command:
            - /bin/sh
            - -c
            - sleep 3600
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 100m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop:
                - ALL
YAML
}

# 1. Check oc binary
if ! command -v "$OC" >/dev/null 2>&1; then
  echo "ERROR: '${OC}' not found on PATH. Install oc or run 'eval \$(crc oc-env)'." >&2
  exit 1
fi

# 2. Check login and context
if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  echo "ERROR: not logged in to an OpenShift cluster (run 'oc login' first)." >&2
  exit 1
fi

SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"
PROJECT="$(oc_cmd project -q 2>/dev/null || true)"

if [ -z "$PROJECT" ]; then
  echo "ERROR: no active project. Select or create a project first ('oc project <name>' or 'oc new-project <name>')." >&2
  exit 1
fi

# 3. Refuse default and system namespaces
case "$PROJECT" in
  default|openshift|openshift-*|kube-*)
    echo "ERROR: refusing to operate in system/default project '${PROJECT}'." >&2
    echo "Switch to your lab project first (e.g. 'oc project <your-project>')." >&2
    exit 1 ;;
esac

# 4. Warn and refuse cluster-admin logins unless explicitly overridden
case "$USER_NAME" in
  kube:admin|kubeadmin|system:admin)
    if [ "$ALLOW_ADMIN" -ne 1 ]; then
      echo "ERROR: refusing to run as cluster-admin user '${USER_NAME}'." >&2
      echo "Switch to a normal user (e.g. 'oc config use-context crc-developer') or pass --allow-cluster-admin." >&2
      exit 1
    else
      echo "WARN: running as cluster-admin user '${USER_NAME}' (--allow-cluster-admin set)." >&2
    fi ;;
esac

# 5. Verify target is OpenShift (route.openshift.io exists)
ROUTE_TYPES="$(oc_cmd api-resources --api-group=route.openshift.io -o name 2>/dev/null || true)"
if ! printf '%s\n' "$ROUTE_TYPES" | grep -q '^routes'; then
  echo "ERROR: route.openshift.io API group not found on '${SERVER:-unknown}'." >&2
  echo "The active context does not look like an OpenShift cluster." >&2
  exit 1
fi

echo "== M06 mini-project seed =="
echo "Server:  ${SERVER:-unknown}"
echo "User:    ${USER_NAME}"
echo "Project: ${PROJECT}"
echo "Label:   ${LABEL_SEL}"
echo ""

case "$MODE" in
  preview)
    echo "Mode: PREVIEW (read-only; no cluster objects will be created or modified)"
    echo ""
    echo "Running with --apply would create/update these resources in project '${PROJECT}':"
    echo "  - Deployment/m06-web    (2 replicas, registry.access.redhat.com/ubi10/httpd-24:10.3, req 20m/64Mi, lim 200m/256Mi)"
    echo "  - Service/m06-web       (ClusterIP, port 8080 -> 8080)"
    echo "  - Route/m06-web         (edge TLS with HTTP->HTTPS redirect)"
    echo "  - Deployment/m06-api    (1 replica, registry.k8s.io/e2e-test-images/agnhost:2.68.0, req 20m/64Mi, lim 200m/256Mi)"
    echo "  - Service/m06-api       (ClusterIP, port 8080 -> 8080; internal only, no Route)"
    echo "  - Deployment/m06-broken (1 replica, registry.access.redhat.com/ubi10/ubi-minimal:does-not-exist, req 10m/32Mi, lim 100m/128Mi)"
    echo ""
    echo "Total requests: 70m CPU, 224Mi memory | Total limits: 700m CPU, 896Mi memory"
    echo "To apply:  bash scripts/m06/seed-mini-project.sh --apply"
    echo "To clean:  bash scripts/m06/seed-mini-project.sh --delete"
    ;;

  apply)
    echo "Mode: APPLY"
    render_manifests | oc_cmd apply -n "$PROJECT" -f -
    echo ""
    echo "Seeded M06 mini-project workloads in project '${PROJECT}'."
    echo "Inspect with: oc get all -l ${LABEL_SEL} -n ${PROJECT}"
    echo "Note: m06-broken is expected to fail with ImagePullBackOff (report question 5)."
    ;;

  delete)
    echo "Mode: DELETE (only resources matching '${LABEL_SEL}'; project '${PROJECT}' will NOT be deleted)"
    echo ""
    MATCHING="$(oc_cmd get all,configmap,secret -n "$PROJECT" -l "$LABEL_SEL" --ignore-not-found 2>/dev/null || true)"
    if [ -z "$MATCHING" ]; then
      echo "No resources matching '${LABEL_SEL}' found in project '${PROJECT}'. Nothing to delete."
      exit 0
    fi
    echo "Resources that will be deleted in project '${PROJECT}':"
    printf '%s\n' "$MATCHING"
    echo ""
    if [ "$ASSUME_YES" -ne 1 ]; then
      if [ ! -t 0 ]; then
        echo "ERROR: non-interactive stdin; re-run with --delete --yes to confirm deletion." >&2
        exit 1
      fi
      printf "Delete ONLY these '%s' resources in project '%s'? [y/N] " "$LABEL_SEL" "$PROJECT"
      read -r REPLY
      case "$REPLY" in
        y|Y|yes|YES) ;;
        *)
          echo "Cancelled. No resources were deleted."
          exit 1 ;;
      esac
    fi
    oc_cmd delete deployment,service,route,configmap,secret -n "$PROJECT" -l "$LABEL_SEL" --ignore-not-found
    echo ""
    echo "Deleted '${LABEL_SEL}' resources in project '${PROJECT}'. Project '${PROJECT}' was preserved."
    ;;
esac
