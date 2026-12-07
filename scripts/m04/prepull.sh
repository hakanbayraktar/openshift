#!/usr/bin/env bash
#
# prepull.sh - pre-pull the M04 container images with podman.
#
# Purpose:
#   In a classroom many students pull the same images from one public IP,
#   which can hit registry rate limits (Docker Hub in particular). Run this
#   before class, on the same machine and as the same user that runs kind.
#
#   Images (versions as pinned in versions.yaml and the M04 README):
#     - kind node image  docker.io/kindest/node v1.37.0, pinned by digest
#     - lab images       agnhost 2.68.0 and 2.67.0, ubi10/httpd-24:10.3,
#                        ubi10/ubi-minimal:10.3 (or the ubi9 9.8 images with --ubi9)
#
#   kind creates its node container from the host's podman image storage, so
#   a pre-pulled node image is used directly by "kind create cluster". The lab
#   images run inside the kind node (containerd), not in host podman; to reuse
#   them offline, save them with --save DIR and load them into a running
#   cluster with "kind load image-archive FILE --name m04".
#
# Usage:
#   prepull.sh                 list images, show which are present and their size (default, read-only)
#   prepull.sh --pull          pull missing images, then show sizes
#   prepull.sh --pull --save DIR
#                              also write lab images as docker archives into DIR
#   prepull.sh --help
#
# Default mode is read-only. --pull only adds images to local podman storage
# and --save only writes new archive files; nothing is ever removed or
# overwritten. Works with bash 3.2 (macOS) and later.

set -euo pipefail

readonly KIND_NODE_TAG="v1.37.0"
readonly KIND_NODE_IMAGE="docker.io/kindest/node@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
readonly AGNHOST_IMAGE="registry.k8s.io/e2e-test-images/agnhost:2.68.0"
readonly AGNHOST_PREV_IMAGE="registry.k8s.io/e2e-test-images/agnhost:2.67.0"
readonly HTTPD_UBI10="registry.access.redhat.com/ubi10/httpd-24:10.3"
readonly MINIMAL_UBI10="registry.access.redhat.com/ubi10/ubi-minimal:10.3"
readonly HTTPD_UBI9="registry.access.redhat.com/ubi9/httpd-24:9.8"
readonly MINIMAL_UBI9="registry.access.redhat.com/ubi9/ubi-minimal:9.8"

DO_PULL="no"
USE_UBI9="no"
SAVE_DIR=""
TOTAL_BYTES=0
MISSING=0

usage() {
  cat <<'EOF'
prepull.sh - pre-pull the M04 container images with podman

Usage:
  prepull.sh [--pull] [--ubi9] [--save DIR]

Options:
  (none)        List the images, whether each is present locally and its size.
                Read-only.
  --pull        Pull the images that are missing (already present images are
                skipped), then list them with sizes.
  --ubi9        Use ubi9/httpd-24:9.8 and ubi9/ubi-minimal:9.8 instead of the
                ubi10 10.3 images (for x86_64 CPUs without x86-64-v3, see the
                M04 README).
  --save DIR    With --pull: write each lab image (not the kind node image) as
                a docker archive into DIR (existing archives are kept). Load one
                into a running cluster with:
                  kind load image-archive DIR/FILE.tar --name m04
  -h, --help    Show this help.

Run as the same user that runs kind (no sudo). On macOS and Windows the
podman machine must be running ("podman machine start").

Images:
  docker.io/kindest/node v1.37.0 (pinned by digest, used by kind-m04.yaml)
  registry.k8s.io/e2e-test-images/agnhost:2.68.0
  registry.k8s.io/e2e-test-images/agnhost:2.67.0   (LAB-04-03 rolling update)
  registry.access.redhat.com/ubi10/httpd-24:10.3
  registry.access.redhat.com/ubi10/ubi-minimal:10.3
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 2
}

need_value() {
  if [ "$2" -lt 2 ]; then
    die "option $1 needs a value (see --help)"
  fi
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      -h|--help) usage; exit 0 ;;
      --pull) DO_PULL="yes"; shift ;;
      --ubi9) USE_UBI9="yes"; shift ;;
      --save) need_value "$1" "$#"; SAVE_DIR="$2"; shift 2 ;;
      *) die "unknown argument: $1 (see --help)" ;;
    esac
  done
  if [ -n "${SAVE_DIR}" ] && [ "${DO_PULL}" != "yes" ]; then
    die "--save needs --pull"
  fi
}

