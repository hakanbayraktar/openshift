#!/usr/bin/env bash
#
# reset.sh - list (default) or delete what the M07 labs created.
#
# Purpose:
#   Class reset for module M07 (application deployment), matching
#   modules/M07-application-deployment/instructor/notes.md section 7:
#
#   Objects (ENV-00 Developer Sandbox, or any project; default scope):
#     - "all" objects labelled app in (hello-web, hello-app, m07-client,
#       root-nginx, root-free-web, broken-web, preview, tls-app, notes-blue,
#       notes-green, notes-api-v3, notes-api-docker). root-free-web and
#       preview are the LAB-07-01 challenge apps; notes-api-docker is the
#       LAB-07-04 Challenge 1 Docker build ("oc delete all -l
#       app=notes-api-docker"; BuildConfig, Build and ImageStream are in the
#       OpenShift "all" category).
#     - Deployments, Services, BuildConfigs (and their Builds), ImageStreams
#       and Routes labelled app in (notes-api, notes-api-v2)
#     - Route "notes-api", only if it still exists and points to a
#       notes-api, notes-api-v2 or notes-api-v3 Service
#     - Secret "tls-app-cert", only if the service CA created it for the
#       Service "tls-app" (annotation service.beta.openshift.io/originating-service-name)
#     - NetworkPolicies labelled course-lab=lab-07-02 (LAB-07-02 Ek-2);
#       unlabelled policies such as the Sandbox defaults are never touched
#
#   Projects (ENV-01 OpenShift Local; only with --projects):
#     - lab07-web, lab07-notes, lab07-other, and only those whose
#       openshift.io/requester annotation equals the logged-in user
#       (i.e. projects you created with oc new-project). No other project
#       is ever deleted.
#
# Usage:
#   reset.sh [options]            # dry run: list only, deletes nothing
#   reset.sh --yes [options]      # delete after an interactive confirmation
#   reset.sh --help
#
# Safety:
#   - Dry run by default. --yes is required to delete, and the script then
#     asks you to type "delete" on a terminal; without a terminal it refuses.
#   - Refuses default/system projects (default, kube-*, openshift, openshift-*).
#   - Never deletes the active Sandbox project itself, never deletes projects
#     other than lab07-web, lab07-notes and lab07-other, never deletes
#     unlabelled objects except the two named, ownership-checked objects above.
#   - Never prints Secret contents or tokens.
#
# Requirements: oc. Works with bash 3.2 (macOS) and later.

set -euo pipefail

CONTEXT=""
NAMESPACE=""
DO_PROJECTS=0
DO_DELETE=0
OC="${OC:-oc}"

LAB_PROJECTS="lab07-web lab07-notes lab07-other"
SEL_ALL="app in (hello-web,hello-app,m07-client,root-nginx,root-free-web,broken-web,preview,tls-app,notes-blue,notes-green,notes-api-v3,notes-api-docker)"
SEL_NEWAPP="app in (notes-api,notes-api-v2)"
NEWAPP_TYPES="deployment,service,buildconfig,imagestream,route"
SEL_NETPOL="course-lab=lab-07-02"

usage() {
  cat <<'EOF'
reset.sh - list (default) or delete what the M07 labs created

Usage:
  reset.sh [options]

Options:
      --namespace NS   Project to clean (default: the active project).
      --projects       Also handle the ENV-01 lab projects lab07-web,
                       lab07-notes and lab07-other (only those you created).
      --yes            Delete. Without it the script only lists (dry run).
                       With it the script still asks you to type "delete".
      --context CTX    kubeconfig context to use (default: current context).
  -h, --help           Show this help.

Environment:
  OC                   oc binary to use (default: oc).

Exit codes:
  0  dry run finished, or deletion finished with nothing left
  1  not logged in, or something was left after deletion
  2  usage error or refused (system project, no terminal for confirmation,
     confirmation not given)

Scope: label selectors from instructor/notes.md section 7 (including the
LAB-07-01 challenge apps root-free-web and preview, and the LAB-07-04
Challenge 1 app notes-api-docker), the LAB-07-02 NetworkPolicy label
course-lab=lab-07-02, two ownership-checked named objects
(Route notes-api, Secret tls-app-cert) and, with --projects, the three lab07-*
projects. Nothing else is touched.
EOF
}

