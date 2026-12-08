#!/usr/bin/env bash
#
# break-crc.sh - inject one reversible LAB-16-06 fault into OpenShift Local.
#
# Purpose:
#   Applies exactly one of the LAB-16-06 setup cards (appendix A) and records
#   everything restore-crc.sh needs to undo it precisely:
#     hosts   (card 2)  remove the crc.testing lines from /etc/hosts
#                       (needs sudo; owner, mode and SELinux label are kept)
#     daemon  (card 3)  stop crc-daemon.service, crc-http.socket, crc-vsock.socket
#                       (systemctl --user; only the units that were active)
#     version (card 4)  point ~/.local/bin/crc at another installed crc-X.Y.Z
#     random            one applicable fault from the list above, not shown
#   Scenario 1a, 5 and 6 are not injected: 1a needs no setup and 5 (clock) and
#   6 (expired certificate) are paper-only by design. This script never changes
#   the clock, SELinux or firewalld.
#
# Usage:
#   break-crc.sh FAULT                 show the plan only (read-only, default)
#   break-crc.sh FAULT --confirm       apply after typing "break" at the prompt
#   break-crc.sh version --to 2.64.0 --confirm
#   break-crc.sh --help
#   FAULT: hosts|2, daemon|3, version|4, random
#
# Undo:  restore-crc.sh --apply
#
# State: ${XDG_STATE_HOME:-~/.local/state}/m16-crc/ (directory 700, files 600):
#   fault.state       KEY=VALUE record (fault type, baseline, hashes, link targets)
#   hosts.orig        copy of /etc/hosts before the fault (hosts fault only)
#   hosts.removed     the removed lines (hosts fault only)
#   Reading this directory before the diagnosis spoils the challenge.
#
# Safety: one fault at a time; refuses when a fault is already recorded. It never
# deletes the crc VM, the disk or the bundle cache, never runs crc delete/cleanup/
# setup, and never reads or changes the pull secret file. Run as the normal user
# that owns ~/.crc (not root); sudo is used only for /etc/hosts.
#
# Requirements: Linux OpenShift Local host (RHEL 10 GCP VM of ENV-01 or local
# Linux) prepared with crc setup; a running instance for hosts and daemon; two
# installed crc-X.Y.Z programs in ~/.local/bin for version. Commands: crc,
# systemctl, sudo, sha256sum, getent, readlink, ln.
#
# Exit codes: 0 plan shown or fault applied, 1 error or refused,
#             2 usage error, 3 not supported.

set -euo pipefail

readonly STATE_DIR="${XDG_STATE_HOME:-${HOME}/.local/state}/m16-crc"
readonly STATE_FILE="${STATE_DIR}/fault.state"
readonly HOSTS_ORIG="${STATE_DIR}/hosts.orig"
readonly HOSTS_REMOVED="${STATE_DIR}/hosts.removed"
readonly HOSTS_FILE="/etc/hosts"
readonly BIN_DIR="${HOME}/.local/bin"
readonly CRC_LINK="${BIN_DIR}/crc"
readonly CRC_UNITS="crc-daemon.service crc-http.socket crc-vsock.socket"
readonly EXIT_UNSUPPORTED=3

TMP_FILE=""
cleanup() { if [ -n "${TMP_FILE}" ]; then rm -f "${TMP_FILE}"; fi; }
trap cleanup EXIT

usage() {
  cat <<'EOF'
break-crc.sh - inject one reversible LAB-16-06 fault into OpenShift Local

Usage:
  break-crc.sh FAULT [--to VERSION] [--confirm]
  break-crc.sh -h | --help

FAULT:
  hosts   | 2   Card 2: remove the crc.testing lines from /etc/hosts (sudo).
  daemon  | 3   Card 3: stop crc-daemon.service, crc-http.socket, crc-vsock.socket.
  version | 4   Card 4: point ~/.local/bin/crc at another installed crc-X.Y.Z.
  random        One applicable fault from the list above; the choice is not shown.

Options:
  --to VERSION  Target for the version fault, e.g. 2.64.0 (default: the only
                other ~/.local/bin/crc-X.Y.Z program).
  --confirm     Apply the fault. You are asked to type "break" first.
                Without --confirm only the plan is shown and nothing changes.
  -h, --help    Show this help and exit.

Undo with:  restore-crc.sh --apply
State is recorded in ~/.local/state/m16-crc/ (do not read it before you finish
the diagnosis). One fault at a time. Never touches the crc VM, its disk, the
bundle cache, the pull secret, the clock, SELinux or firewalld.
Exit codes: 0 plan shown or fault applied, 1 error or refused, 2 usage error,
3 not supported.
EOF
}

