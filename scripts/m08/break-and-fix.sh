#!/usr/bin/env bash
#
# break-and-fix.sh - set up, check and remove the LAB-08-07 break-and-fix
# challenge workloads.
#
# STUDENTS: do not read this file before you finish LAB-08-07 (lab rule 6).
# The faults are written below in plain text.
#
# Purpose:
#   Installs five intentionally broken workloads into the ACTIVE project.
#   Every object carries the labels course-lab=lab-08-07 and app=<name>.
#   Each scenario has a Deployment (1 replica), a Service (port 8080) and an
#   edge TLS Route (insecureEdgeTerminationPolicy: Redirect); some also have
#   ConfigMaps. The specification and answer key are in
#   modules/M08-app-config-storage-troubleshooting/instructor/challenge-solutions.md
#   ("LAB-08-07"); keep both in sync.
#
#   Ticket  App          Fault (as installed)
#   T1      m08-catalog  image tag registry.access.redhat.com/ubi10/httpd-24:10.3.1
#                        does not exist (10.3 does) -> ErrImagePull/ImagePullBackOff
#   T2      m08-billing  image from a non-existent quay.io repository, pinned by a
#                        fixed random digest -> ImagePullBackOff ("unauthorized")
#   T3      m08-orders   ConfigMap key ORDER_API_URL, app expects ORDERS_API_URL
#                        -> CrashLoopBackOff, exit code 1
#   T4      m08-legacy   image expects root and port 80 (mirror.gcr.io/library/httpd:2.4)
#                        -> CrashLoopBackOff; after the image fix the Service
#                        targetPort 80 still breaks the Route (layered fault)
#   T5      m08-reports  liveness probe on /healthz, health page is /health
#                        -> restarts after ~1 min, later CrashLoopBackOff
#
# Usage:
#   break-and-fix.sh [options]             Read-only preview (default)
#   break-and-fix.sh --apply [options]     Create/update the five workloads
#   break-and-fix.sh --status [options]    Table: APP, READY, RESTARTS, HTTP
#   break-and-fix.sh --delete [options]    List and delete ONLY labeled objects
#   break-and-fix.sh --help                Show help and exit
#
# Safety:
#   - Works only in the active project. Refuses default and system projects
#     (default, openshift, openshift-*, kube-*).
#   - Refuses cluster-admin logins (kubeadmin, kube:admin, system:admin, or any
#     user allowed to do everything in all namespaces) unless
#     --allow-cluster-admin is passed (same guard as scripts/m06/seed-mini-project.sh).
#   - Public images only; creates no Secret and uses no credentials.
#   - --apply and --status never print the cause of a fault.
#   - --delete removes ONLY objects labeled course-lab=lab-08-07 and never the
#     project itself. It asks for confirmation unless --yes is given.
#   - Small requests/limits (10m/32Mi, 200m/128Mi per Pod) so all five fit the
#     Developer Sandbox compute quota.
#
# Requirements: oc; curl for the HTTP column of --status.
# Works with bash 3.2 (macOS) and later.

set -euo pipefail

readonly LABEL_KEY="course-lab"
readonly LABEL_VAL="lab-08-07"
readonly LABEL_SEL="${LABEL_KEY}=${LABEL_VAL}"
readonly APPS="m08-catalog m08-billing m08-orders m08-legacy m08-reports"
readonly APP_COUNT=5
readonly DELETE_TYPES="deployment,service,route,configmap"

# T4 image. mirror.gcr.io is Google's mirror of Docker Hub official images and
# avoids the Docker Hub anonymous pull rate limit. Verified anonymously
# pullable on 2026-12-08 (manifest index, linux/amd64 manifest, config and a
# layer blob: HTTP 200; config has no User and exposes 80/tcp).
# Alternative if a network blocks it: --legacy-image docker.io/library/httpd:2.4
readonly DEFAULT_LEGACY_IMAGE="mirror.gcr.io/library/httpd:2.4"

# T2 image. The quay.io namespace m08-course-example does not exist
# (2026-12-08: organization and user API 404, anonymous manifest request 401
# UNAUTHORIZED "access to the requested resource is not authorized").
# The image is pinned by a digest, not a tag: the digest was generated once
# with "openssl rand -hex 32" and is hardcoded here. If someone creates this
# repository later, they still cannot push an image with this exact digest
# (that would need a SHA-256 preimage), so student clusters can never pull an
# unexpected image from it. Do not replace it with a tag.
readonly T2_IMAGE="quay.io/m08-course-example/billing@sha256:cd18816378bdda9739774ef7523653b61c48bc23f900d384676c0f474bfd1dc9"

