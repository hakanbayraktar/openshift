#!/usr/bin/env bash
#
# check-image.sh - run the LAB-03-08 checklist (K1-K6) against an image.
#
# Purpose:
#   Wraps the verification block of LAB-03-08 ("harden the image" challenge)
#   in one command. Every check uses the same command and the same pass
#   condition as the lab; the script only adds argument handling, a short
#   wait for the container to answer and cleanup of its own test container.
#
#   K1  image User is not empty, "root" or "0"
#   K2  container started with --user 23456:0 answers "/" with HTTP 200
#   K3  image size is less than half of the reference "bad" image
#   K4  no secret-looking strings in history, env or /app file names
#   K5  every "FROM" line of the Containerfile uses a numeric version tag
#   K6  /healthz starts with "ok" and the first line of "/" is "Merhaba"
#
# Usage:
#   check-image.sh [options] IMAGE
#   check-image.sh --help
#
# Side effects (the same as the lab block, nothing else):
#   - removes a container named m03-fix-random if it exists, starts its own
#     one with that name on the chosen host port and removes it on exit
#   - runs one short-lived "--rm" container to list /app
#   It never removes images, volumes or files.
#
# Requirements: podman (rootless is fine), curl. Works with bash 3.2+.
#
# Exit codes: 0 all checks passed, 1 at least one check failed,
#             2 usage error or missing prerequisite.

set -euo pipefail

readonly DEFAULT_BAD_IMAGE="localhost/m03-challenge:bad"
readonly DEFAULT_CONTAINERFILE="./Containerfile"
readonly DEFAULT_PORT="8080"
readonly DEFAULT_WAIT="10"
readonly CONTAINER_NAME="m03-fix-random"
readonly RANDOM_USER="23456:0"
# Same patterns as the lab block.
readonly HISTORY_SECRET_RE='password|parola|gizli|secret|api key'
readonly ENV_SECRET_RE='password|secret'
readonly FILE_SECRET_RE='gizli|notlar'
readonly PINNED_FROM_RE='^FROM [^ ]+:[0-9]+(\.[0-9]+)*( [Aa][Ss] [^ ]+)?$'

usage() {
  cat <<'EOF'
check-image.sh - run the LAB-03-08 checklist (K1-K6) against an image

Usage:
  check-image.sh [options] IMAGE

Arguments:
  IMAGE                    Image to check, e.g. localhost/m03-challenge:fixed

Options:
  --bad IMAGE              Reference image for K3 (size must be < half of it).
                           Default: localhost/m03-challenge:bad
  --containerfile PATH     Containerfile read by K5. Default: ./Containerfile
                           (run the script from ~/m03/challenge, as in the lab)
  --port PORT              Host port published for K2/K6. Default: 8080
                           (use a per-student port on a shared machine)
  --wait SECONDS           How long to wait for the test container to answer.
                           Default: 10
  -h, --help               Show this help and exit.

Checks (same commands and conditions as the LAB-03-08 verification block):
  K1  non-root user        image User is not empty, root, 0, 0:* or root:*
  K2  random UID           --user 23456:0 container answers / with HTTP 200
  K3  small image          size(IMAGE) < size(--bad IMAGE) / 2
  K4  no secrets           history, env and /app file names contain no
                           password/parola/gizli/secret/api key/notlar
  K5  pinned base image    every "FROM" line is NAME:1[.2...] [AS name]
  K6  application works    /healthz starts with "ok", / starts with "Merhaba"

Output: one "Kn PASS" or "Kn FAIL" line per check (the lab prints TAMAM/EKSIK),
then a summary line.

Side effects: removes an existing container named m03-fix-random, starts a
test container with that name and removes it on exit; runs one --rm container.
No images, volumes or files are removed.

Exit codes: 0 all checks passed, 1 at least one failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'check-image.sh --help' for usage." >&2
  exit 2
}