need_value() {
  [ $# -ge 2 ] && [ -n "$2" ] || { echo "error: $1 needs a value" >&2; exit 2; }
}

while [ $# -gt 0 ]; do
  case "$1" in
    --namespace|-n) need_value "$@"; NAMESPACE="$2"; shift 2 ;;
    --projects)     DO_PROJECTS=1; shift ;;
    --yes)          DO_DELETE=1; shift ;;
    --context)      need_value "$@"; CONTEXT="$2"; shift 2 ;;
    -h|--help)      usage; exit 0 ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

say() { printf '%s\n' "$1"; }

if ! command -v "$OC" >/dev/null 2>&1; then
  echo "error: oc not found on PATH" >&2
  exit 1
fi
if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  echo "error: not logged in (oc login) or the cluster is unreachable" >&2
  exit 1
fi
SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"

if [ -z "$NAMESPACE" ]; then
  NAMESPACE="$(oc_cmd project -q 2>/dev/null || true)"
fi

OBJECTS_ENABLED=1
if [ -z "$NAMESPACE" ]; then
  OBJECTS_ENABLED=0
else
  case "$NAMESPACE" in
    default|kube-*|openshift|openshift-*)
      echo "error: refusing to clean the default/system project '${NAMESPACE}'" >&2
      exit 2 ;;
  esac
  if ! oc_cmd get project "$NAMESPACE" -o name >/dev/null 2>&1; then
    say "INFO  project ${NAMESPACE} not found or not visible; object cleanup skipped"
    OBJECTS_ENABLED=0
  fi
fi

if [ "$OBJECTS_ENABLED" -eq 0 ] && [ "$DO_PROJECTS" -eq 0 ]; then
  echo "error: no project to clean (use --namespace NS, or --projects for the ENV-01 lab projects)" >&2
  exit 2
fi

MODE="dry run"
if [ "$DO_DELETE" -eq 1 ]; then
  MODE="delete"
fi
say "== M07 reset (${MODE}) =="
say "INFO  user: ${USER_NAME}"
say "INFO  API server: ${SERVER:-unknown}"
if [ "$OBJECTS_ENABLED" -eq 1 ]; then
  say "INFO  project for object cleanup: ${NAMESPACE}"
fi

# ---------------------------------------------------------------------------
# Collect the plan.
# ---------------------------------------------------------------------------

list_names() {
  # list_names TYPES SELECTOR -> resource names, one per line (empty if none)
  oc_cmd get "$1" -n "$NAMESPACE" -l "$2" -o name 2>/dev/null || true
}

PLAN_ALL=""
PLAN_NEWAPP=""
PLAN_NETPOL=""
ROUTE_OK=0
SECRET_OK=0
ROUTE_TARGET=""

collect_objects() {
  PLAN_ALL="$(list_names all "$SEL_ALL")"
  PLAN_NEWAPP="$(list_names "$NEWAPP_TYPES" "$SEL_NEWAPP")"
  PLAN_NETPOL="$(list_names networkpolicy "$SEL_NETPOL")"

  ROUTE_OK=0
  ROUTE_TARGET="$(oc_cmd get route notes-api -n "$NAMESPACE" -o jsonpath='{.spec.to.kind}/{.spec.to.name}' 2>/dev/null || true)"
  case "$ROUTE_TARGET" in
    Service/notes-api|Service/notes-api-v2|Service/notes-api-v3) ROUTE_OK=1 ;;
  esac
  # Already covered by the label selector: do not list or count it twice.
  if [ "$ROUTE_OK" -eq 1 ] && printf '%s\n' "$PLAN_NEWAPP" | grep -q '^route[^/]*/notes-api$'; then
    ROUTE_OK=0
    ROUTE_TARGET=""
  fi

  SECRET_OK=0
  local origin
  origin="$(oc_cmd get secret tls-app-cert -n "$NAMESPACE" \
    -o jsonpath='{.metadata.annotations.service\.beta\.openshift\.io/originating-service-name}' 2>/dev/null || true)"
  if [ "$origin" = "tls-app" ]; then
    SECRET_OK=1
  fi
}

