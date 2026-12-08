#!/usr/bin/env bash
#
# broken-service.sh - helper for LAB-01-08 ("service does not start" challenge).
#
# Purpose:
#   Builds the healthy httpd state described in the lab runbook, introduces one
#   or two hidden faults for the student to diagnose, checks the fix against
#   the runbook and removes the lab files afterwards.
#
# Usage:
#   sudo bash broken-service.sh setup      build the healthy state, then run check
#   sudo bash broken-service.sh break      apply 1 random hidden fault (level 1)
#   sudo bash broken-service.sh break 2    apply 2 hidden faults of different types (level 2)
#   sudo bash broken-service.sh check      print OK/FAIL per runbook row; exit 0 only if all OK
#   sudo bash broken-service.sh reset      undo faults and remove the lab files
#   bash broken-service.sh --help
#
# Scope - the script touches nothing else:
#   - the httpd package (setup installs it when missing; nothing removes it)
#     and httpd.service (enable, start, stop, restart)
#   - /etc/httpd/conf.d/m01-lab.conf and the student's copy m01-lab.conf.yedek
#   - /var/www/html/index.html
#   - /var/log/httpd/
#   - /var/lib/m01-lab-08/ (state directory, root:root 755; state file 600)
#   - the transient unit m01-cache-helper.service started by this script
#   - temporary files from mktemp (removed on exit)
#
# Requirements: RHEL-family machine with systemd as PID 1 (RHEL 10/9 and
# compatible distributions). Not supported in containers (linux-lab) or on the
# Debian family. Run as root (sudo). Commands used: rpm, dnf, systemctl,
# systemd-run, ss, curl, httpd, stat, mktemp, cksum; python3 for one fault;
# getenforce, chcon, restorecon when SELinux is enabled.
#
# Exit codes: 0 success, 1 error or failed check, 2 usage error, 3 not supported.
#
# Note: reading the fault functions below before finishing the challenge spoils it.

set -euo pipefail

readonly STATE_DIR="/var/lib/m01-lab-08"
readonly STATE_FILE="${STATE_DIR}/state"
readonly MOVED_LOGS="${STATE_DIR}/httpd-logs"
readonly EMPTY_DIR="${STATE_DIR}/empty"
readonly CONF_FILE="/etc/httpd/conf.d/m01-lab.conf"
readonly CONF_COPY="/etc/httpd/conf.d/m01-lab.conf.yedek"
readonly MAIN_CONF="/etc/httpd/conf/httpd.conf"
readonly INDEX_FILE="/var/www/html/index.html"
readonly LOG_DIR="/var/log/httpd"
readonly HELPER_UNIT="m01-cache-helper.service"
readonly URL="http://localhost"
readonly PAGE_TEXT="M01 LAB-01-08 calisiyor"
readonly CONF_HEADER="# M01 LAB-01-08 lab configuration"
readonly CONF_CONTENT="${CONF_HEADER}
ServerName localhost
DirectoryIndex index.html"
readonly EXIT_UNSUPPORTED=3

TMP_FILE=""
cleanup() { if [ -n "${TMP_FILE}" ]; then rm -f "${TMP_FILE}"; fi; }
trap cleanup EXIT

usage() {
  cat <<'EOF'
broken-service.sh - helper for LAB-01-08 ("service does not start" challenge)

Usage (run as root, for example with sudo):
  sudo bash broken-service.sh setup     Build the healthy state from the lab runbook
                                        (installs httpd if missing), then run check.
  sudo bash broken-service.sh break     Apply 1 random hidden fault (level 1).
  sudo bash broken-service.sh break 2   Apply 2 hidden faults of different types (level 2).
  sudo bash broken-service.sh check     Print OK/FAIL for each runbook row.
                                        Exit code 0 only when every row is OK.
  sudo bash broken-service.sh reset     Undo any applied fault, stop the helper process,
                                        remove /etc/httpd/conf.d/m01-lab.conf,
                                        /var/www/html/index.html and /var/lib/m01-lab-08.
                                        The httpd package is NOT removed (see the lab cleanup).
  bash broken-service.sh -h | --help    Show this help.

Notes:
  - break never prints which fault it applied. Do not read /var/lib/m01-lab-08
    or the fault part of this script before you finish the challenge.
  - Supported: RHEL-family machines with systemd (RHEL 10, RHEL 9, compatible
    distributions). Not supported: containers such as linux-lab, Debian/Ubuntu.
  - Exit codes: 0 success, 1 error or failed check, 2 usage error, 3 not supported.
EOF
}