MODE="preview"
CONTEXT=""
ALLOW_ADMIN=0
ASSUME_YES=0
LEGACY_IMAGE="$DEFAULT_LEGACY_IMAGE"
LEGACY_SET=0
RESOLVE_IP="127.0.0.1"
OC="${OC:-oc}"
CURL="${CURL:-curl}"
CURL_TIMEOUT="${CURL_TIMEOUT:-10}"

PASSES=0
WARNS=0
FAILS=0

usage() {
  cat <<'EOF'
break-and-fix.sh - LAB-08-07 break-and-fix challenge workloads

Usage:
  break-and-fix.sh [options]              Read-only preview (default): shows the
                                          project, object names and counts.
  break-and-fix.sh --apply [options]      Create/update the five workloads in the
                                          active project.
  break-and-fix.sh --status [options]     Print APP, READY, RESTARTS, HTTP for the
                                          five workloads (read-only).
  break-and-fix.sh --delete [options]     List, confirm and delete ONLY objects
                                          labeled course-lab=lab-08-07.
  break-and-fix.sh -h | --help            Show this help and exit.

Options:
      --context CTX            kubeconfig context to use (default: current).
      --allow-cluster-admin    Allow running as a cluster-admin user (still
                               refuses default/system projects).
      --legacy-image IMAGE     Image for the m08-legacy workload (preview and
                               --apply). Default: mirror.gcr.io/library/httpd:2.4
                               (Docker Hub official image mirror). Use
                               docker.io/library/httpd:2.4 if your network
                               blocks mirror.gcr.io.
      --resolve-ip IP          With --status on OpenShift Local: IP that
                               *.apps-crc.testing Route hosts resolve to for
                               curl (default: 127.0.0.1).
  -y, --yes                    With --delete, skip the confirmation prompt.
  -h, --help                   Show this help and exit.

Environment:
  OC                           oc binary to use (default: oc).
  CURL                         curl binary to use (default: curl).
  CURL_TIMEOUT                 Seconds per HTTP check in --status (default: 10).

--status columns:
  APP        workload name
  READY      ready/desired replicas of the Deployment
  RESTARTS   sum of container restarts of the workload's Pods
  HTTP       status code of GET https://<route host>/ with curl -k
             (000 = no connection; n/a = curl missing; - = no Route)

Safety:
  - Default mode is read-only: it never modifies cluster objects.
  - Works only in the active project; refuses default, openshift,
    openshift-* and kube-* projects.
  - Refuses cluster-admin logins unless --allow-cluster-admin is passed.
  - Public images only; no Secret is created, no credentials are used.
  - --delete NEVER deletes the project or namespace itself.

Exit codes:
  0  success (--status: all five workloads READY 1/1 and HTTP 200)
  1  runtime error, safety guard refusal, cancelled deletion, objects left
     after deletion, or (--status) not every workload is READY 1/1 with HTTP 200
  2  usage error
EOF
}

die_usage() {
  echo "error: $*" >&2
  echo "Run 'break-and-fix.sh --help' for usage." >&2
  exit 2
}

set_mode() {
  if [ "$MODE" != "preview" ] && [ "$MODE" != "$1" ]; then
    die_usage "--${MODE} and --$1 cannot be used together"
  fi
  MODE="$1"
}

need_value() {
  [ $# -ge 2 ] && [ -n "$2" ] || die_usage "$1 needs a value"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)  set_mode apply; shift ;;
    --status) set_mode status; shift ;;
    --delete) set_mode delete; shift ;;
    --context)
      need_value "$@"; CONTEXT="$2"; shift 2 ;;
    --allow-cluster-admin)
      ALLOW_ADMIN=1; shift ;;
    --legacy-image)
      need_value "$@"; LEGACY_IMAGE="$2"; LEGACY_SET=1; shift 2 ;;
    --resolve-ip)
      need_value "$@"; RESOLVE_IP="$2"; shift 2 ;;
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
if [ "$LEGACY_SET" -eq 1 ] && [ "$MODE" != "apply" ] && [ "$MODE" != "preview" ]; then
  die_usage "--legacy-image only applies to the preview and --apply"
