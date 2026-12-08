#!/usr/bin/env bash
#
# restore-crc.sh - revert the LAB-16-06 fault recorded by break-crc.sh and
# verify that OpenShift Local is back to its healthy baseline.
#
# Purpose:
#   Reads ${XDG_STATE_HOME:-~/.local/state}/m16-crc/fault.state and undoes
#   exactly what break-crc.sh changed:
#     hosts    /etc/hosts gets its original content back when it is unchanged
#              since the fault; if something else rewrote it meanwhile (for
#              example crc start), only the missing removed lines are appended.
#              Owner, mode and SELinux label are kept (sudo tee).
#     daemon   the user units that were active are started again
#              (sockets first, then crc-daemon.service).
#     version  ~/.local/bin/crc points to its original target again, but only
#              if it still points to the target break-crc.sh set.
#   Then verifies: crc version equals the baseline, api.crc.testing resolves to
#   127.0.0.1, the crc user units are active, crc status matches the baseline.
#   The record is removed once the change itself is undone.
#
# Usage:
#   restore-crc.sh                   read-only: health checks, says whether a
#                                    fault is recorded (without naming it)
#   restore-crc.sh --show            also name the recorded fault (spoiler)
#   restore-crc.sh --apply           revert the recorded fault, then verify
#   restore-crc.sh --apply --restart-vm
#                                    as --apply; if OpenShift is still not
#                                    Running afterwards, run crc stop + crc start
#                                    (keeps the instance and its data; ~25 min)
#   restore-crc.sh --help
#
# Safety: never runs crc delete, crc cleanup or crc setup; never touches the crc
# VM disk, the bundle cache or the pull secret. Run as the user that owns ~/.crc
# (not root); sudo is used only to write /etc/hosts. A manual card 2 backup
# (/etc/hosts.m16-backup) is reported but not used automatically.
#
# Exit codes: 0 reverted (or nothing to revert) and healthy, 1 a revert step or
#             a verification failed, 2 usage error, 3 not supported.

set -euo pipefail

readonly STATE_DIR="${XDG_STATE_HOME:-${HOME}/.local/state}/m16-crc"
readonly STATE_FILE="${STATE_DIR}/fault.state"
readonly HOSTS_ORIG="${STATE_DIR}/hosts.orig"
readonly HOSTS_REMOVED="${STATE_DIR}/hosts.removed"
readonly HOSTS_FILE="/etc/hosts"
readonly CRC_LINK="${HOME}/.local/bin/crc"
readonly CRC_UNITS="crc-daemon.service crc-http.socket crc-vsock.socket"
readonly EXIT_UNSUPPORTED=3

PASS_N=0
WARN_N=0
FAIL_N=0
if [ -t 1 ]; then
  C_OK=$'\033[32m'; C_WARN=$'\033[33m'; C_FAIL=$'\033[31m'; C_OFF=$'\033[0m'
else
  C_OK=""; C_WARN=""; C_FAIL=""; C_OFF=""
fi
pass() { PASS_N=$((PASS_N + 1)); printf '%sPASS%s  %s\n' "${C_OK}" "${C_OFF}" "$*"; }
warn() { WARN_N=$((WARN_N + 1)); printf '%sWARN%s  %s\n' "${C_WARN}" "${C_OFF}" "$*"; }
fail() { FAIL_N=$((FAIL_N + 1)); printf '%sFAIL%s  %s\n' "${C_FAIL}" "${C_OFF}" "$*"; }
info() { printf 'INFO  %s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
restore-crc.sh - revert the LAB-16-06 fault recorded by break-crc.sh and verify

Usage:
  restore-crc.sh [--show]                 Read-only health check; reports whether
                                          a fault is recorded (named with --show).
  restore-crc.sh --apply [--restart-vm]   Revert the recorded fault and verify.

Options:
  --apply        Undo exactly what break-crc.sh changed (hosts: /etc/hosts via
                 sudo; daemon: start the stopped user units; version: point
                 ~/.local/bin/crc back to its original target), then verify.
  --restart-vm   With --apply: if OpenShift is still not Running after the
                 revert, run "crc stop" and "crc start" (instance and data are
                 kept; takes about 25 minutes).
  --show         Name the recorded fault (spoils the challenge).
  -h, --help     Show this help and exit.

Never runs crc delete, crc cleanup or crc setup.
Exit codes: 0 healthy, 1 a revert step or check failed, 2 usage error,
3 not supported.
EOF
}
die_usage() {
  printf 'ERROR: %s\n' "$*" >&2
  echo "Run 'restore-crc.sh --help' for usage." >&2
  exit 2
}