info() { printf '%s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
unsupported() { printf 'NOT SUPPORTED: %s\n' "$*" >&2; exit "${EXIT_UNSUPPORTED}"; }

# ---------------------------------------------------------------- preflight

preflight() {
  local os virt ids word rhel_family="no" debian_family="no" missing=() cmd

  os="$(uname -s)"
  [ "${os}" = "Linux" ] || unsupported "This lab runs only on a Linux lab machine (detected: ${os})."

  if [ -e /run/.containerenv ] || [ -e /.dockerenv ]; then
    unsupported "Running inside a container (for example linux-lab). LAB-01-08 needs a real RHEL-family machine with systemd."
  fi
  if command -v systemd-detect-virt >/dev/null 2>&1; then
    virt="$(systemd-detect-virt --container 2>/dev/null || true)"
    case "${virt}" in
      ""|none|wsl) ;;
      *) unsupported "Running inside a container (${virt}). LAB-01-08 needs a real RHEL-family machine with systemd." ;;
    esac
  fi
  if [ "$(cat /proc/1/comm 2>/dev/null || true)" != "systemd" ]; then
    unsupported "PID 1 is not systemd. LAB-01-08 needs a machine where systemd manages services."
  fi

  [ -r /etc/os-release ] || unsupported "Cannot read /etc/os-release; unknown distribution."
  # shellcheck disable=SC1091
  ids="$(. /etc/os-release && printf '%s %s' "${ID:-}" "${ID_LIKE:-}")"
  for word in ${ids}; do
    case "${word}" in
      rhel|centos|fedora|almalinux|rocky|ol) rhel_family="yes" ;;
      debian|ubuntu) debian_family="yes" ;;
    esac
  done
  if [ "${rhel_family}" != "yes" ]; then
    if [ "${debian_family}" = "yes" ]; then
      unsupported "Debian/Ubuntu family detected (apache2, /etc/apache2). This lab is written for the RHEL family (httpd, /etc/httpd)."
    fi
    unsupported "Unsupported distribution (${ids}). This lab is written for the RHEL family."
  fi

  [ "$(id -u)" -eq 0 ] || die "Run as root: sudo bash $0 ${CMD_NAME:-COMMAND}"

  for cmd in rpm systemctl systemd-run ss curl stat mktemp cksum awk grep sed cut sort; do
    command -v "${cmd}" >/dev/null 2>&1 || missing+=("${cmd}")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    die "Missing commands: ${missing[*]}. Install them first (sudo dnf install -y curl iproute), then re-run."
  fi
}

# ---------------------------------------------------------------- helpers

selinux_on() {
  command -v selinuxenabled >/dev/null 2>&1 && selinuxenabled
}

selinux_enforcing() {
  command -v getenforce >/dev/null 2>&1 && [ "$(getenforce 2>/dev/null || true)" = "Enforcing" ]
}

relabel() {
  # Restore the default SELinux context (no-op when SELinux is disabled).
  if selinux_on && command -v restorecon >/dev/null 2>&1; then
    restorecon "$@" >/dev/null 2>&1 || true
  fi
}

first_line() {
  head -n 1 "$1" 2>/dev/null || true
}