fi

# Image reference: registry host[:port]/path then :tag or @sha256:digest.
# The character set also keeps the value safe for the sed substitution below.
if ! printf '%s\n' "$LEGACY_IMAGE" \
  | grep -Eq '^[a-z0-9]([a-z0-9.-]*[a-z0-9])?(:[0-9]+)?/[a-z0-9._/-]+(:[A-Za-z0-9_][A-Za-z0-9._-]{0,127}|@sha256:[a-f0-9]{64})$'; then
  die_usage "--legacy-image must look like registry/repository:tag or registry/repository@sha256:<64 hex> (got '${LEGACY_IMAGE}')"
fi
if ! printf '%s\n' "$RESOLVE_IP" | grep -Eq '^[0-9]{1,3}(\.[0-9]{1,3}){3}$'; then
  die_usage "--resolve-ip must be an IPv4 address (got '${RESOLVE_IP}')"
fi

oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

pass() { PASSES=$((PASSES + 1)); printf 'PASS  %s\n' "$1"; }
warn() { WARNS=$((WARNS + 1)); printf 'WARN  %s\n' "$1"; }
fail() { FAILS=$((FAILS + 1)); printf 'FAIL  %s\n' "$1"; }

# ---------------------------------------------------------------------------
# Manifests. Quoted heredoc: nothing is expanded except the explicit
# __LEGACY_IMAGE__ placeholder replaced with sed in render_manifests.
# ---------------------------------------------------------------------------
manifest_template() {
  cat <<'YAML'
# T1 m08-catalog: tag 10.3.1 does not exist in ubi10/httpd-24 (10.3 does).
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-catalog-site
  labels:
    app: m08-catalog
    course-lab: lab-08-07
data:
  index.html: |
    <!doctype html>
    <html><head><meta charset="utf-8"><title>Catalog</title></head>
    <body><h1>Catalog</h1><p>m08-catalog is running.</p></body></html>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m08-catalog
  labels:
    app: m08-catalog
    course-lab: lab-08-07
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m08-catalog
  template:
    metadata:
      labels:
        app: m08-catalog
        course-lab: lab-08-07
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      volumes:
        - name: site
          configMap:
            name: m08-catalog-site
      containers:
        - name: httpd
          image: registry.access.redhat.com/ubi10/httpd-24:10.3.1
          ports:
            - name: http
              containerPort: 8080
              protocol: TCP
          volumeMounts:
            - name: site
              mountPath: /var/www/html
              readOnly: true
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 10
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: m08-catalog
  labels:
    app: m08-catalog
    course-lab: lab-08-07
spec:
  selector:
    app: m08-catalog
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m08-catalog
  labels:
    app: m08-catalog
    course-lab: lab-08-07
spec:
  to:
    kind: Service
    name: m08-catalog
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
# T2 m08-billing: non-existent quay.io repository, pinned by a fixed random
# digest (see T2_IMAGE in the script header).
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-billing-site
  labels:
    app: m08-billing
    course-lab: lab-08-07
data:
  index.html: |
    <!doctype html>
    <html><head><meta charset="utf-8"><title>Billing</title></head>
    <body><h1>Billing</h1><p>m08-billing is running.</p></body></html>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m08-billing
  labels:
    app: m08-billing
    course-lab: lab-08-07
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m08-billing
  template:
    metadata:
      labels:
        app: m08-billing
        course-lab: lab-08-07
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      volumes:
        - name: site
          configMap:
            name: m08-billing-site
      containers:
        - name: httpd
          image: quay.io/m08-course-example/billing@sha256:cd18816378bdda9739774ef7523653b61c48bc23f900d384676c0f474bfd1dc9
          ports:
            - name: http
              containerPort: 8080
              protocol: TCP
          volumeMounts:
            - name: site
              mountPath: /var/www/html
              readOnly: true
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 10
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: m08-billing
  labels:
    app: m08-billing
    course-lab: lab-08-07
spec:
  selector:
    app: m08-billing
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m08-billing
  labels:
    app: m08-billing
    course-lab: lab-08-07
spec:
  to:
    kind: Service
    name: m08-billing
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
# T3 m08-orders: the app needs ORDERS_API_URL; the ConfigMap key is
# ORDER_API_URL (missing "S"). The .invalid upstream is never contacted.
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-orders-app
  labels:
    app: m08-orders
    course-lab: lab-08-07
data:
  app.py: |
    """m08-orders: tiny orders service for LAB-08-07 (standard library only)."""
    import json
    import os
    import sys
    from http.server import BaseHTTPRequestHandler, HTTPServer

    PORT = 8080


    class Handler(BaseHTTPRequestHandler):
        upstream = ""

        def do_GET(self):
            if self.path.split("?", 1)[0] != "/":
                self.send_error(404)
                return
            body = json.dumps({"service": "orders", "upstream": self.upstream}).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, fmt, *args):
            # No access log: probes would flood it.
            pass


    def main():
        upstream = os.environ.get("ORDERS_API_URL", "").strip()
        if not upstream:
            print("ERROR: ORDERS_API_URL is not set; refusing to start", file=sys.stderr, flush=True)
            sys.exit(1)
        Handler.upstream = upstream
        server = HTTPServer(("0.0.0.0", PORT), Handler)
        print("m08-orders started; upstream=%s" % upstream, flush=True)
        server.serve_forever()


    if __name__ == "__main__":
        main()
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-orders-config
  labels:
    app: m08-orders
    course-lab: lab-08-07
