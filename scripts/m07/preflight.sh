#!/usr/bin/env bash
#
# preflight.sh - read-only pre-lab check for module M07 (application deployment).
#
# Purpose:
#   Answers "can I start the M07 labs here?" before LAB-07-01 ... LAB-07-07:
#     - oc is installed, you are logged in, the cluster is OpenShift
#       (route.openshift.io) and the Build API (build.openshift.io) is enabled
#     - you are not working as a cluster-admin user (kubeadmin, system:admin)
#     - the target project exists and you can create Deployments, Services,
#       Routes and BuildConfigs in it, or (ENV-01) you may create it
#     - leftovers from earlier M07 attempts (label-based, see reset.sh)
#     - the S2I builder ImageStreamTag python:3.12-ubi9 exists in the
#       "openshift" namespace (LAB-07-04)
#     - the course Git repository and the notes-app/api context directory are
#       reachable over HTTPS (LAB-07-04)
#     - the lab images exist in their registries (anonymous manifest HEAD)
#     - the public course image ghcr.io/hakanbayraktar/hello-web:v3
#       (LAB-07-01 path A') can be pulled anonymously; only a WARN if not,
#       because LAB-07-01 path B (ubi10/httpd-24) needs no course image
#
# Usage:
#   preflight.sh [options]
#   preflight.sh --help
#
# Read-only: the script only runs "oc version", "oc whoami", "oc project",
# "oc get", "oc api-resources" and "oc auth can-i", plus HTTPS GET/HEAD
# requests with curl (Git smart-HTTP ref list, raw file HEAD, registry
# manifest HEAD and anonymous registry token). It never creates, changes or
# deletes cluster objects, never pulls images and never prints tokens.
#
# Network checks run from THIS machine. The build Pod and the nodes pull from
# the cluster's network; a PASS here does not prove cluster egress.
#
# Requirements: oc, curl (network checks). Works with bash 3.2 (macOS) and later.

set -euo pipefail

CONTEXT=""
PROJECT=""
OFFLINE=0
GIT_URL="https://github.com/hakanbayraktar/openshift.git"
GIT_REF="main"
CONTEXT_DIR="applications/notes-app/api"
BUILDER_ISTAG="python:3.12-ubi9"
BUILDER_NAMESPACE="openshift"
OC="${OC:-oc}"
CURL="${CURL:-curl}"
CURL_TIMEOUT="${CURL_TIMEOUT:-15}"

# Public course image (versions.yaml: hello_web_course_image). Checked with
# its own anonymous ghcr.io token flow; problems are WARN, not FAIL.
COURSE_REGISTRY="ghcr.io"
COURSE_REPO="hakanbayraktar/hello-web"
COURSE_TAG="v3"

# Images used by the M07 labs and demos (see versions.yaml).
DEFAULT_IMAGES="registry.access.redhat.com/ubi10/httpd-24:10.3
registry.access.redhat.com/ubi9/python-312:9.9
registry.k8s.io/e2e-test-images/agnhost:2.68.0
registry.k8s.io/e2e-test-images/agnhost:2.67.0"
EXTRA_IMAGES=""

# App labels used by the M07 labs (same list as reset.sh).
LAB_APPS="hello-web,hello-app,m07-client,root-nginx,root-free-web,broken-web,preview,tls-app,notes-api,notes-api-v2,notes-api-v3,notes-api-docker,notes-blue,notes-green"

PASSES=0
WARNS=0
FAILS=0