# Write $2 (plus a trailing newline) to file $1 only when the content differs.
# Uses a temp file and cp so an existing target keeps its inode.
# Returns 0 when the file was written, 1 when it was already correct.
write_if_changed() {
  local path="$1" content="$2"
  TMP_FILE="$(mktemp)"
  printf '%s\n' "${content}" >"${TMP_FILE}"
  if [ -f "${path}" ] && [ "$(cksum <"${TMP_FILE}")" = "$(cksum <"${path}")" ]; then
    rm -f "${TMP_FILE}"
    TMP_FILE=""
    return 1
  fi
  cp "${TMP_FILE}" "${path}"
  rm -f "${TMP_FILE}"
  TMP_FILE=""
  return 0
}

# ---------------------------------------------------------------- state

ensure_state_dir() {
  if [ -L "${STATE_DIR}" ]; then
    die "${STATE_DIR} is a symbolic link; refusing to use it. Remove it and re-run."
  fi
  mkdir -p "${STATE_DIR}"
  chown root:root "${STATE_DIR}"
  # 755: the unprivileged helper user must be able to enter ${EMPTY_DIR}.
  chmod 755 "${STATE_DIR}"
}

state_get() {
  [ -f "${STATE_FILE}" ] || return 0
  { grep -E "^$1=" "${STATE_FILE}" || true; } | tail -n 1 | cut -d= -f2-
}

state_set() {
  local tmp
  tmp="$(mktemp "${STATE_DIR}/.state.XXXXXX")"
  if [ -f "${STATE_FILE}" ]; then
    { grep -v -E "^$1=" "${STATE_FILE}" || true; } >"${tmp}"
  fi
  printf '%s=%s\n' "$1" "$2" >>"${tmp}"
  chmod 600 "${tmp}"
  mv -f "${tmp}" "${STATE_FILE}"
}

# ---------------------------------------------------------------- port 80

# Process names listening on TCP port 80 (root sees all of them).
port80_procs() {
  { ss -Htlnp 'sport = :80' 2>/dev/null || true; } |
    { grep -o '"[^"]*",pid=' || true; } | cut -d'"' -f2 | sort -u
}

port80_has_addr() {
  { ss -Htln 'sport = :80' 2>/dev/null || true; } | awk '{print $4}' | grep -qx -F "$1"
}

# ---------------------------------------------------------------- checks

# Each check_* prints nothing and returns 0 (OK), 1 (FAIL) or 2 (SKIP).
# They run in an "if" context, so every step returns explicitly.

check_package() {
  rpm -q httpd >/dev/null 2>&1 || return 1
}

check_active() {
  systemctl is-active --quiet httpd.service || return 1
}

check_enabled() {
  systemctl is-enabled --quiet httpd.service 2>/dev/null || return 1
}

check_port() {
  [ "$(port80_procs)" = "httpd" ] || return 1
}

check_main_conf() {
  local flags
  [ -f "${MAIN_CONF}" ] || return 1
  rpm -qf "${MAIN_CONF}" >/dev/null 2>&1 || return 1
  flags="$({ rpm -Vf "${MAIN_CONF}" 2>/dev/null || true; } | awk -v f="${MAIN_CONF}" '$NF == f {print $1}')"
  case "${flags}" in
    *S*|*5*|missing*) return 1 ;;
  esac
  return 0
}

check_lab_conf() {
  [ -f "${CONF_FILE}" ] || return 1
  [ "$(cat "${CONF_FILE}" 2>/dev/null || true)" = "${CONF_CONTENT}" ] || return 1
}

check_syntax() {
  command -v httpd >/dev/null 2>&1 || return 1
  httpd -t >/dev/null 2>&1 || return 1
}

check_index() {
  local perms
  [ -f "${INDEX_FILE}" ] || return 1
  [ "$(cat "${INDEX_FILE}" 2>/dev/null || true)" = "${PAGE_TEXT}" ] || return 1
  perms="$(stat -c %A "${INDEX_FILE}" 2>/dev/null || true)"
  [ "${perms:7:1}" = "r" ] || return 1
}