data:
  ORDER_API_URL: http://inventory.example.invalid/api
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m08-orders
  labels:
    app: m08-orders
    course-lab: lab-08-07
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m08-orders
  template:
    metadata:
      labels:
        app: m08-orders
        course-lab: lab-08-07
    spec:
      enableServiceLinks: false
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      volumes:
        - name: app
          configMap:
            name: m08-orders-app
      containers:
        - name: orders
          image: registry.access.redhat.com/ubi9/python-312:9.9
          command: ["python3", "/opt/orders/app.py"]
          envFrom:
            - configMapRef:
                name: m08-orders-config
          ports:
            - name: http
              containerPort: 8080
              protocol: TCP
          volumeMounts:
            - name: app
              mountPath: /opt/orders
              readOnly: true
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 10
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: m08-orders
  labels:
    app: m08-orders
    course-lab: lab-08-07
spec:
  selector:
    app: m08-orders
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m08-orders
  labels:
    app: m08-orders
    course-lab: lab-08-07
spec:
  to:
    kind: Service
    name: m08-orders
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
# T4 m08-legacy: the image runs as root on port 80; OpenShift runs it with a
# random non-root UID, so binding port 80 fails. The Service targets port 80
# and the readiness probe checks 8080 (the port of the fixed image), so after
# the image fix the Service targetPort is the second, layered fault.
# The ConfigMap is mounted where the fixed (ubi10/httpd-24) image serves from;
# the official image ignores it.
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-legacy-site
  labels:
    app: m08-legacy
    course-lab: lab-08-07
data:
  index.html: |
    <!doctype html>
    <html><head><meta charset="utf-8"><title>Campaign</title></head>
    <body><h1>Campaign</h1><p>m08-legacy is running.</p></body></html>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m08-legacy
  labels:
    app: m08-legacy
    course-lab: lab-08-07
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m08-legacy
  template:
    metadata:
      labels:
        app: m08-legacy
        course-lab: lab-08-07
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      volumes:
        - name: site
          configMap:
            name: m08-legacy-site
      containers:
        - name: httpd
          image: __LEGACY_IMAGE__
          ports:
            - name: http
              containerPort: 80
              protocol: TCP
          volumeMounts:
            - name: site
              mountPath: /var/www/html
              readOnly: true
          readinessProbe:
            tcpSocket:
              port: 8080
            periodSeconds: 10
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: m08-legacy
  labels:
    app: m08-legacy
    course-lab: lab-08-07
spec:
  selector:
    app: m08-legacy
  ports:
    - name: http
      port: 8080
      targetPort: 80
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m08-legacy
  labels:
    app: m08-legacy
    course-lab: lab-08-07
spec:
  to:
    kind: Service
    name: m08-legacy
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
# T5 m08-reports: liveness checks /healthz, the health page is /health.
# Readiness on / passes, so the Pod is 1/1 until liveness fails 3 x 20 s.
apiVersion: v1
kind: ConfigMap
metadata:
  name: m08-reports-site
  labels:
    app: m08-reports
    course-lab: lab-08-07
data:
  index.html: |
    <!doctype html>
    <html><head><meta charset="utf-8"><title>Reports</title></head>
    <body><h1>Reports</h1><p>m08-reports is running.</p></body></html>
  health: |
    ok
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: m08-reports
  labels:
    app: m08-reports
    course-lab: lab-08-07