APPLY=0
SHOW=0
RESTART_VM=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --apply) APPLY=1; shift ;;
    --show) SHOW=1; shift ;;
    --restart-vm) RESTART_VM=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
if [ "${RESTART_VM}" -eq 1 ] && [ "${APPLY}" -eq 0 ]; then
  die_usage "--restart-vm is only valid together with --apply"
fi

[ "$(uname -s)" = "Linux" ] || { echo "NOT SUPPORTED: LAB-16-06 targets a Linux OpenShift Local host." >&2; exit "${EXIT_UNSUPPORTED}"; }
[ "$(id -u)" -ne 0 ] || die "Do not run as root. Run as the user that owns ~/.crc; sudo is asked only for /etc/hosts."
have sha256sum || die "missing command: sha256sum (coreutils)"
sha() { sha256sum "$1" | awk '{print $1}'; }

run_t() {
  local secs="$1"; shift
  if have timeout; then timeout "${secs}" "$@"; else "$@"; fi
}

CRC=""
if [ -x "${CRC_LINK}" ]; then CRC="${CRC_LINK}"; elif have crc; then CRC="$(command -v crc)"; fi

crc_version_line() {
  [ -n "${CRC}" ] || return 0
  run_t 30 "${CRC}" version 2>/dev/null | grep -m1 '^CRC version' || true
}
crc_status_field() {
  [ -n "${CRC}" ] || return 0
  run_t 90 "${CRC}" status 2>/dev/null | awk -F': *' -v k="$1" '$1==k {print $2; exit}' || true
}
user_bus_ok() { systemctl --user show-environment >/dev/null 2>&1; }
daemon_exe() {
  local pid
  pid="$(systemctl --user show -p MainPID --value crc-daemon.service 2>/dev/null || echo 0)"
  if [ -n "${pid}" ] && [ "${pid}" != "0" ]; then
    readlink -f "/proc/${pid}/exe" 2>/dev/null || true
  fi
}

# ---------------------------------------------------------------- state

FAULT="" CREATED="" BASE_VERSION="" BASE_VM="" BASE_OPENSHIFT=""
HOSTS_SHA_BEFORE="" HOSTS_SHA_AFTER="" UNITS_ACTIVE=""
LINK_BEFORE="" LINK_AFTER="" DAEMON_EXE_BEFORE=""

# The record is parsed, never sourced; only known keys are accepted.
load_state() {
  local line key value
  while IFS= read -r line || [ -n "${line}" ]; do
    case "${line}" in ''|'#'*) continue ;; esac
    key="${line%%=*}"
    value="${line#*=}"
    case "${key}" in
      FAULT) FAULT="${value}" ;;
      CREATED) CREATED="${value}" ;;
      BASE_VERSION) BASE_VERSION="${value}" ;;
      BASE_VM) BASE_VM="${value}" ;;
      BASE_OPENSHIFT) BASE_OPENSHIFT="${value}" ;;
      HOSTS_SHA_BEFORE) HOSTS_SHA_BEFORE="${value}" ;;
      HOSTS_SHA_AFTER) HOSTS_SHA_AFTER="${value}" ;;
      UNITS_ACTIVE) UNITS_ACTIVE="${value}" ;;
      LINK_BEFORE) LINK_BEFORE="${value}" ;;
      LINK_AFTER) LINK_AFTER="${value}" ;;
      DAEMON_EXE_BEFORE) DAEMON_EXE_BEFORE="${value}" ;;
      *) : ;;
    esac
  done < "${STATE_FILE}"
  case "${FAULT}" in
    hosts|daemon|version) ;;
    *) die "unknown fault '${FAULT}' in ${STATE_FILE}; inspect it and remove it by hand" ;;
  esac
}

RECORDED=0
if [ -f "${STATE_FILE}" ]; then
  RECORDED=1
  load_state
fi

# ---------------------------------------------------------------- revert steps
# Each returns 0 when the change is undone (or was already undone).