check_logdir() {
  [ -d "${LOG_DIR}" ] || return 1
  [ ! -L "${LOG_DIR}" ] || return 1
}

check_label() {
  local ctx
  selinux_on || return 2
  [ -f "${CONF_FILE}" ] || return 1
  ctx="$(stat -c %C "${CONF_FILE}" 2>/dev/null || true)"
  [ "$(printf '%s' "${ctx}" | cut -d: -f3)" = "httpd_config_t" ] || return 1
}

check_http() {
  local body
  body="$(curl --noproxy '*' -s -m 5 "${URL}" 2>/dev/null || true)"
  [ "${body}" = "${PAGE_TEXT}" ] || return 1
}

CHECK_TOTAL=0

# $1: "verbose" or "quiet". Returns the number of failed rows (0 = all OK).
run_checks() {
  local mode="$1" failed=0 row fn name expect rc
  local rows=(
    "check_package|Package|httpd is installed (rpm -q httpd)"
    "check_active|Service active|systemctl is-active httpd -> active"
    "check_enabled|Service enabled|systemctl is-enabled httpd -> enabled"
    "check_port|Port 80|only httpd processes listen on TCP 80"
    "check_main_conf|Main configuration|${MAIN_CONF} is unchanged from the package"
    "check_lab_conf|Lab configuration|${CONF_FILE} has exactly the three lines from the lab"
    "check_syntax|Configuration test|httpd -t -> Syntax OK"
    "check_index|Content|${INDEX_FILE} contains '${PAGE_TEXT}' and is world-readable"
    "check_logdir|Log directory|${LOG_DIR} exists"
    "check_label|SELinux label|${CONF_FILE} has type httpd_config_t"
    "check_http|Health check|curl -s ${URL} returns '${PAGE_TEXT}'"
  )
  CHECK_TOTAL="${#rows[@]}"
  for row in "${rows[@]}"; do
    IFS='|' read -r fn name expect <<<"${row}"
    if "${fn}"; then rc=0; else rc=$?; fi
    case "${rc}" in
      0) [ "${mode}" = "verbose" ] && printf 'OK    %s\n' "${name}" ;;
      2) [ "${mode}" = "verbose" ] && printf 'SKIP  %s (SELinux is disabled)\n' "${name}" ;;
      *)
        failed=$((failed + 1))
        [ "${mode}" = "verbose" ] && printf 'FAIL  %s\n      expected: %s\n' "${name}" "${expect}"
        ;;
    esac
  done
  return "${failed}"
}

# ---------------------------------------------------------------- undo

helper_running() {
  case "$(systemctl is-active "${HELPER_UNIT}" 2>/dev/null || true)" in
    active|activating|reloading|deactivating) return 0 ;;
    *) return 1 ;;
  esac
}

stop_helper() {
  systemctl stop "${HELPER_UNIT}" >/dev/null 2>&1 || true
  systemctl reset-failed "${HELPER_UNIT}" >/dev/null 2>&1 || true
}

# Put the moved log directory back, or drop the old copy when the student
# already created a new ${LOG_DIR}. Prints what it did when $1 = "verbose".
restore_logs() {
  local mode="${1:-quiet}"
  if [ -d "${MOVED_LOGS}" ] && [ ! -e "${LOG_DIR}" ]; then
    mv "${MOVED_LOGS}" "${LOG_DIR}"
    relabel -R "${LOG_DIR}"
    if [ "${mode}" = "verbose" ]; then info "Moved the log directory back to ${LOG_DIR}."; fi
  elif [ -e "${MOVED_LOGS}" ]; then
    rm -rf -- "${MOVED_LOGS}"
    if [ "${mode}" = "verbose" ]; then info "Removed an old copy of the httpd logs from ${STATE_DIR}."; fi
  fi
}