spec:
  replicas: 1
  selector:
    matchLabels:
      app: m08-reports
  template:
    metadata:
      labels:
        app: m08-reports
        course-lab: lab-08-07
    spec:
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      volumes:
        - name: site
          configMap:
            name: m08-reports-site
      containers:
        - name: httpd
          image: registry.access.redhat.com/ubi10/httpd-24:10.3
          ports:
            - name: http
              containerPort: 8080
              protocol: TCP
          volumeMounts:
            - name: site
              mountPath: /var/www/html
              readOnly: true
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 10
          livenessProbe:
            httpGet:
              path: /healthz
              port: 8080
            periodSeconds: 20
            failureThreshold: 3
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: m08-reports
  labels:
    app: m08-reports
    course-lab: lab-08-07
spec:
  selector:
    app: m08-reports
  ports:
    - name: http
      port: 8080
      targetPort: 8080
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: m08-reports
  labels:
    app: m08-reports
    course-lab: lab-08-07
spec:
  to:
    kind: Service
    name: m08-reports
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
YAML
}

render_manifests() {
  # LEGACY_IMAGE is validated above: no '|', '&' or '\' can reach sed.
  manifest_template | sed "s|__LEGACY_IMAGE__|${LEGACY_IMAGE}|"
}

# Keep the hardcoded T2 digest in the manifest and T2_IMAGE identical.
if ! manifest_template | grep -qF "image: ${T2_IMAGE}"; then
  echo "error: internal inconsistency: T2 image in the manifest differs from T2_IMAGE" >&2
  exit 1
fi

list_lab_objects() {
  oc_cmd get "$DELETE_TYPES" -n "$PROJECT" -l "$LABEL_SEL" -o name 2>/dev/null || true
}

count_lines() {
  if [ -z "$1" ]; then
    echo 0
  else
    printf '%s\n' "$1" | grep -c .
  fi
}

# ---------------------------------------------------------------------------
# Guards (all modes).
# ---------------------------------------------------------------------------
if ! command -v "$OC" >/dev/null 2>&1; then
  fail "'${OC}' not found on PATH. Install oc or run 'eval \$(crc oc-env)'."
  exit 1
fi

if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  fail "not logged in to an OpenShift cluster (run 'oc login' first)."
  exit 1
fi

SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"
PROJECT="$(oc_cmd project -q 2>/dev/null || true)"

if [ -z "$PROJECT" ]; then
  fail "no active project. Select or create one first ('oc project <name>' or 'oc new-project <name>')."
  exit 1
fi

echo "== LAB-08-07 break-and-fix (${MODE}) =="
echo "Server:  ${SERVER:-unknown}"
echo "User:    ${USER_NAME}"
echo "Project: ${PROJECT}"
echo "Label:   ${LABEL_SEL}"
echo ""

case "$PROJECT" in
  default|openshift|openshift-*|kube-*)
    fail "refusing to operate in system/default project '${PROJECT}'. Switch to your lab project first ('oc project <your-project>')."
    exit 1 ;;
esac
pass "project '${PROJECT}' is not a default/system project"

IS_ADMIN=0
case "$USER_NAME" in
  kube:admin|kubeadmin|system:admin) IS_ADMIN=1 ;;
esac
if [ "$IS_ADMIN" -eq 0 ]; then
  CAN_ALL="$(oc_cmd auth can-i '*' '*' --all-namespaces 2>/dev/null || true)"
  if [ "$CAN_ALL" = "yes" ]; then
    IS_ADMIN=1
  fi
fi
if [ "$IS_ADMIN" -eq 1 ]; then
  if [ "$ALLOW_ADMIN" -ne 1 ]; then
    fail "refusing to run as cluster-admin user '${USER_NAME}'. Log in as a normal user and select the lab project (e.g. 'oc login -u developer ...' then 'oc project lab08-notes') or pass --allow-cluster-admin."
    exit 1
  fi
  warn "running as cluster-admin user '${USER_NAME}' (--allow-cluster-admin set)"
else
  pass "user '${USER_NAME}' is not a cluster-admin"
fi