info() { printf '%s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
die_usage() {
  printf 'ERROR: %s\n' "$*" >&2
  echo "Run 'break-crc.sh --help' for usage." >&2
  exit 2
}
have() { command -v "$1" >/dev/null 2>&1; }

FAULT=""
TO_VERSION=""
CONFIRM=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --confirm) CONFIRM=1; shift ;;
    --to)
      [ "$#" -ge 2 ] || die_usage "--to needs a version, e.g. 2.64.0"
      TO_VERSION="$2"; shift 2 ;;
    hosts|2) [ -z "${FAULT}" ] || die_usage "only one FAULT allowed"; FAULT="hosts"; shift ;;
    daemon|3) [ -z "${FAULT}" ] || die_usage "only one FAULT allowed"; FAULT="daemon"; shift ;;
    version|4) [ -z "${FAULT}" ] || die_usage "only one FAULT allowed"; FAULT="version"; shift ;;
    random) [ -z "${FAULT}" ] || die_usage "only one FAULT allowed"; FAULT="random"; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
[ -n "${FAULT}" ] || die_usage "missing FAULT (hosts, daemon, version or random)"
if [ -n "${TO_VERSION}" ]; then
  case "${TO_VERSION}" in
    *[!0-9.]*|"") die_usage "--to must look like 2.64.0" ;;
  esac
  case "${FAULT}" in version|random) ;; *) die_usage "--to is only valid with the version fault" ;; esac
fi

# ---------------------------------------------------------------- preflight

[ "$(uname -s)" = "Linux" ] || { echo "NOT SUPPORTED: LAB-16-06 faults target a Linux OpenShift Local host." >&2; exit "${EXIT_UNSUPPORTED}"; }
[ "$(id -u)" -ne 0 ] || die "Do not run as root. Run as the user that owns ~/.crc; sudo is asked only for /etc/hosts."
for c in systemctl getent readlink ln awk grep; do
  have "${c}" || die "missing command: ${c}"
done
if have sha256sum; then
  sha() { sha256sum "$1" | awk '{print $1}'; }
else
  die "missing command: sha256sum (coreutils)"
fi

CRC=""
if [ -x "${CRC_LINK}" ]; then CRC="${CRC_LINK}"; elif have crc; then CRC="$(command -v crc)"; fi
[ -n "${CRC}" ] || die "crc not found (${CRC_LINK} or PATH)"

if [ -e "${STATE_FILE}" ]; then
  die "A fault is already recorded in ${STATE_FILE}. Revert it first: restore-crc.sh --apply"
fi

# run_t SECONDS CMD... - run with a timeout when the timeout command exists.
run_t() {
  local secs="$1"; shift
  if have timeout; then timeout "${secs}" "$@"; else "$@"; fi
}

# crc_version_line - "CRC version: X" line of the active crc program.
crc_version_line() {
  run_t 30 "${CRC}" version 2>/dev/null | grep -m1 '^CRC version' || true
}
# crc_status_field NAME - value of a "NAME: value" line of crc status.
crc_status_field() {
  run_t 90 "${CRC}" status 2>/dev/null | awk -F': *' -v k="$1" '$1==k {print $2; exit}' || true
}
user_bus_ok() { systemctl --user show-environment >/dev/null 2>&1; }

# ---------------------------------------------------------------- applicability

# Each check prints the reason when the fault cannot be applied.
can_hosts() {
  if ! grep -q 'crc\.testing' "${HOSTS_FILE}"; then
    echo "no crc.testing line in /etc/hosts (instance never started, or already broken)"; return 1
  fi
  have sudo || { echo "sudo not found"; return 1; }
  return 0
}