usage() {
  cat <<'EOF'
preflight.sh - read-only pre-lab check for module M07

Usage:
  preflight.sh [options]

Options:
      --context CTX        kubeconfig context to check (default: current context).
      --project NAME       Project to check (default: the active project).
                           ENV-01: lab07-web or lab07-notes (may not exist yet).
                           ENV-00: your <user>-dev project.
      --image IMAGE        Also check IMAGE in its registry (repeatable), e.g.
                           --image quay.io/<user>/hello-web:v3 for LAB-07-01 path A.
      --git-url URL        Git repository for LAB-07-04
                           (default: https://github.com/hakanbayraktar/openshift.git).
      --git-ref REF        Branch to check (default: main).
      --offline            Skip Git and registry network checks.
  -h, --help               Show this help.

Environment:
  OC                       oc binary to use (default: oc).
  CURL                     curl binary to use (default: curl).
  CURL_TIMEOUT             Seconds per HTTPS request (default: 15).

Exit codes:
  0  no failed check (warnings may exist)
  1  at least one check failed
  2  usage error

The script is read-only: it never creates, changes or deletes cluster objects,
never pulls images and never prints tokens. Network checks run from this
machine, not from the cluster.
EOF
}

pass() { PASSES=$((PASSES + 1)); printf 'PASS  %s\n' "$1"; }
warn() { WARNS=$((WARNS + 1)); printf 'WARN  %s\n' "$1"; }
fail() { FAILS=$((FAILS + 1)); printf 'FAIL  %s\n' "$1"; }
info() { printf 'INFO  %s\n' "$1"; }

summary_and_exit() {
  echo "== Summary: ${PASSES} pass, ${WARNS} warn, ${FAILS} fail =="
  if [ "$FAILS" -gt 0 ]; then
    exit 1
  fi
  exit 0
}

need_value() {
  [ $# -ge 2 ] && [ -n "$2" ] || { echo "error: $1 needs a value" >&2; exit 2; }
}

while [ $# -gt 0 ]; do
  case "$1" in
    --context)  need_value "$@"; CONTEXT="$2"; shift 2 ;;
    --project)  need_value "$@"; PROJECT="$2"; shift 2 ;;
    --image)    need_value "$@"; EXTRA_IMAGES="${EXTRA_IMAGES}${EXTRA_IMAGES:+
}$2"; shift 2 ;;
    --git-url)  need_value "$@"; GIT_URL="$2"; shift 2 ;;
    --git-ref)  need_value "$@"; GIT_REF="$2"; shift 2 ;;
    --offline)  OFFLINE=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

case "$GIT_URL" in
  https://*) ;;
  *) echo "error: --git-url must be an https:// URL" >&2; exit 2 ;;
esac

# Build the oc command with an optional --context.
oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

can_i() {
  # can_i VERB RESOURCE [NAMESPACE] -> prints yes/no/error
  local out
  if [ $# -ge 3 ]; then
    out="$(oc_cmd auth can-i "$1" "$2" -n "$3" 2>/dev/null || true)"
  else
    out="$(oc_cmd auth can-i "$1" "$2" 2>/dev/null || true)"
  fi
  printf '%s\n' "${out:-error}" | head -n 1
}

echo "== M07 preflight =="

# 1. oc on PATH
if ! command -v "$OC" >/dev/null 2>&1; then
  fail "oc not found on PATH (ENV-01 VM: run 'eval \$(crc oc-env)'; ENV-00: see LAB-06-02)"
  summary_and_exit
fi
pass "oc found: $(command -v "$OC")"

# 2. logged in?
if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  fail "not logged in (run 'oc login', see LAB-06-02) or the cluster is unreachable"
  summary_and_exit
fi
pass "logged in as: ${USER_NAME}"

SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"
info "API server: ${SERVER:-unknown}"
case "$SERVER" in
  *api.crc.testing*) info "environment: looks like ENV-01 (OpenShift Local)" ;;
  *127.0.0.1*|*localhost*) warn "API server is local (${SERVER}); this may be the M04 kind cluster, not OpenShift" ;;
  *) info "environment: remote cluster (ENV-00 Developer Sandbox or another OpenShift)" ;;
esac

# 3. OpenShift and Build API
ROUTE_TYPES="$(oc_cmd api-resources --api-group=route.openshift.io -o name 2>/dev/null || true)"
BUILD_TYPES="$(oc_cmd api-resources --api-group=build.openshift.io -o name 2>/dev/null || true)"
if printf '%s\n' "$ROUTE_TYPES" | grep -q '^routes'; then
  pass "route.openshift.io API group found: this is an OpenShift cluster"
else
  fail "route.openshift.io API group not found: the active context is not OpenShift (check 'oc config get-contexts')"
fi
if printf '%s\n' "$BUILD_TYPES" | grep -q '^buildconfigs'; then
  pass "build.openshift.io API group found (LAB-07-04 builds possible)"
else
  fail "build.openshift.io API group not found: the Build capability looks disabled; LAB-07-04..07 cannot run here"
fi