ROUTE_TYPES="$(oc_cmd api-resources --api-group=route.openshift.io -o name 2>/dev/null || true)"
if ! printf '%s\n' "$ROUTE_TYPES" | grep -q '^routes'; then
  fail "route.openshift.io API group not found on '${SERVER:-unknown}'; the active context does not look like an OpenShift cluster."
  exit 1
fi
pass "cluster is OpenShift (route.openshift.io available)"

# ---------------------------------------------------------------------------
# Modes.
# ---------------------------------------------------------------------------
check_create_permissions() {
  local res answer
  for res in deployments.apps services configmaps routes.route.openshift.io; do
    answer="$(oc_cmd auth can-i create "$res" -n "$PROJECT" 2>/dev/null || true)"
    if [ "$answer" = "yes" ]; then
      pass "can create ${res} in '${PROJECT}'"
    else
      fail "cannot create ${res} in '${PROJECT}' (oc auth can-i create ${res})"
    fi
  done
}

do_preview() {
  local existing n
  check_create_permissions
  existing="$(list_lab_objects)"
  n="$(count_lines "$existing")"
  if [ "$n" -gt 0 ]; then
    warn "${n} object(s) labeled ${LABEL_SEL} already exist; --apply resets them to the starting state (for a clean start run --delete first)"
  else
    pass "no ${LABEL_SEL} objects in '${PROJECT}' yet"
  fi
  echo ""
  echo "Mode: PREVIEW (read-only; no cluster objects will be created or modified)"
  echo ""
  echo "Running with --apply would create/update in project '${PROJECT}' (all labeled ${LABEL_SEL}):"
  local app
  for app in $APPS; do
    echo "  - ${app}: Deployment/${app} (1 replica), Service/${app} (port 8080), Route/${app} (edge TLS, HTTP->HTTPS redirect)"
  done
  echo "  - ConfigMaps: m08-catalog-site, m08-billing-site, m08-orders-app, m08-orders-config, m08-legacy-site, m08-reports-site"
  echo ""
  echo "Objects: 5 Deployments, 5 Services, 5 Routes, 6 ConfigMaps (21 total); no Secrets."
  echo "Per Pod: requests 10m CPU / 32Mi, limits 200m CPU / 128Mi."
  echo "Total (5 Pods): requests 50m CPU / 160Mi, limits 1000m CPU / 640Mi."
  echo ""
  echo "To apply:  bash scripts/m08/break-and-fix.sh --apply"
  echo "Status:    bash scripts/m08/break-and-fix.sh --status"
  echo "To clean:  bash scripts/m08/break-and-fix.sh --delete"
}

do_apply() {
  local existing n
  check_create_permissions
  if [ "$FAILS" -gt 0 ]; then
    echo "== Not applied: missing permissions (${FAILS} fail) =="
    exit 1
  fi
  existing="$(list_lab_objects)"
  n="$(count_lines "$existing")"
  if [ "$n" -gt 0 ]; then
    warn "${n} object(s) labeled ${LABEL_SEL} already exist; re-applying resets fields set by this script. For a clean start run --delete first."
  fi
  echo ""
  render_manifests | oc_cmd apply -n "$PROJECT" -f -
  echo ""
  echo "Installed the five LAB-08-07 workloads in project '${PROJECT}'."
  echo "Wait about two minutes, then run: bash scripts/m08/break-and-fix.sh --status"
}

http_code_for() {
  # http_code_for HOST -> prints the HTTP status code (000 on no connection)
  local host="$1" code
  local -a opts
  opts=(-k -s -o /dev/null -w '%{http_code}' --connect-timeout 5 --max-time "$CURL_TIMEOUT")
  case "$host" in
    *.apps-crc.testing)
      opts+=(--resolve "${host}:443:${RESOLVE_IP}") ;;
  esac
  code="$("$CURL" "${opts[@]}" "https://${host}/" 2>/dev/null || true)"
  case "$code" in
    [0-9][0-9][0-9]) printf '%s' "$code" ;;
    *) printf '000' ;;
  esac
}

