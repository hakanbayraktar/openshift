#!/usr/bin/env bash
#
# cleanup.sh - remove the Podman resources left over from the M03 labs.
#
# Purpose:
#   Lists, and on request removes, every Podman pod, container and volume
#   whose name starts with "m03-". This covers the containers of
#   LAB-03-01 ... LAB-03-08, the m03-pod pod of LAB-03-07 (also when it was
#   recreated with "podman kube play"), the m03-data volume of LAB-03-03 and
#   the local registry of LAB-03-05 (container m03-registry, volume
#   m03-registry-data).
#
# Usage:
#   cleanup.sh               list what would be removed (read-only, default)
#   cleanup.sh --delete      list, ask for confirmation, then remove
#   cleanup.sh --delete --yes
#                            remove without asking (for scripted resets)
#   cleanup.sh --help
#
# Scope - the script never touches:
#   - images (localhost/hello-web:*, localhost/m03-challenge:*, UBI images ...)
#   - files under ~/m03 (lab work, RAPOR.md, m03-pod.yaml)
#   - any pod, container or volume whose name does not start with "m03-"
#
# Requirements: podman (rootless is fine). Works with bash 3.2+.
#
# Exit codes: 0 success (or nothing to do), 1 a removal failed or the user
#             declined, 2 usage error or missing prerequisite.

set -euo pipefail

readonly PREFIX="m03-"

usage() {
  cat <<'EOF'
cleanup.sh - remove the Podman resources left over from the M03 labs

Usage:
  cleanup.sh                  List the m03-* pods, containers and volumes that
                              would be removed. Read-only; this is the default.
  cleanup.sh --delete         List them, ask for confirmation, then remove them.
  cleanup.sh --delete --yes   Remove them without asking.
  cleanup.sh -h | --help      Show this help and exit.

What is removed (only names starting with "m03-"):
  pods        e.g. m03-pod (LAB-03-07), with all containers inside it
  containers  e.g. m03-web, m03-hello-web, m03-v3, m03-fix-random and the
              local registry container m03-registry (LAB-03-05)
  volumes     e.g. m03-data (LAB-03-03) and m03-registry-data (LAB-03-05).
              Removing m03-registry-data deletes every image pushed to the
              local registry.

Never removed: images, files under ~/m03, and anything not named m03-*.
To remove the lab images as well, follow the cleanup sections of
LAB-03-04, LAB-03-05 and LAB-03-08.

Exit codes: 0 success or nothing to do, 1 a removal failed or you declined,
2 usage error or missing prerequisite.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'cleanup.sh --help' for usage." >&2
  exit 2
}

DELETE=0
ASSUME_YES=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --delete) DELETE=1; shift ;;
    -y|--yes) ASSUME_YES=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
if [ "${ASSUME_YES}" -eq 1 ] && [ "${DELETE}" -eq 0 ]; then
  die_usage "--yes only makes sense together with --delete"
fi

if ! command -v podman >/dev/null 2>&1; then
  echo "ERROR: 'podman' not found in PATH. Run this on the lab machine." >&2
  exit 2
fi
if ! podman info >/dev/null 2>&1; then
  echo "ERROR: 'podman info' failed. On macOS/Windows run 'podman machine start' first." >&2
  exit 2
fi

# Print the input lines that start with PREFIX, one per line.
filter_prefix() {
  local line
  while IFS= read -r line; do
    case "${line}" in
      "${PREFIX}"*) printf '%s\n' "${line}" ;;
    esac
  done
}

PODS=$(podman pod ps --format '{{.Name}}' | filter_prefix)
CONTAINERS=$(podman ps -a --format '{{.Names}}' | filter_prefix)
VOLUMES=$(podman volume ls --format '{{.Name}}' | filter_prefix)

print_group() {
  local title="$1" items="$2" item
  echo "${title}:"
  if [ -z "${items}" ]; then
    echo "  (none)"
    return 0
  fi
  while IFS= read -r item; do
    case "${item}" in
      m03-registry) echo "  ${item}   <- local registry (LAB-03-05)" ;;
      m03-registry-data) echo "  ${item}   <- local registry storage; pushed images are lost" ;;
      *) echo "  ${item}" ;;
    esac
  done <<<"${items}"
}

echo "M03 lab resources (names starting with '${PREFIX}'):"
print_group "Pods (removed together with their containers)" "${PODS}"
print_group "Containers" "${CONTAINERS}"
print_group "Volumes" "${VOLUMES}"
echo

if [ -z "${PODS}${CONTAINERS}${VOLUMES}" ]; then
  echo "Nothing to remove."
  exit 0
fi

if [ "${DELETE}" -eq 0 ]; then
  echo "Dry run: nothing was removed. Re-run with --delete to remove the items above."
  exit 0
fi

if [ "${ASSUME_YES}" -eq 0 ]; then
  if [ ! -t 0 ]; then
    echo "ERROR: no terminal to ask for confirmation; re-run with --delete --yes." >&2
    exit 1
  fi
  printf 'Remove all items listed above? This cannot be undone. [y/N] '
  answer=""
  read -r answer || true
  case "${answer}" in
    y|Y|yes|YES) ;;
    *) echo "Aborted; nothing was removed."; exit 1 ;;
  esac
fi

ERRORS=0

if [ -n "${PODS}" ]; then
  while IFS= read -r pod; do
    if podman pod rm -f "${pod}" >/dev/null; then
      echo "removed pod: ${pod}"
    else
      echo "FAILED to remove pod: ${pod}" >&2
      ERRORS=$((ERRORS + 1))
    fi
  done <<<"${PODS}"
fi

if [ -n "${CONTAINERS}" ]; then
  while IFS= read -r ctr; do
    # Containers of a removed pod are already gone.
    if ! podman container exists "${ctr}"; then
      echo "already gone: ${ctr}"
      continue
    fi
    if podman rm -f "${ctr}" >/dev/null; then
      echo "removed container: ${ctr}"
    else
      echo "FAILED to remove container: ${ctr}" >&2
      ERRORS=$((ERRORS + 1))
    fi
  done <<<"${CONTAINERS}"
fi

if [ -n "${VOLUMES}" ]; then
  while IFS= read -r vol; do
    # No --force: a volume still used by a non-m03 container is left alone.
    if podman volume rm "${vol}" >/dev/null; then
      echo "removed volume: ${vol}"
    else
      echo "FAILED to remove volume: ${vol} (still in use by another container?)" >&2
      ERRORS=$((ERRORS + 1))
    fi
  done <<<"${VOLUMES}"
fi

echo
if [ "${ERRORS}" -gt 0 ]; then
  echo "Finished with ${ERRORS} error(s)."
  exit 1
fi
echo "Done. Images and files under ~/m03 were not touched."