# 4. not a cluster-admin identity
case "$USER_NAME" in
  kube:admin|kubeadmin|system:admin)
    warn "you are logged in as a cluster-admin user (${USER_NAME}); M07 labs use 'developer' (oc config use-context crc-developer)" ;;
  *)
    pass "not a cluster-admin login name" ;;
esac

# 5. target project
ACTIVE_PROJECT="$(oc_cmd project -q 2>/dev/null || true)"
if [ -z "$PROJECT" ]; then
  PROJECT="$ACTIVE_PROJECT"
fi

CAN_CREATE_PROJECT="$(can_i create projectrequests)"
if [ -z "$PROJECT" ]; then
  warn "no active project and no --project given"
  if [ "$CAN_CREATE_PROJECT" = "yes" ]; then
    pass "you may create projects (oc new-project lab07-web / lab07-notes)"
  else
    fail "you may not create projects (oc auth can-i create projectrequests: ${CAN_CREATE_PROJECT}); ENV-00: switch to your <user>-dev project"
  fi
else
  case "$PROJECT" in
    default|kube-*|openshift|openshift-*)
      warn "project '${PROJECT}' is a default/system project; do not run lab workloads here" ;;
  esac
  if oc_cmd get project "$PROJECT" -o name >/dev/null 2>&1; then
    pass "project exists and is visible: ${PROJECT}"
    PROJECT_EXISTS=1
  else
    PROJECT_EXISTS=0
    case "$PROJECT" in
      lab07-*)
        if [ "$CAN_CREATE_PROJECT" = "yes" ]; then
          pass "project ${PROJECT} does not exist yet; you may create it (oc new-project ${PROJECT})"
        else
          fail "project ${PROJECT} does not exist and you may not create projects (ENV-00: use your <user>-dev project)"
        fi ;;
      *)
        fail "project ${PROJECT} not found or not visible to ${USER_NAME}" ;;
    esac
  fi

  if [ "$PROJECT_EXISTS" -eq 1 ]; then
    for res in deployments services routes.route.openshift.io buildconfigs.build.openshift.io; do
      ans="$(can_i create "$res" "$PROJECT")"
      if [ "$ans" = "yes" ]; then
        pass "you can create ${res%%.*} in ${PROJECT}"
      else
        fail "you cannot create ${res%%.*} in ${PROJECT} (oc auth can-i returned '${ans}')"
      fi
    done
    ans="$(can_i create networkpolicies.networking.k8s.io "$PROJECT")"
    info "oc auth can-i create networkpolicies in ${PROJECT}: ${ans} (LAB-07-02 Ek-1 records this; Ek-2 needs yes)"

    LEFTOVERS="$(oc_cmd get all,buildconfig,imagestream -n "$PROJECT" -l "app in (${LAB_APPS})" -o name 2>/dev/null | wc -l | tr -d ' ' || true)"
    NP_LEFT="$(oc_cmd get networkpolicy -n "$PROJECT" -l course-lab=lab-07-02 -o name 2>/dev/null | wc -l | tr -d ' ' || true)"
    if [ "${LEFTOVERS:-0}" -eq 0 ] && [ "${NP_LEFT:-0}" -eq 0 ]; then
      pass "no M07 leftovers in ${PROJECT}"
    else
      warn "${LEFTOVERS:-0} labelled M07 objects and ${NP_LEFT:-0} LAB-07-02 NetworkPolicies in ${PROJECT}; expected if you continue a lab chain, otherwise see 'scripts/m07/reset.sh --namespace ${PROJECT}'"
    fi
  fi
fi

LAB_PROJECTS="$(oc_cmd get projects -o name 2>/dev/null | sed -n 's#^project\.project\.openshift\.io/##p; s#^project/##p' | grep -E '^lab07-(web|notes|other)$' | tr '\n' ' ' || true)"
if [ -n "$LAB_PROJECTS" ]; then
  info "existing M07 lab projects: ${LAB_PROJECTS}"
fi

# 6. S2I builder ImageStreamTag
BUILDER_REF="$(oc_cmd get istag "$BUILDER_ISTAG" -n "$BUILDER_NAMESPACE" -o jsonpath='{.image.dockerImageReference}' 2>/dev/null || true)"
if [ -n "$BUILDER_REF" ]; then
  pass "builder ImageStreamTag ${BUILDER_NAMESPACE}/${BUILDER_ISTAG} found (${BUILDER_REF%%@*})"