# ---------------------------------------------------------------- faults
# Spoiler zone. Fault catalog: instructor/challenge-solutions.md, section 8.1.

pick_random() {
  local arr=("$@")
  printf '%s' "${arr[RANDOM % ${#arr[@]}]}"
}

python3_path() {
  command -v python3 2>/dev/null || true
}

apply_fault() {
  local py tries
  case "$1" in
    F1)
      TMP_FILE="$(mktemp "${STATE_DIR}/.conf.XXXXXX")"
      sed 's/^DirectoryIndex /DirectoryIndx /' "${CONF_FILE}" >"${TMP_FILE}" || return 1
      cp "${TMP_FILE}" "${CONF_FILE}" || return 1
      rm -f "${TMP_FILE}"
      TMP_FILE=""
      ;;
    F2)
      mv "${LOG_DIR}" "${MOVED_LOGS}" || return 1
      ;;
    F3)
      py="$(python3_path)"
      [ -n "${py}" ] || return 1
      mkdir -p "${EMPTY_DIR}" || return 1
      chown root:root "${EMPTY_DIR}" || return 1
      chmod 755 "${EMPTY_DIR}" || return 1
      # Unprivileged dynamic user, loopback only, serves an empty directory.
      systemd-run --quiet --unit="${HELPER_UNIT}" --description="Local cache helper" \
        -p Restart=always -p RestartSec=2 \
        -p DynamicUser=yes -p NoNewPrivileges=yes \
        -p AmbientCapabilities=CAP_NET_BIND_SERVICE \
        -p CapabilityBoundingSet=CAP_NET_BIND_SERVICE \
        "${py}" -m http.server 80 --bind 127.0.0.1 --directory "${EMPTY_DIR}" \
        >/dev/null 2>&1 || return 1
      tries=0
      while [ "${tries}" -lt 100 ]; do
        if port80_has_addr "127.0.0.1:80"; then return 0; fi
        sleep 0.1
        tries=$((tries + 1))
      done
      return 1
      ;;
    F4)
      # Same effect as preparing the file in a user's home directory and moving
      # it with mv. admin_home_t (/root) is not enough: httpd is denied even
      # getattr, so IncludeOptional silently skips the file and httpd starts.
      chcon -t user_home_t "${CONF_FILE}" || return 1
      ;;
    *) return 1 ;;
  esac
}

choose_faults() {
  # $1: level (1 or 2). Prints the fault codes on one line.
  local level="$1" pool=(F1 F2) combos=() py
  py="$(python3_path)"
  if [ -n "${py}" ]; then pool+=(F3); fi
  if [ "${level}" = "1" ]; then
    pick_random "${pool[@]}"
    return 0
  fi
  if [ -n "${py}" ]; then combos+=("F1 F3" "F2 F3"); fi
  if selinux_enforcing; then combos+=("F1 F4"); fi
  if [ "${#combos[@]}" -eq 0 ]; then combos=("F1 F2"); fi
  pick_random "${combos[@]}"
}

# ---------------------------------------------------------------- commands

