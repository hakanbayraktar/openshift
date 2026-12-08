#!/usr/bin/env bash
#
# install-watch.sh - follow an OpenShift installer log safely during
# "openshift-install create cluster" or "destroy cluster" (LAB-17-06,
# LAB-17-08, LAB-17-09).
#
# Purpose:
#   Tails <dir>/.openshift_install.log (the detailed log the installer always
#   writes, independent of --log-level) and
#     - highlights level=error and level=fatal lines (and level=warning),
#     - NEVER prints a line that contains "password": at the end of a
#       successful installation the installer logs the kubeadmin password;
#       such lines are replaced by a fixed "[masked]" notice,
#     - masks AWS access key IDs (AKIA.../ASIA...) and 12-digit AWS account
#       IDs (last 4 digits kept) unless --show-account is given,
#     - with --phases, shows only the phase messages listed in LAB-17-06
#       step 5 plus warnings, errors and fatal lines.
#
# Usage:
#   install-watch.sh --dir INSTALL_DIR [options]
#   install-watch.sh --help
#
# READ-ONLY: the script only reads the log file. It never runs the installer,
# never calls a cloud API and never writes into the install directory. The
# only file it creates is a temporary FIFO in a private mktemp directory that
# is removed on exit.
#
# Masking is a safety net, not a guarantee: before sharing any output, read
# it again (README "Gizli bilgiler").
#
# Exit codes: 0 normal end (Ctrl-C while following also ends normally),
#             1 a level=fatal line was seen (only with --no-follow or
#               --until-done), 2 usage error or missing prerequisite.

set -euo pipefail

usage() {
  cat <<'EOF'
install-watch.sh - follow .openshift_install.log with secrets masked

Usage:
  install-watch.sh --dir INSTALL_DIR [options]

Required:
  --dir DIR         Install directory given to "openshift-install --dir".
                    The log may not exist yet; the script waits for it.

Options:
  --phases          Show only phase messages (local control plane, API wait,
                    bootstrap, cluster operators, install/uninstall complete)
                    and warning/error/fatal lines.
  --lines N         Lines of existing log to show first (default 20).
                    Use 0 to show only new lines.
  --from-start      Show the whole existing log first (same as a huge --lines).
  --no-follow       Print the existing log and exit (no tail -F).
  --until-done      Stop following after "Install complete!",
                    "Uninstallation complete!" or a level=fatal line.
  --no-color        Do not use ANSI colors (default: colors only on a TTY).
  --show-account    Do not mask 12-digit AWS account IDs.
  -h, --help        Show this help and exit.

Lines containing "password" are ALWAYS replaced by a [masked] notice.
Read-only: the script never writes into the install directory.
Exit codes: 0 normal end, 1 level=fatal seen (--no-follow/--until-done),
            2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'install-watch.sh --help' for usage." >&2
  exit 2
}

INSTALL_DIR=""
PHASES=0
SHOW_LINES=20
FOLLOW=1
UNTIL_DONE=0
COLOR=auto
SHOW_ACCOUNT=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --dir) [ "$#" -ge 2 ] || die_usage "--dir needs a directory"; INSTALL_DIR="$2"; shift 2 ;;
    --phases) PHASES=1; shift ;;
    --lines) [ "$#" -ge 2 ] || die_usage "--lines needs a number"; SHOW_LINES="$2"; shift 2 ;;
    --from-start) SHOW_LINES=all; shift ;;
    --no-follow) FOLLOW=0; shift ;;
    --until-done) UNTIL_DONE=1; shift ;;
    --no-color) COLOR=never; shift ;;
    --show-account) SHOW_ACCOUNT=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
[ -n "${INSTALL_DIR}" ] || die_usage "--dir is required"
[ -d "${INSTALL_DIR}" ] || die_usage "not a directory: ${INSTALL_DIR}"
case "${SHOW_LINES}" in
  all) ;;
  ''|*[!0-9]*) die_usage "--lines must be a whole number" ;;
esac
command -v tail >/dev/null 2>&1 || { echo "ERROR: tail not found" >&2; exit 2; }
command -v awk >/dev/null 2>&1 || { echo "ERROR: awk not found" >&2; exit 2; }

LOG="${INSTALL_DIR%/}/.openshift_install.log"

if [ "${COLOR}" = "auto" ]; then
  if [ -t 1 ] && [ "${TERM:-dumb}" != "dumb" ]; then COLOR=always; else COLOR=never; fi
fi
USE_COLOR=0
[ "${COLOR}" = "always" ] && USE_COLOR=1

# Phase messages: installer source (cmd/openshift-install/create.go,
# command/waitfor.go, destroy.go; release-4.22 and release-5.0). verify:
# exact wording on the version you install.
PHASE_RE='local control plane|Waiting up to|API v?[0-9.]+ up|Destroying the bootstrap|cluster operators|Install complete|Uninstallation complete|Time elapsed'