check_podman() {
  command -v podman >/dev/null 2>&1 || die "podman not found in PATH (see M03 / LAB-04-01 Step 1)"
  if ! podman info >/dev/null 2>&1; then
    die "podman is installed but not reachable; on macOS/Windows run: podman machine start"
  fi
  if [ "$(id -u)" -eq 0 ]; then
    echo "WARNING: running as root; rootless kind will not see images pulled into root's storage." >&2
  fi
}

# Heuristic only: x86-64-v3 implies AVX2. Absence of the avx2 flag on Linux
# x86_64 means UBI 10 images will not start (README "eski x86 islemciler").
check_cpu_level() {
  if [ "${USE_UBI9}" = "yes" ]; then
    return 0
  fi
  if [ "$(uname -s)" = "Linux" ] && [ "$(uname -m)" = "x86_64" ] && [ -r /proc/cpuinfo ]; then
    if ! grep -qw avx2 /proc/cpuinfo; then
      echo "WARNING: CPU flag avx2 not found; UBI 10 images need x86-64-v3. Consider --ubi9." >&2
    fi
  fi
}

lab_images() {
  echo "${AGNHOST_IMAGE}"
  echo "${AGNHOST_PREV_IMAGE}"
  if [ "${USE_UBI9}" = "yes" ]; then
    echo "${HTTPD_UBI9}"
    echo "${MINIMAL_UBI9}"
  else
    echo "${HTTPD_UBI10}"
    echo "${MINIMAL_UBI10}"
  fi
}

human_size() {
  awk -v b="$1" 'BEGIN { printf "%.1f MiB", b / 1048576 }'
}

pull_one() {
  local ref="$1"
  if podman image exists "${ref}"; then
    echo "skip  ${ref} (already present)"
    return 0
  fi
  echo "pull  ${ref}"
  # Pull by reference exactly as listed; the kind node image is pulled by
  # digest only, which pins the exact image and avoids tag+digest parsing
  # differences between podman versions.
  podman pull "${ref}"
}

show_one() {
  local ref="$1" label="$2" bytes
  if podman image exists "${ref}"; then
    bytes="$(podman image inspect --format '{{.Size}}' "${ref}" 2>/dev/null || echo 0)"
    case "${bytes}" in ''|*[!0-9]*) bytes=0 ;; esac
    TOTAL_BYTES=$((TOTAL_BYTES + bytes))
    printf '%-9s %12s  %s%s\n' "present" "$(human_size "${bytes}")" "${ref}" "${label}"
  else
    MISSING=$((MISSING + 1))
    printf '%-9s %12s  %s%s\n' "missing" "-" "${ref}" "${label}"
  fi
}

archive_name() {
  # registry.k8s.io/e2e-test-images/agnhost:2.68.0 -> agnhost_2.68.0.tar
  local base="${1##*/}"
  echo "${base%%:*}_${base#*:}.tar"
}

save_lab_images() {
  local ref file
  mkdir -p "${SAVE_DIR}"
  while read -r ref; do
    [ -n "${ref}" ] || continue
    file="${SAVE_DIR}/$(archive_name "${ref}")"
    if [ -e "${file}" ]; then
      echo "skip  ${file} (exists)"
      continue
    fi
    echo "save  ${ref} -> ${file}"
    podman save --format docker-archive -o "${file}" "${ref}"
  done <<EOF
$(lab_images)
EOF
}

main() {
  local ref
  parse_args "$@"
  check_podman
  check_cpu_level

  if [ "${DO_PULL}" = "yes" ]; then
    pull_one "${KIND_NODE_IMAGE}"
    while read -r ref; do
      [ -n "${ref}" ] || continue
      pull_one "${ref}"
    done <<EOF
$(lab_images)
EOF
    if [ -n "${SAVE_DIR}" ]; then
      save_lab_images
    fi
    echo
  fi

  printf '%-9s %12s  %s\n' "STATUS" "SIZE" "IMAGE"
  show_one "${KIND_NODE_IMAGE}" "  (kindest/node ${KIND_NODE_TAG})"
  while read -r ref; do
    [ -n "${ref}" ] || continue
    show_one "${ref}" ""
  done <<EOF
$(lab_images)
EOF
  echo "total size of present images (uncompressed, as reported by podman): $(human_size "${TOTAL_BYTES}")"

  if [ "${MISSING}" -gt 0 ]; then
    if [ "${DO_PULL}" = "yes" ]; then
      echo "ERROR: ${MISSING} image(s) still missing after pull" >&2
      exit 1
    fi
    echo "${MISSING} image(s) missing; run with --pull to download them."
  fi
}

main "$@"