cmd_setup() {
  local changed="no" previous procs
  [ "$#" -eq 0 ] || die "setup takes no arguments."
  preflight

  previous="$(state_get faults)"

  # Package
  if ! rpm -q httpd >/dev/null 2>&1; then
    info "Installing httpd (dnf install -y httpd)..."
    dnf install -y httpd ||
      die "dnf could not install httpd. Check repository access with: sudo dnf repolist (GCP PAYG image: RHUI repositories, no registration; BYOS or local VM: register with subscription-manager)."
  fi
  info "Package: $(rpm -q httpd)"

  # Leftovers of an earlier break
  if helper_running; then changed="yes"; fi
  stop_helper
  if [ -e "${MOVED_LOGS}" ]; then changed="yes"; fi
  restore_logs quiet
  if [ ! -d "${LOG_DIR}" ]; then
    [ ! -e "${LOG_DIR}" ] || die "${LOG_DIR} exists but is not a directory. Move it away, then re-run setup."
    mkdir -m 700 "${LOG_DIR}"
    relabel "${LOG_DIR}"
    changed="yes"
  fi
  info "Log directory: ${LOG_DIR} present."

  # Port 80 must be free or used only by httpd.
  procs="$(port80_procs)"
  if [ -n "${procs}" ] && [ "${procs}" != "httpd" ]; then
    die "TCP port 80 is in use by: $(printf '%s' "${procs}" | tr '\n' ' '). Stop it first (OpenShift Local: crc stop), then re-run setup."
  fi

  # Content
  if [ -e "${INDEX_FILE}" ]; then
    case "$(first_line "${INDEX_FILE}")" in
      "M01 "*) ;;
      *) die "${INDEX_FILE} exists with content from outside this course. Move it away (sudo mv ${INDEX_FILE} ${INDEX_FILE}.orig), then re-run setup." ;;
    esac
  fi
  if write_if_changed "${INDEX_FILE}" "${PAGE_TEXT}"; then changed="yes"; fi
  chmod 644 "${INDEX_FILE}"
  relabel "${INDEX_FILE}"
  info "Content: ${INDEX_FILE} ready."

  # Lab configuration
  if [ -e "${CONF_FILE}" ] && [ "$(first_line "${CONF_FILE}")" != "${CONF_HEADER}" ]; then
    die "${CONF_FILE} exists but was not created by this lab. Move it away, then re-run setup."
  fi
  if write_if_changed "${CONF_FILE}" "${CONF_CONTENT}"; then changed="yes"; fi
  chmod 644 "${CONF_FILE}"
  if selinux_on && ! check_label; then changed="yes"; fi
  relabel "${CONF_FILE}"
  info "Configuration: ${CONF_FILE} ready."

  # Service
  systemctl enable httpd.service >/dev/null 2>&1 || die "systemctl enable httpd failed."
  if [ "${changed}" = "yes" ] || ! systemctl is-active --quiet httpd.service; then
    systemctl restart httpd.service >/dev/null 2>&1 ||
      warn "httpd did not start. Look at: sudo journalctl -u httpd -n 30 --no-pager"
  fi
  info "Service: httpd enabled and started."

  # A new setup ends any earlier break.
  if [ -e "${STATE_DIR}" ] && [ ! -L "${STATE_DIR}" ]; then
    rm -rf -- "${STATE_DIR}"
  fi
  if [ -n "${previous}" ]; then
    info "Note: a previous break was active; setup restored the healthy state."
  fi

  info ""
  info "Running check:"
  if run_checks verbose; then
    info ""
    info "Setup complete. The service is healthy: curl -s ${URL}"
  else
    die "Setup finished but some checks failed (see above)."
  fi
}

cmd_break() {
  local level="1" previous faults f applied="yes"
  case "$#" in
    0) ;;
    1)
      case "$1" in
        1|2) level="$1" ;;
        -h|--help) usage; return 0 ;;
        *) printf 'ERROR: unknown argument for break: %s (use: break or break 2)\n' "$1" >&2; exit 2 ;;
      esac
      ;;
    *) printf 'ERROR: break takes at most one argument (1 or 2).\n' >&2; exit 2 ;;
  esac

  preflight

  previous="$(state_get faults)"
  if ! run_checks quiet; then
    if [ -n "${previous}" ]; then
      die "The previous break is not fixed yet. Fix it and run check, or run reset and then setup."
    fi
    die "The service is not in the expected healthy state. Run setup first (details: sudo bash $0 check)."
  fi

  # Healthy again: clear leftovers of an earlier, already fixed break.
  stop_helper
  if [ -e "${MOVED_LOGS}" ]; then rm -rf -- "${MOVED_LOGS}"; fi

  ensure_state_dir
  faults="$(choose_faults "${level}")"
  state_set faults "${faults}"
  state_set break_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  systemctl stop httpd.service >/dev/null 2>&1 || true
  for f in ${faults}; do
    if ! apply_fault "${f}" >/dev/null 2>&1; then applied="no"; fi
  done
  systemctl restart httpd.service >/dev/null 2>&1 || true

  if [ "${applied}" != "yes" ] || systemctl is-active --quiet httpd.service; then
    die "The break did not take effect as expected on this machine. Run reset, then setup, and tell your instructor."
  fi

  info ""
  info "The service has been broken (level ${level}). Clear the screen (clear) before you start."
  info "Start with: systemctl status httpd --no-pager"
  info "When you think it is fixed, verify with: sudo bash $0 check"
}