ACTIVE_UNITS=""
can_daemon() {
  local u
  user_bus_ok || { echo "systemctl --user has no user bus in this session"; return 1; }
  ACTIVE_UNITS=""
  for u in ${CRC_UNITS}; do
    if [ "$(systemctl --user is-active "${u}" 2>/dev/null || true)" = "active" ]; then
      ACTIVE_UNITS="${ACTIVE_UNITS}${ACTIVE_UNITS:+ }${u}"
    fi
  done
  [ -n "${ACTIVE_UNITS}" ] || { echo "none of ${CRC_UNITS} is active; nothing to stop"; return 1; }
  return 0
}

LINK_BEFORE=""
LINK_AFTER=""
can_version() {
  local cur_real f others="" n=0 want
  [ -L "${CRC_LINK}" ] || { echo "${CRC_LINK} is not a symlink (ENV-01 layout: crc -> crc-X.Y.Z); refusing to replace a regular file"; return 1; }
  LINK_BEFORE="$(readlink "${CRC_LINK}")"
  cur_real="$(readlink -f "${CRC_LINK}" 2>/dev/null || true)"
  if [ -z "${cur_real}" ] || [ ! -x "${cur_real}" ]; then
    echo "${CRC_LINK} points to a missing program (${LINK_BEFORE})"; return 1
  fi
  if [ -n "${TO_VERSION}" ]; then
    want="${BIN_DIR}/crc-${TO_VERSION}"
    [ -x "${want}" ] || { echo "${want} not found or not executable"; return 1; }
    [ "$(readlink -f "${want}")" != "${cur_real}" ] || { echo "crc already points to ${want}"; return 1; }
    LINK_AFTER="${want}"
    return 0
  fi
  for f in "${BIN_DIR}"/crc-*; do
    if [ ! -x "${f}" ] || [ -d "${f}" ]; then continue; fi
    case "${f##*/}" in crc-[0-9]*) ;; *) continue ;; esac
    [ "$(readlink -f "${f}")" = "${cur_real}" ] && continue
    others="${f}"; n=$((n + 1))
  done
  if [ "${n}" -eq 0 ]; then
    echo "no second crc-X.Y.Z program in ${BIN_DIR} (install one: ENV-01 vm/20-install-crc.sh --version 2.64.0 --yes)"; return 1
  fi
  if [ "${n}" -gt 1 ]; then
    echo "several other crc-X.Y.Z programs found; choose one with --to VERSION"; return 1
  fi
  LINK_AFTER="${others}"
  return 0
}

# ---------------------------------------------------------------- choose

if [ "${FAULT}" = "random" ]; then
  candidates=""
  for f in hosts daemon version; do
    if "can_${f}" >/dev/null 2>&1; then candidates="${candidates} ${f}"; fi
  done
  [ -n "${candidates}" ] || die "no fault is applicable on this host (run break-crc.sh hosts|daemon|version to see why)"
  if [ "${CONFIRM}" -eq 0 ]; then
    info "Plan: inject ONE random fault (the choice is not shown)."
    info "Applicable here: $(printf '%s' "${candidates}" | wc -w | tr -d ' ') fault(s)."
    info "Nothing was changed. Run again with --confirm to apply."
    exit 0
  fi
  read -r -a cand_list <<< "${candidates}"
  CHOSEN="${cand_list[$((RANDOM % ${#cand_list[@]}))]}"
  HIDDEN=1
else
  CHOSEN="${FAULT}"
  HIDDEN=0
  if ! reason="$("can_${CHOSEN}")"; then
    die "cannot apply the ${CHOSEN} fault: ${reason}"
  fi
fi
# Re-run the check in this shell so its variables are set for the chosen fault.
"can_${CHOSEN}" >/dev/null || die "the ${CHOSEN} fault is no longer applicable"

# ---------------------------------------------------------------- plan

if [ "${HIDDEN}" -eq 0 ]; then
  info "== Plan: ${CHOSEN} fault =="
  case "${CHOSEN}" in
    hosts)
      info "Remove these lines from /etc/hosts (sudo; a copy is kept in ${HOSTS_ORIG}):"
      grep -n 'crc\.testing' "${HOSTS_FILE}" | sed 's/^/  /' ;;
    daemon)
      info "Stop these active user units: ${ACTIVE_UNITS}" ;;
    version)
      info "Change ${CRC_LINK}: ${LINK_BEFORE} -> ${LINK_AFTER}"
      info "Active program now: $(crc_version_line)"
      info "Target program    : $("${LINK_AFTER}" version 2>/dev/null | grep -m1 '^CRC version' || echo '?')" ;;
  esac
  info "Undo with: restore-crc.sh --apply"