else
  warn "builder ImageStreamTag ${BUILDER_NAMESPACE}/${BUILDER_ISTAG} not found or not readable; use the fallback builder in LAB-07-04 step 2 (registry.access.redhat.com/ubi9/python-312:9.9~...)"
fi

# 7. network checks
if [ "$OFFLINE" -eq 1 ]; then
  info "--offline: Git and registry checks skipped"
  summary_and_exit
fi

if ! command -v "$CURL" >/dev/null 2>&1; then
  warn "curl not found: Git and registry checks skipped"
  summary_and_exit
fi

curl_code() {
  # curl_code URL [curl options...] -> prints the final HTTP status (000 on network error)
  local url="$1"
  shift
  "$CURL" -sS -L -o /dev/null -w '%{http_code}' --max-time "$CURL_TIMEOUT" "$@" "$url" 2>/dev/null || true
}

info "network checks run from this machine, not from the cluster"

# 7a. Git repository (smart HTTP ref advertisement, read-only)
GIT_BASE="${GIT_URL%/}"
case "$GIT_BASE" in
  *.git) ;;
  *) GIT_BASE="${GIT_BASE}.git" ;;
esac
code="$(curl_code "${GIT_BASE}/info/refs?service=git-upload-pack")"
case "$code" in
  200) pass "Git repository reachable over HTTPS: ${GIT_URL}" ;;
  000) warn "Git repository not reachable from this machine (network error or timeout): ${GIT_URL}" ;;
  401|403|404) fail "Git repository answered HTTP ${code}: ${GIT_URL} (private, renamed or missing?)" ;;
  *) warn "Git repository answered HTTP ${code}: ${GIT_URL}" ;;
esac

# 7b. context directory on the branch (GitHub only)
case "$GIT_URL" in
  https://github.com/*)
    SLUG="${GIT_URL#https://github.com/}"
    SLUG="${SLUG%/}"
    SLUG="${SLUG%.git}"
    RAW_URL="https://raw.githubusercontent.com/${SLUG}/${GIT_REF}/${CONTEXT_DIR}/requirements.txt"
    code="$(curl_code "$RAW_URL" -I)"
    case "$code" in
      200) pass "context dir ${CONTEXT_DIR} found on branch ${GIT_REF}" ;;
      404) fail "${CONTEXT_DIR}/requirements.txt not found on branch ${GIT_REF} (not pushed yet, or wrong --git-ref)" ;;
      000) warn "could not check ${CONTEXT_DIR} on branch ${GIT_REF} (network error or timeout)" ;;
      *) warn "raw file check for ${CONTEXT_DIR} answered HTTP ${code}" ;;
    esac ;;
  *)
    info "context dir check skipped (only implemented for github.com URLs)" ;;
esac

# 7c. registry manifests (anonymous HEAD; follows the Bearer token flow on 401)
ACCEPT_HDR='Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json'