print_block() {
  # print_block TITLE CONTENT
  if [ -n "$2" ]; then
    say "  $1:"
    printf '%s\n' "$2" | sed 's/^/    /'
  else
    say "  $1: none"
  fi
}

PROJECTS_TO_DELETE=""
PROJECTS_SKIPPED=""
PROJECT_COUNT=0

collect_projects() {
  local p requester
  PROJECTS_TO_DELETE=""
  PROJECTS_SKIPPED=""
  PROJECT_COUNT=0
  for p in $LAB_PROJECTS; do
    if ! oc_cmd get project "$p" -o name >/dev/null 2>&1; then
      continue
    fi
    requester="$(oc_cmd get project "$p" -o jsonpath='{.metadata.annotations.openshift\.io/requester}' 2>/dev/null || true)"
    if [ -n "$requester" ] && [ "$requester" = "$USER_NAME" ]; then
      PROJECTS_TO_DELETE="${PROJECTS_TO_DELETE}${p} "
      PROJECT_COUNT=$((PROJECT_COUNT + 1))
    else
      PROJECTS_SKIPPED="${PROJECTS_SKIPPED}${p}(requester=${requester:-unknown}) "
    fi
  done
}

TOTAL=0

show_plan() {
  TOTAL=0
  if [ "$OBJECTS_ENABLED" -eq 1 ]; then
    collect_objects
    say "-- Objects in project ${NAMESPACE}"
    print_block "all -l '${SEL_ALL}'" "$PLAN_ALL"
    print_block "${NEWAPP_TYPES} -l '${SEL_NEWAPP}'" "$PLAN_NEWAPP"
    print_block "networkpolicy -l ${SEL_NETPOL}" "$PLAN_NETPOL"
    if [ "$ROUTE_OK" -eq 1 ]; then
      say "  route notes-api (points to ${ROUTE_TARGET})"
    elif [ -n "$ROUTE_TARGET" ]; then
      say "  route notes-api: kept, points to ${ROUTE_TARGET} (not an M07 Service)"
    fi
    if [ "$SECRET_OK" -eq 1 ]; then
      say "  secret tls-app-cert (service serving certificate of Service tls-app)"
    elif oc_cmd get secret tls-app-cert -n "$NAMESPACE" -o name >/dev/null 2>&1; then
      say "  secret tls-app-cert: kept, not created by the service CA for Service tls-app"
    fi
    for block in "$PLAN_ALL" "$PLAN_NEWAPP" "$PLAN_NETPOL"; do
      if [ -n "$block" ]; then
        TOTAL=$((TOTAL + $(printf '%s\n' "$block" | grep -c .)))
      fi
    done
    TOTAL=$((TOTAL + ROUTE_OK + SECRET_OK))
  fi

  if [ "$DO_PROJECTS" -eq 1 ]; then
    collect_projects
    say "-- ENV-01 lab projects (${LAB_PROJECTS})"
    case "$SERVER" in
      *api.crc.testing*) ;;
      *) say "  WARN  API server is not OpenShift Local (api.crc.testing); check you are on the right cluster" ;;
    esac
    if [ -n "$PROJECTS_TO_DELETE" ]; then
      say "  delete: ${PROJECTS_TO_DELETE}"
      TOTAL=$((TOTAL + PROJECT_COUNT))
    else
      say "  delete: none"
    fi
    if [ -n "$PROJECTS_SKIPPED" ]; then
      say "  kept (not created by ${USER_NAME}): ${PROJECTS_SKIPPED}"
    fi
  fi
}