do_status() {
  local app desired ready restarts_raw restarts host http healthy=0 found=0 have_curl=1
  if ! command -v "$CURL" >/dev/null 2>&1; then
    have_curl=0
    warn "'${CURL}' not found; the HTTP column shows n/a"
  fi
  echo ""
  printf '%-13s %-7s %-10s %s\n' "APP" "READY" "RESTARTS" "HTTP"
  for app in $APPS; do
    desired="$(oc_cmd get deployment "$app" -n "$PROJECT" \
      -o jsonpath='{.spec.replicas}' 2>/dev/null || true)"
    if [ -z "$desired" ]; then
      printf '%-13s %-7s %-10s %s\n' "$app" "-" "-" "-"
      continue
    fi
    found=$((found + 1))
    ready="$(oc_cmd get deployment "$app" -n "$PROJECT" \
      -o jsonpath='{.status.readyReplicas}' 2>/dev/null || true)"
    [ -n "$ready" ] || ready=0
    restarts_raw="$(oc_cmd get pods -n "$PROJECT" -l "app=${app},${LABEL_SEL}" \
      -o jsonpath='{range .items[*]}{range .status.containerStatuses[*]}{.restartCount}{"\n"}{end}{end}' 2>/dev/null || true)"
    restarts="$(printf '%s\n' "$restarts_raw" | awk '/^[0-9]+$/ { s += $1 } END { print s + 0 }')"
    host="$(oc_cmd get route "$app" -n "$PROJECT" -o jsonpath='{.spec.host}' 2>/dev/null || true)"
    if [ -z "$host" ]; then
      http="-"
    elif [ "$have_curl" -eq 0 ]; then
      http="n/a"
    else
      http="$(http_code_for "$host")"
    fi
    printf '%-13s %-7s %-10s %s\n' "$app" "${ready}/${desired}" "$restarts" "$http"
    if [ "$desired" -ge 1 ] && [ "$ready" -eq "$desired" ]; then
      if [ "$http" = "200" ] || [ "$http" = "n/a" ]; then
        healthy=$((healthy + 1))
      fi
    fi
  done
  echo ""
  if [ "$found" -eq 0 ]; then
    echo "No ${LABEL_SEL} workloads found in '${PROJECT}'. Run --apply first."
    exit 1
  fi
  if [ "$have_curl" -eq 0 ]; then
    echo "== Summary: ${healthy} of ${APP_COUNT} workloads READY (HTTP not checked) =="
  else
    echo "== Summary: ${healthy} of ${APP_COUNT} workloads READY with HTTP 200 =="
  fi
  if [ "$healthy" -eq "$APP_COUNT" ] && [ "$have_curl" -eq 1 ]; then
    exit 0
  fi
  exit 1
}

do_delete() {
  local matching n left
  echo ""
  echo "Mode: DELETE (only objects matching '${LABEL_SEL}'; project '${PROJECT}' will NOT be deleted)"
  matching="$(list_lab_objects)"
  n="$(count_lines "$matching")"
  if [ "$n" -eq 0 ]; then
    echo "No objects matching '${LABEL_SEL}' found in project '${PROJECT}'. Nothing to delete."
    exit 0
  fi
  echo "Objects that will be deleted in project '${PROJECT}' (${n}; their ReplicaSets and Pods follow):"
  printf '%s\n' "$matching" | sed 's/^/  /'
  echo ""
  if [ "$ASSUME_YES" -ne 1 ]; then
    if [ ! -t 0 ]; then
      fail "non-interactive stdin; re-run with --delete --yes to confirm deletion."
      exit 1
    fi
    printf "Delete ONLY these '%s' objects in project '%s'? [y/N] " "$LABEL_SEL" "$PROJECT"
    REPLY=""
    read -r REPLY || REPLY=""
    case "$REPLY" in
      y|Y|yes|YES) ;;
      *)
        echo "Cancelled. Nothing was deleted."
        exit 1 ;;
    esac
  fi
  oc_cmd delete "$DELETE_TYPES" -n "$PROJECT" -l "$LABEL_SEL" --ignore-not-found
  echo ""
  left="$(list_lab_objects)"
  n="$(count_lines "$left")"
  if [ "$n" -gt 0 ]; then
    fail "${n} object(s) still present:"
    printf '%s\n' "$left" | sed 's/^/  left: /'
    exit 1
  fi
  pass "no ${LABEL_SEL} Deployments, Services, Routes or ConfigMaps left; project '${PROJECT}' was preserved"
  echo "Pods may show 'Terminating' for a few seconds: oc get pods -l ${LABEL_SEL}"
}

case "$MODE" in
  preview) do_preview ;;
  apply)   do_apply ;;
  status)  do_status ;;
  delete)  do_delete ;;
esac

echo ""
echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
if [ "$FAILS" -gt 0 ]; then
  exit 1
fi
exit 0