IMAGE=""
BAD_IMAGE="${DEFAULT_BAD_IMAGE}"
CONTAINERFILE="${DEFAULT_CONTAINERFILE}"
PORT="${DEFAULT_PORT}"
WAIT_SECONDS="${DEFAULT_WAIT}"

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --bad) [ "$#" -ge 2 ] || die_usage "--bad needs a value"; BAD_IMAGE="$2"; shift 2 ;;
    --containerfile) [ "$#" -ge 2 ] || die_usage "--containerfile needs a value"; CONTAINERFILE="$2"; shift 2 ;;
    --port) [ "$#" -ge 2 ] || die_usage "--port needs a value"; PORT="$2"; shift 2 ;;
    --wait) [ "$#" -ge 2 ] || die_usage "--wait needs a value"; WAIT_SECONDS="$2"; shift 2 ;;
    --) shift; break ;;
    -*) die_usage "unknown option: $1" ;;
    *)
      [ -z "${IMAGE}" ] || die_usage "only one IMAGE argument is allowed"
      IMAGE="$1"; shift ;;
  esac
done
if [ "$#" -gt 0 ]; then
  [ -z "${IMAGE}" ] || die_usage "only one IMAGE argument is allowed"
  IMAGE="$1"; shift
  [ "$#" -eq 0 ] || die_usage "only one IMAGE argument is allowed"
fi

[ -n "${IMAGE}" ] || die_usage "IMAGE is required"
case "${PORT}" in ''|*[!0-9]*) die_usage "--port must be a number" ;; esac
[ "${PORT}" -ge 1 ] && [ "${PORT}" -le 65535 ] || die_usage "--port must be 1-65535"
case "${WAIT_SECONDS}" in ''|*[!0-9]*) die_usage "--wait must be a whole number of seconds" ;; esac

for cmd in podman curl; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "ERROR: '${cmd}' not found in PATH. Install it or run the script on the lab machine." >&2
    exit 2
  fi
done

if ! podman image exists "${IMAGE}"; then
  echo "ERROR: image '${IMAGE}' not found locally (podman image exists failed)." >&2
  echo "       Build it first, e.g.: podman build -t localhost/m03-challenge:fixed ." >&2
  exit 2
fi

STARTED=0
remove_test_container() {
  if [ "${STARTED}" -eq 1 ]; then
    podman rm -f "${CONTAINER_NAME}" >/dev/null 2>&1 || true
  fi
}
trap remove_test_container EXIT

PASSED=0
FAILED=0
pass() { PASSED=$((PASSED + 1)); echo "$1 PASS${2:+ ($2)}"; }
fail() { FAILED=$((FAILED + 1)); echo "$1 FAIL${2:+ ($2)}"; }

# 127.0.0.1, not localhost: hello-web listens on IPv4 only, and with rootless
# pasta networking "localhost" (::1 first) gets an empty reply (curl exit 56).
BASE_URL="http://127.0.0.1:${PORT}"

echo "Checking image: ${IMAGE}"
echo "Reference (bad) image: ${BAD_IMAGE}"
echo "Containerfile: ${CONTAINERFILE}"
echo "Host port: ${PORT}"
echo

# K1 - non-root user
user_field=$(podman image inspect --format '{{.Config.User}}' "${IMAGE}")
case "${user_field}" in
  ""|root|0|0:*|root:*) fail K1 "User='${user_field}'" ;;
  *) pass K1 "User=${user_field}" ;;
esac

# K2 - works with a random UID in group 0
podman rm -f "${CONTAINER_NAME}" >/dev/null 2>&1 || true
STARTED=1
if ! podman run -d --name "${CONTAINER_NAME}" --user "${RANDOM_USER}" \
    -p "${PORT}:8080" "${IMAGE}" >/dev/null; then
  echo "WARN: could not start ${CONTAINER_NAME} (port ${PORT} in use?)" >&2