revert_hosts() {
  local cur missing line
  cur="$(sha "${HOSTS_FILE}")"
  if [ -n "${HOSTS_SHA_BEFORE}" ] && [ "${cur}" = "${HOSTS_SHA_BEFORE}" ]; then
    pass "/etc/hosts already has its original content"
    return 0
  fi
  have sudo || { fail "sudo not found; cannot write /etc/hosts"; return 1; }
  if [ "${cur}" = "${HOSTS_SHA_AFTER}" ] && [ -f "${HOSTS_ORIG}" ]; then
    sudo tee "${HOSTS_FILE}" < "${HOSTS_ORIG}" > /dev/null || true
    if [ "$(sha "${HOSTS_FILE}")" = "${HOSTS_SHA_BEFORE}" ]; then
      pass "/etc/hosts restored to its original content"
      return 0
    fi
    fail "/etc/hosts content differs from the recorded original after the write"
    return 1
  fi
  # /etc/hosts changed after the fault: re-add only the lines that are missing.
  [ -f "${HOSTS_REMOVED}" ] || { fail "/etc/hosts changed since the fault and ${HOSTS_REMOVED} is missing; restore by hand"; return 1; }
  missing=""
  while IFS= read -r line || [ -n "${line}" ]; do
    [ -n "${line}" ] || continue
    grep -Fxq -- "${line}" "${HOSTS_FILE}" || missing="${missing}${line}
"
  done < "${HOSTS_REMOVED}"
  if [ -z "${missing}" ]; then
    pass "/etc/hosts changed since the fault but already contains every removed line (rewritten by crc?)"
    return 0
  fi
  info "/etc/hosts changed since the fault; appending only the missing lines:"
  printf '%s' "${missing}" | sed 's/^/      /'
  if ! printf '%s' "${missing}" | sudo tee -a "${HOSTS_FILE}" > /dev/null; then
    fail "could not append to /etc/hosts"
    return 1
  fi
  pass "missing crc.testing lines appended to /etc/hosts"
  return 0
}

revert_daemon() {
  local u ordered="" rc=0
  user_bus_ok || { fail "systemctl --user has no user bus in this session; log in as the crc user"; return 1; }
  # Sockets first, then the service (LAB-16-06 card 3 undo order).
  for u in crc-http.socket crc-vsock.socket crc-daemon.service; do
    case " ${UNITS_ACTIVE} " in *" ${u} "*) ordered="${ordered} ${u}" ;; esac
  done
  [ -n "${ordered}" ] || { fail "no unit list in the record"; return 1; }
  # shellcheck disable=SC2086
  systemctl --user start ${ordered} || rc=1
  for u in ${ordered}; do
    if [ "$(systemctl --user is-active "${u}" 2>/dev/null || true)" = "active" ]; then
      pass "${u}: active"
    else
      fail "${u}: not active (systemctl --user status ${u})"; rc=1
    fi
  done
  return "${rc}"
}