# filter - mask secrets, highlight levels, optionally keep only phases.
# Reads the log on stdin, writes to stdout, flushes after every line.
filter() {
  awk -v color="${USE_COLOR}" -v phases="${PHASES}" -v until_done="${UNTIL_DONE}" \
      -v show_account="${SHOW_ACCOUNT}" -v phase_re="${PHASE_RE}" '
    BEGIN {
      red = ""; yel = ""; grn = ""; rst = ""
      if (color == 1) { red = "\033[1;31m"; yel = "\033[33m"; grn = "\033[32m"; rst = "\033[0m" }
      d16 = ""; for (i = 0; i < 16; i++) d16 = d16 "[0-9A-Z]"
      key_re = "A[KS]IA" d16
      d12 = ""; for (i = 0; i < 12; i++) d12 = d12 "[0-9]"
      fatal = 0
    }
    # mask_account LINE - replace 12-digit runs that are not part of a longer
    # word or number (e.g. an instance ID) with ********NNNN.
    function mask_account(s,    out, pre, m, before, after) {
      out = ""
      while (match(s, d12)) {
        before = (RSTART > 1) ? substr(s, RSTART - 1, 1) : ""
        after = substr(s, RSTART + 12, 1)
        m = substr(s, RSTART, 12)
        pre = substr(s, 1, RSTART - 1)
        if (before ~ /[0-9A-Za-z]/ || after ~ /[0-9A-Za-z]/) {
          out = out pre m
        } else {
          out = out pre "********" substr(m, 9, 4)
        }
        s = substr(s, RSTART + 12)
      }
      return out s
    }
    {
      line = $0
      low = tolower(line)
      # 1. Never print a line that mentions a password (kubeadmin login line).
      if (index(low, "password") > 0) {
        print yel "[masked] a line containing a password was hidden (see auth/kubeadmin-password; never share it)" rst
        fflush()
        next
      }
      # 2. Private key material and access key IDs.
      if (line ~ /BEGIN [A-Z ]*PRIVATE KEY/) {
        print yel "[masked] a line containing private key material was hidden" rst
        fflush()
        next
      }
      gsub(key_re, "<AWS_ACCESS_KEY_ID>", line)
      if (show_account != 1) line = mask_account(line)

      is_fatal = (low ~ /level=fatal/)
      is_error = (low ~ /level=error/)
      is_warn  = (low ~ /level=warn/)
      is_done  = (line ~ /Install complete!|Uninstallation complete!/)
      if (is_fatal) fatal = 1

      if (phases == 1 && !(is_fatal || is_error || is_warn || line ~ phase_re)) {
        next
      }
      if (is_fatal || is_error) {
        print red ">> " line rst
      } else if (is_warn) {
        print yel line rst
      } else if (is_done) {
        print grn line rst
      } else {
        print line
      }
      fflush()
      if (until_done == 1 && (is_done || is_fatal)) exit
    }
    END { exit (fatal ? 3 : 0) }
  '
}

if [ "${SHOW_LINES}" = "all" ]; then
  TAIL_START="+1"
else
  TAIL_START="${SHOW_LINES}"
fi

if [ "${FOLLOW}" -eq 0 ]; then
  [ -r "${LOG}" ] || die_usage "cannot read ${LOG}"
  rc=0
  if [ "${SHOW_LINES}" = "all" ]; then
    filter < "${LOG}" || rc=$?
  else
    tail -n "${SHOW_LINES}" "${LOG}" | filter || rc=$?
  fi
  if [ "${rc}" -eq 3 ]; then
    echo "install-watch: a level=fatal line was found" >&2
    exit 1
  fi
  exit "${rc}"
fi

if [ ! -e "${LOG}" ]; then
  echo "install-watch: waiting for ${LOG} to appear (Ctrl-C to stop)" >&2
fi

# tail -F runs in the background and writes into a private FIFO, so the
# script can stop it when the filter exits (--until-done) or on Ctrl-C.
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/install-watch.XXXXXX")"
chmod 700 "${WORK_DIR}"
FIFO="${WORK_DIR}/log.fifo"
mkfifo "${FIFO}"
TAIL_PID=""
cleanup() {
  if [ -n "${TAIL_PID}" ]; then
    kill "${TAIL_PID}" 2>/dev/null || true
    wait "${TAIL_PID}" 2>/dev/null || true
  fi
  rm -rf "${WORK_DIR}"
}
trap cleanup EXIT
trap 'exit 0' INT TERM

tail -n "${TAIL_START}" -F "${LOG}" > "${FIFO}" 2>/dev/null &
TAIL_PID=$!

rc=0
filter < "${FIFO}" || rc=$?
if [ "${rc}" -eq 3 ]; then
  echo "install-watch: a level=fatal line was seen" >&2
  exit 1
fi
exit "${rc}"