fi
# The lab waits a fixed 2 seconds; poll instead, up to WAIT_SECONDS.
code="000"
waited=0
while :; do
  code=$(curl -s -o /dev/null --max-time 5 -w '%{http_code}' "${BASE_URL}/" || true)
  if [ "${code}" != "000" ] || [ "${waited}" -ge "${WAIT_SECONDS}" ]; then
    break
  fi
  sleep 1
  waited=$((waited + 1))
done
if [ "${code}" = "200" ]; then
  pass K2
else
  fail K2 "HTTP ${code}; see: podman logs ${CONTAINER_NAME}"
fi

# K3 - image smaller than half of the reference image
if ! podman image exists "${BAD_IMAGE}"; then
  fail K3 "reference image '${BAD_IMAGE}' not found; build it as in LAB-03-08 Step 1"
else
  size_bad=$(podman image inspect --format '{{.Size}}' "${BAD_IMAGE}")
  size_fix=$(podman image inspect --format '{{.Size}}' "${IMAGE}")
  case "${size_bad}${size_fix}" in
    *[!0-9]*|'') fail K3 "could not read sizes (bad='${size_bad}' image='${size_fix}')" ;;
    *)
      if [ "${size_fix}" -lt $((size_bad / 2)) ]; then
        pass K3 "${size_fix} < ${size_bad}/2"
      else
        fail K3 "${size_fix} >= ${size_bad}/2"
      fi ;;
  esac
fi

# K4 - no secrets in history, env or /app
# grep -c prints 0 and exits 1 when nothing matches; "|| true" keeps the 0.
hist_hits=$(podman history --no-trunc --format '{{.CreatedBy}}' "${IMAGE}" \
  | grep -ciE "${HISTORY_SECRET_RE}" || true)
env_hits=$(podman image inspect --format '{{.Config.Env}}' "${IMAGE}" \
  | grep -ciE "${ENV_SECRET_RE}" || true)
file_hits=$(podman run --rm --user "${RANDOM_USER}" "${IMAGE}" ls -a /app \
  | grep -ciE "${FILE_SECRET_RE}" || true)
hist_hits=${hist_hits:-0}; env_hits=${env_hits:-0}; file_hits=${file_hits:-0}
if [ "${hist_hits}${env_hits}${file_hits}" = "000" ]; then
  pass K4
else
  fail K4 "history=${hist_hits} env=${env_hits} files=${file_hits}"
fi

# K5 - pinned base image tags
if [ ! -f "${CONTAINERFILE}" ]; then
  fail K5 "Containerfile not found: ${CONTAINERFILE}"
else
  from_lines=$(grep -E '^FROM ' "${CONTAINERFILE}" || true)
  if [ -z "${from_lines}" ]; then
    fail K5 "no 'FROM ' line found in ${CONTAINERFILE}"
  elif grep -vqE "${PINNED_FROM_RE}" <<<"${from_lines}"; then
    bad_line=$(grep -vE "${PINNED_FROM_RE}" <<<"${from_lines}" || true)
    fail K5 "not pinned: $(head -n 1 <<<"${bad_line}")"
  else
    pass K5
  fi
fi

# K6 - application works (uses the K2 container)
health=$(curl -s --max-time 5 "${BASE_URL}/healthz" || true)
page=$(curl -s --max-time 5 "${BASE_URL}/" || true)
first_line=$(head -n 1 <<<"${page}")
if grep -q '^ok' <<<"${health}" && case "${first_line}" in Merhaba*) true ;; *) false ;; esac; then
  pass K6
else
  fail K6 "healthz='$(head -n 1 <<<"${health}")' first line of /='${first_line}'"
fi

echo
echo "Result: ${PASSED} passed, ${FAILED} failed (of 6)."
echo "Bonus items (.containerignore, JSON-form CMD, no package manager) are not checked; see LAB-03-08."
if [ "${FAILED}" -eq 0 ]; then
  exit 0
fi
exit 1