cmd_check() {
  local failed=0
  [ "$#" -eq 0 ] || die "check takes no arguments."
  preflight
  if run_checks verbose; then failed=0; else failed=$?; fi
  info ""
  if [ "${failed}" -eq 0 ]; then
    info "All ${CHECK_TOTAL} checks OK."
    return 0
  fi
  info "${failed} of ${CHECK_TOTAL} checks FAILED."
  return 1
}

cmd_reset() {
  [ "$#" -eq 0 ] || die "reset takes no arguments."
  preflight

  # 1. Faults that live outside the lab files.
  if helper_running; then
    stop_helper
    info "Stopped the helper unit started by break."
  else
    stop_helper
  fi
  restore_logs verbose

  # 2. Lab files (only when they carry the lab's content).
  if [ -e "${CONF_FILE}" ]; then
    if [ "$(first_line "${CONF_FILE}")" = "${CONF_HEADER}" ]; then
      rm -f -- "${CONF_FILE}"
      info "Removed ${CONF_FILE}."
    else
      warn "Kept ${CONF_FILE}: it was not created by this lab."
    fi
  fi
  if [ -e "${CONF_COPY}" ]; then
    if [ "$(first_line "${CONF_COPY}")" = "${CONF_HEADER}" ]; then
      rm -f -- "${CONF_COPY}"
      info "Removed ${CONF_COPY}."
    else
      warn "Kept ${CONF_COPY}: it does not look like a copy of the lab configuration."
    fi
  fi
  if [ -e "${INDEX_FILE}" ]; then
    if [ "$(cat "${INDEX_FILE}" 2>/dev/null || true)" = "${PAGE_TEXT}" ]; then
      rm -f -- "${INDEX_FILE}"
      info "Removed ${INDEX_FILE}."
    else
      warn "Kept ${INDEX_FILE}: its content is not the lab page."
    fi
  fi

  # 3. State directory.
  if [ -L "${STATE_DIR}" ]; then
    warn "Kept ${STATE_DIR}: it is a symbolic link, not this script's directory."
  elif [ -e "${STATE_DIR}" ]; then
    rm -rf -- "${STATE_DIR}"
    info "Removed ${STATE_DIR}."
  fi

  # 4. The package stays; report the service state.
  if rpm -q httpd >/dev/null 2>&1; then
    info "httpd package left installed (service: $(systemctl is-active httpd.service 2>/dev/null || true))."
    info "Finish with the lab cleanup: disable the service and remove the package."
  fi
  info "Reset complete."
}

main() {
  local cmd="${1:-}"
  if [ "$#" -gt 0 ]; then shift; fi
  CMD_NAME="${cmd}"
  case "${cmd}" in
    setup) cmd_setup "$@" ;;
    break) cmd_break "$@" ;;
    check) cmd_check "$@" ;;
    reset) cmd_reset "$@" ;;
    -h|--help|help) usage ;;
    "") usage; exit 2 ;;
    *) printf 'ERROR: unknown command: %s\n\n' "${cmd}" >&2; usage >&2; exit 2 ;;
  esac
}

CMD_NAME=""
main "$@"