show_plan

if [ "$DO_DELETE" -eq 0 ]; then
  say "== Dry run: ${TOTAL} item(s) would be deleted; nothing was changed. Re-run with --yes to delete. =="
  exit 0
fi

if [ "$TOTAL" -eq 0 ]; then
  say "== Nothing to delete. =="
  exit 0
fi

# ---------------------------------------------------------------------------
# Interactive confirmation (required even with --yes).
# ---------------------------------------------------------------------------
if [ ! -t 0 ]; then
  echo "error: --yes needs an interactive terminal to confirm; nothing deleted" >&2
  exit 2
fi
printf 'Type "delete" to delete the %s item(s) listed above: ' "$TOTAL"
read -r ANSWER || ANSWER=""
if [ "$ANSWER" != "delete" ]; then
  echo "Not confirmed; nothing deleted." >&2
  exit 2
fi

# ---------------------------------------------------------------------------
# Delete.
# ---------------------------------------------------------------------------
if [ "$OBJECTS_ENABLED" -eq 1 ]; then
  if [ -n "$PLAN_ALL" ]; then
    oc_cmd delete all -n "$NAMESPACE" -l "$SEL_ALL" --ignore-not-found
  fi
  if [ -n "$PLAN_NEWAPP" ]; then
    oc_cmd delete "$NEWAPP_TYPES" -n "$NAMESPACE" -l "$SEL_NEWAPP" --ignore-not-found
  fi
  if [ -n "$PLAN_NETPOL" ]; then
    oc_cmd delete networkpolicy -n "$NAMESPACE" -l "$SEL_NETPOL" --ignore-not-found
  fi
  if [ "$ROUTE_OK" -eq 1 ]; then
    oc_cmd delete route notes-api -n "$NAMESPACE" --ignore-not-found
  fi
  if [ "$SECRET_OK" -eq 1 ]; then
    oc_cmd delete secret tls-app-cert -n "$NAMESPACE" --ignore-not-found
  fi
fi

if [ "$DO_PROJECTS" -eq 1 ] && [ -n "$PROJECTS_TO_DELETE" ]; then
  for p in $PROJECTS_TO_DELETE; do
    oc_cmd delete project "$p" --ignore-not-found
  done
fi

# ---------------------------------------------------------------------------
# Verify.
# ---------------------------------------------------------------------------
say "-- After deletion"
LEFT=0
NS_BEING_DELETED=0
case " ${PROJECTS_TO_DELETE} " in
  *" ${NAMESPACE} "*) NS_BEING_DELETED=1 ;;
esac
if [ "$OBJECTS_ENABLED" -eq 1 ] && [ "$NS_BEING_DELETED" -eq 0 ] \
  && oc_cmd get project "$NAMESPACE" -o name >/dev/null 2>&1; then
  collect_objects
  for block in "$PLAN_ALL" "$PLAN_NEWAPP" "$PLAN_NETPOL"; do
    if [ -n "$block" ]; then
      printf '%s\n' "$block" | sed 's/^/  left: /'
      LEFT=$((LEFT + $(printf '%s\n' "$block" | grep -c .)))
    fi
  done
  LEFT=$((LEFT + ROUTE_OK + SECRET_OK))
fi
if [ "$DO_PROJECTS" -eq 1 ]; then
  # Project deletion is asynchronous; "Terminating" projects are reported, not counted.
  for p in $PROJECTS_TO_DELETE; do
    phase="$(oc_cmd get project "$p" -o jsonpath='{.status.phase}' 2>/dev/null || true)"
    if [ -n "$phase" ]; then
      say "  project ${p}: ${phase} (deletion continues in the background)"
    else
      say "  project ${p}: gone"
    fi
  done
fi

if [ "$LEFT" -gt 0 ]; then
  say "== ${LEFT} item(s) still present; check 'oc get pods' (build Pods) and re-run. =="
  exit 1
fi
say "== Done. =="
exit 0