registry_check() {
  local image="$1" registry rest repo tag url out code effective auth realm service scope token
  case "$image" in
    */*) ;;
    *) warn "image '${image}' must include a registry (e.g. quay.io/user/app:tag)"; return 0 ;;
  esac
  case "$image" in
    *@*) warn "digest references are not checked: ${image}"; return 0 ;;
  esac
  registry="${image%%/*}"
  rest="${image#*/}"
  case "$rest" in
    *:*) repo="${rest%:*}"; tag="${rest##*:}" ;;
    *) repo="$rest"; tag="latest" ;;
  esac
  if [ "$registry" = "docker.io" ]; then
    registry="registry-1.docker.io"
  fi
  url="https://${registry}/v2/${repo}/manifests/${tag}"

  # HEAD only: no manifest body and no layers are downloaded.
  out="$("$CURL" -sS -I -L --max-time "$CURL_TIMEOUT" -H "$ACCEPT_HDR" \
    -w 'EFFECTIVE_URL=%{url_effective}\n' "$url" 2>/dev/null | tr -d '\r' || true)"
  code="$(printf '%s\n' "$out" | awk '/^HTTP\//{c=$2} END{print c+0}')"
  effective="$(printf '%s\n' "$out" | sed -n 's/^EFFECTIVE_URL=//p' | tail -n 1)"
  [ -n "$effective" ] || effective="$url"

  if [ "$code" = "401" ]; then
    # Anonymous Bearer token flow (registry v2 token auth). The token is
    # kept in a local variable only and never printed.
    auth="$(printf '%s\n' "$out" | grep -i '^www-authenticate: *bearer' | tail -n 1 || true)"
    realm="$(printf '%s\n' "$auth" | sed -n 's/.*realm="\([^"]*\)".*/\1/p')"
    service="$(printf '%s\n' "$auth" | sed -n 's/.*service="\([^"]*\)".*/\1/p')"
    scope="$(printf '%s\n' "$auth" | sed -n 's/.*scope="\([^"]*\)".*/\1/p')"
    [ -n "$scope" ] || scope="repository:${repo}:pull"
    if [ -n "$realm" ]; then
      if [ -n "$service" ]; then
        token="$("$CURL" -sS -G --max-time "$CURL_TIMEOUT" "$realm" \
          --data-urlencode "service=${service}" --data-urlencode "scope=${scope}" 2>/dev/null || true)"
      else
        token="$("$CURL" -sS -G --max-time "$CURL_TIMEOUT" "$realm" \
          --data-urlencode "scope=${scope}" 2>/dev/null || true)"
      fi
      token="$(printf '%s\n' "$token" | sed -E -n 's/.*"(token|access_token)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -n 1)"
      if [ -n "$token" ]; then
        # Retry against the final URL: curl drops Authorization on cross-host redirects.
        code="$("$CURL" -sS -I -L -o /dev/null -w '%{http_code}' --max-time "$CURL_TIMEOUT" \
          -H "$ACCEPT_HDR" -H "Authorization: Bearer ${token}" "$effective" 2>/dev/null || true)"
      fi
      token=""
    fi
  fi

  case "$code" in
    200) pass "image found in registry: ${image}" ;;
    404) fail "image tag not found in registry: ${image}" ;;
    401|403) warn "registry refused anonymous access (HTTP ${code}): ${image} (private repository? the cluster would need a pull secret)" ;;
    0|000|"") warn "registry not reachable from this machine: ${image}" ;;
    *) warn "registry answered HTTP ${code} for ${image}" ;;
  esac
}

# 7d. course image (LAB-07-01 path A'): anonymous ghcr.io pull token, then a
# manifest HEAD. The token stays in a local variable and is never printed.
course_image_check() {
  local image="${COURSE_REGISTRY}/${COURSE_REPO}:${COURSE_TAG}" token code
  local fallback="LAB-07-01 path B (registry.access.redhat.com/ubi10/httpd-24:10.3) works without it"
  token="$("$CURL" -sS --max-time "$CURL_TIMEOUT" \
    "https://${COURSE_REGISTRY}/token?scope=repository:${COURSE_REPO}:pull" 2>/dev/null || true)"
  token="$(printf '%s\n' "$token" | sed -E -n 's/.*"(token|access_token)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -n 1)"
  if [ -z "$token" ]; then
    warn "could not get an anonymous ${COURSE_REGISTRY} pull token for ${image} (network, proxy or registry problem); ${fallback}"
    return 0
  fi
  code="$("$CURL" -sS -I -o /dev/null -w '%{http_code}' --max-time "$CURL_TIMEOUT" \
    -H "$ACCEPT_HDR" -H "Authorization: Bearer ${token}" \
    "https://${COURSE_REGISTRY}/v2/${COURSE_REPO}/manifests/${COURSE_TAG}" 2>/dev/null || true)"
  token=""
  case "$code" in
    200) pass "course image pullable anonymously: ${image}" ;;
    401|403) warn "course image refused anonymous pull (HTTP ${code}): ${image}; ${fallback}" ;;
    404) warn "course image tag not found (HTTP 404): ${image}; ${fallback}" ;;
    0|000|"") warn "course image registry not reachable from this machine: ${image}; ${fallback}" ;;
    *) warn "course image check answered HTTP ${code}: ${image}; ${fallback}" ;;
  esac
}

course_image_check

ALL_IMAGES="$DEFAULT_IMAGES"
if [ -n "$EXTRA_IMAGES" ]; then
  ALL_IMAGES="${ALL_IMAGES}
${EXTRA_IMAGES}"
fi
while IFS= read -r img; do
  [ -n "$img" ] || continue
  registry_check "$img"
done <<EOF
$ALL_IMAGES
EOF

summary_and_exit