revert_version() {
  local cur link_before_path
  [ -L "${CRC_LINK}" ] || { fail "${CRC_LINK} is no longer a symlink; not touching it. Fix by hand: ln -sfn ${LINK_BEFORE} ${CRC_LINK}"; return 1; }
  case "${LINK_BEFORE}" in
    /*) link_before_path="${LINK_BEFORE}" ;;
    *) link_before_path="$(dirname "${CRC_LINK}")/${LINK_BEFORE}" ;;
  esac
  cur="$(readlink "${CRC_LINK}")"
  if [ "${cur}" = "${LINK_BEFORE}" ] || [ "$(readlink -f "${CRC_LINK}")" = "$(readlink -f "${link_before_path}" 2>/dev/null || echo none)" ]; then
    pass "${CRC_LINK} already points to ${cur}"
    return 0
  fi
  if [ "${cur}" != "${LINK_AFTER}" ]; then
    fail "${CRC_LINK} -> ${cur} was changed after the fault; not touching it. Original: ${LINK_BEFORE}"
    return 1
  fi
  [ -x "${link_before_path}" ] || { fail "original target ${LINK_BEFORE} is missing or not executable"; return 1; }
  ln -sfn "${LINK_BEFORE}" "${CRC_LINK}"
  pass "${CRC_LINK} -> ${LINK_BEFORE} restored"
  return 0
}

# ---------------------------------------------------------------- verify

verify() {
  local ver api u st vm os exe link_real
  section "Verification"
  ver="$(crc_version_line)"
  if [ -n "${BASE_VERSION}" ]; then
    if [ "${ver}" = "${BASE_VERSION}" ]; then pass "crc version matches the baseline (${ver})"
    else fail "crc version '${ver:-none}' differs from the baseline '${BASE_VERSION}'"; fi
  else
    info "${ver:-crc version unavailable}"
  fi

  api="$(getent hosts api.crc.testing 2>/dev/null | awk '{print $1; exit}' || true)"
  if [ "${api}" = "127.0.0.1" ]; then pass "getent hosts api.crc.testing -> 127.0.0.1"
  else fail "getent hosts api.crc.testing -> '${api:-no answer}'"; fi

  if user_bus_ok; then
    for u in ${CRC_UNITS}; do
      st="$(systemctl --user is-active "${u}" 2>/dev/null || true)"
      if [ "${st}" = "active" ]; then pass "${u}: active"
      elif [ "${u}" = "crc-daemon.service" ]; then warn "${u}: ${st:-unknown} (socket activated; may start on demand)"
      else fail "${u}: ${st:-unknown}"; fi
    done
  else
    warn "systemctl --user has no user bus in this session; unit checks skipped"
  fi

  if [ -n "${DAEMON_EXE_BEFORE}" ] && [ -n "${LINK_BEFORE}" ]; then
    exe="$(daemon_exe)"
    link_real="$(readlink -f "${CRC_LINK}" 2>/dev/null || true)"
    if [ -n "${exe}" ] && [ -n "${link_real}" ] && [ "${exe}" != "${link_real}" ]; then
      warn "crc daemon runs ${exe}, not ${link_real}. Restart it: systemctl --user restart crc-daemon.service (if OpenShift becomes Unreachable: crc stop; crc start)"
    fi
  fi

  vm="$(crc_status_field 'CRC VM')"
  os="$(crc_status_field 'OpenShift')"
  case "${BASE_OPENSHIFT}" in
    Running*|"")
      if [ "${vm}" = "Running" ] && [ "${os#Running}" != "${os}" ]; then
        pass "crc status: CRC VM Running, OpenShift ${os}"
      elif [ -z "${BASE_OPENSHIFT}" ] && [ "${vm}" != "Running" ]; then
        info "crc status: CRC VM ${vm:-?} (no baseline recorded)"
      else
        fail "crc status: CRC VM ${vm:-?}, OpenShift ${os:-?} (baseline: Running)"
        return 1
      fi ;;
    *)
      info "crc status: CRC VM ${vm:-?}, OpenShift ${os:-?} (baseline was: ${BASE_VM:-?} / ${BASE_OPENSHIFT})" ;;
  esac
  return 0
}

# ---------------------------------------------------------------- main

printf 'restore-crc.sh - %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
if [ -e /etc/hosts.m16-backup ]; then
  warn "/etc/hosts.m16-backup exists (manual card 2). Undo by hand: sudo cp -a /etc/hosts.m16-backup /etc/hosts && sudo rm -f /etc/hosts.m16-backup"
fi

if [ "${RECORDED}" -eq 1 ]; then
  if [ "${SHOW}" -eq 1 ] || [ "${APPLY}" -eq 1 ]; then
    info "recorded fault: ${FAULT} (created ${CREATED:-?})"
  else
    info "a break-crc.sh fault is recorded (created ${CREATED:-?}); use --show to name it, --apply to revert it"
  fi
else
  info "no break-crc.sh fault recorded"
fi

if [ "${APPLY}" -eq 1 ] && [ "${RECORDED}" -eq 1 ]; then
  section "Revert: ${FAULT}"
  if "revert_${FAULT}"; then
    rm -f "${STATE_FILE}" "${HOSTS_ORIG}" "${HOSTS_REMOVED}"
    rmdir "${STATE_DIR}" 2>/dev/null || true
    info "fault record removed"
  else
    info "fault record kept in ${STATE_FILE}; fix the reported problem and run --apply again"
  fi
  if [ "${FAULT}" = "version" ]; then
    info "If crc setup was run while the wrong version was active, run crc setup once more now (LAB-16-06 card 4)."
  fi
fi

PRE_VERIFY_FAIL="${FAIL_N}"
PRE_VERIFY_WARN="${WARN_N}"
PRE_VERIFY_PASS="${PASS_N}"
if ! verify && [ "${APPLY}" -eq 1 ]; then
  if [ "${RESTART_VM}" -eq 1 ] && [ -n "${CRC}" ]; then
    section "Restart (crc stop + crc start; instance and data are kept)"
    "${CRC}" stop || info "crc stop returned non-zero"
    if "${CRC}" start; then
      # Count only the verification after the restart.
      FAIL_N="${PRE_VERIFY_FAIL}"; WARN_N="${PRE_VERIFY_WARN}"; PASS_N="${PRE_VERIFY_PASS}"
      verify || true
    else
      fail "crc start failed; see ~/.crc/crc.log"
    fi
  else
    info "OpenShift is not Running yet. It may need a few minutes; otherwise: crc stop && crc start (or re-run with --apply --restart-vm)."
  fi
fi

printf '\nrestore-crc: %d passed, %d warnings, %d failed\n' "${PASS_N}" "${WARN_N}" "${FAIL_N}"
[ "${FAIL_N}" -eq 0 ]