fi

if [ "${CONFIRM}" -eq 0 ]; then
  info "Nothing was changed. Run again with --confirm to apply."
  exit 0
fi

if [ ! -t 0 ] || [ ! -r /dev/tty ]; then
  die "Interactive confirmation required, but no terminal is attached. Nothing was changed."
fi
printf "This deliberately breaks OpenShift Local on THIS host (%s). Type 'break' to continue: " "$(hostname -s 2>/dev/null || hostname)" > /dev/tty
ANSWER=""
IFS= read -r ANSWER < /dev/tty || true
[ "${ANSWER}" = "break" ] || die "Not confirmed. Nothing was changed."

# ---------------------------------------------------------------- record + apply

umask 077
mkdir -p "${STATE_DIR}"
chmod 700 "${STATE_DIR}"

BASE_VERSION="$(crc_version_line)"
BASE_VM="$(crc_status_field 'CRC VM')"
BASE_OPENSHIFT="$(crc_status_field 'OpenShift')"

write_state() {
  # Values must not contain newlines; keys are read back by restore-crc.sh only.
  {
    echo "# break-crc.sh fault record - do not edit; revert with restore-crc.sh --apply"
    echo "FAULT=${CHOSEN}"
    echo "CREATED=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo "BASE_VERSION=${BASE_VERSION}"
    echo "BASE_VM=${BASE_VM}"
    echo "BASE_OPENSHIFT=${BASE_OPENSHIFT}"
    printf '%s\n' "$@"
  } > "${STATE_FILE}.tmp"
  mv -f "${STATE_FILE}.tmp" "${STATE_FILE}"
}

daemon_exe() {
  local pid
  pid="$(systemctl --user show -p MainPID --value crc-daemon.service 2>/dev/null || echo 0)"
  if [ -n "${pid}" ] && [ "${pid}" != "0" ]; then
    readlink -f "/proc/${pid}/exe" 2>/dev/null || true
  fi
}

case "${CHOSEN}" in
  hosts)
    sudo -v || die "sudo failed. Nothing was changed."
    cp "${HOSTS_FILE}" "${HOSTS_ORIG}"
    grep 'crc\.testing' "${HOSTS_FILE}" > "${HOSTS_REMOVED}"
    TMP_FILE="$(mktemp)"
    grep -v 'crc\.testing' "${HOSTS_FILE}" > "${TMP_FILE}" || true
    BEFORE_SHA="$(sha "${HOSTS_FILE}")"
    AFTER_SHA="$(sha "${TMP_FILE}")"
    # Record first, then change: restore-crc.sh can always find the copy.
    write_state "HOSTS_SHA_BEFORE=${BEFORE_SHA}" "HOSTS_SHA_AFTER=${AFTER_SHA}"
    # tee writes into the existing file: owner, mode and SELinux label stay.
    sudo tee "${HOSTS_FILE}" < "${TMP_FILE}" > /dev/null
    [ "$(sha "${HOSTS_FILE}")" = "${AFTER_SHA}" ] || die "/etc/hosts does not have the expected content; run restore-crc.sh --apply"
    ;;
  daemon)
    write_state "UNITS_ACTIVE=${ACTIVE_UNITS}"
    # shellcheck disable=SC2086
    systemctl --user stop ${ACTIVE_UNITS}
    ;;
  version)
    write_state "LINK_BEFORE=${LINK_BEFORE}" "LINK_AFTER=${LINK_AFTER}" "DAEMON_EXE_BEFORE=$(daemon_exe)"
    ln -sfn "${LINK_AFTER}" "${CRC_LINK}"
    [ "$(readlink "${CRC_LINK}")" = "${LINK_AFTER}" ] || die "symlink change failed; run restore-crc.sh --apply"
    ;;
esac
chmod 600 "${STATE_DIR}"/* 2>/dev/null || true

if [ "${HIDDEN}" -eq 1 ]; then
  info "DONE  one fault injected (hidden). Diagnose it layer by layer as in LAB-16-06."
else
  info "DONE  ${CHOSEN} fault injected."
fi
info "Do NOT run crc setup, crc delete or crc cleanup while diagnosing."
info "Undo when finished: restore-crc.sh --apply"
