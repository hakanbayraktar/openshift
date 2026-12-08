#!/usr/bin/env bash
#
# site-challenge.sh - helper for LAB-02-05 ("site unreachable" challenge).
#
# Purpose:
#   Sets up a tiny web site served by "python3 -m http.server" and reachable
#   at http://shop.m02.test:8080/, introduces one or two hidden faults for the
#   student to diagnose, checks the fix against the lab runbook and restores
#   the machine afterwards.
#
# Usage:
#   site-challenge.sh setup                     build the healthy state, then run check
#   site-challenge.sh break [1|2]               apply 1 (default) or 2 random hidden faults
#   site-challenge.sh break --fault F2[,F3]     apply specific faults (instructor rehearsal)
#   site-challenge.sh check                     print OK/FAIL per runbook row; exit 0 only if all OK
#   site-challenge.sh status                    show setup/break state without revealing faults
#   site-challenge.sh reveal                    print the applied faults (ends the challenge)
#   site-challenge.sh reset [--yes]             undo everything this script and the lab created
#   site-challenge.sh --help
#
# Scope - the script touches nothing else:
#   - /etc/hosts lines ending with "# M02-LAB" (sudo; temp file + cp, no sed -i,
#     so the file keeps its inode, mode and SELinux label)
#   - ~/m02-site/, ~/m02-site.log, ~/m02-site.pid, ~/.m02-site-challenge.state
#   - /etc/hosts.m02.tmp (temp file used by the lab's manual commands)
#   - python3 http.server processes owned by the current user that serve ~/m02-site
#
# Requirements: Linux lab machine (RHEL 10, WSL2 or the linux-lab container),
# run as a normal user (the script calls sudo itself, only for /etc/hosts).
# Commands used: python3, curl, ss, pgrep, ps, getent, sudo (unless root).
#
# Note: reading the fault functions below before finishing the challenge spoils it.

set -euo pipefail

readonly SITE_HOST="shop.m02.test"
readonly PORT="8080"
readonly WRONG_PORT="8008"
readonly BIND_ADDR="127.0.0.1"
readonly WRONG_ADDR="127.0.0.2"
readonly UNROUTABLE_ADDR="192.0.2.10"   # RFC 5737 documentation range
readonly TAG="# M02-LAB"
readonly TAG_REGEX='# M02-LAB[[:space:]]*$'
readonly HOSTS_FILE="/etc/hosts"
readonly HOSTS_TMP="/etc/hosts.m02.tmp"
readonly HOSTS_LINE="${BIND_ADDR} ${SITE_HOST} ${TAG}"
readonly URL="http://${SITE_HOST}:${PORT}/"
readonly PAGE_TEXT="M02 Shop"
readonly PAGE_HTML="<h1>${PAGE_TEXT}</h1>"

if [ -z "${HOME:-}" ] || [ "${HOME}" = "/" ]; then
  echo "ERROR: HOME is not set to a user home directory." >&2
  exit 1
fi
readonly SITE_DIR="${HOME}/m02-site"
readonly INDEX_FILE="${SITE_DIR}/index.html"
readonly LOG_FILE="${HOME}/m02-site.log"
readonly PID_FILE="${HOME}/m02-site.pid"
readonly STATE_FILE="${HOME}/.m02-site-challenge.state"

readonly NAME_GROUP=(F2 F6 F7)
readonly SERVICE_GROUP=(F1 F3 F4 F5 F8)
readonly LEVEL1_POOL=(F1 F2 F3 F4 F5 F6)

TMP_FILE=""
cleanup() { if [ -n "${TMP_FILE}" ]; then rm -f "${TMP_FILE}"; fi; }
trap cleanup EXIT

usage() {
  cat <<'EOF'
site-challenge.sh - helper for LAB-02-05 ("site unreachable" challenge)

Usage:
  site-challenge.sh setup                   Build the healthy state from the lab runbook, then run check.
  site-challenge.sh break [1|2]             Apply 1 (default) or 2 random hidden faults.
                                            With 2, the faults are in different layers.
  site-challenge.sh break --fault CODE[,CODE]
                                            Apply specific faults (instructor rehearsal).
                                            Codes are listed in the instructor guide.
  site-challenge.sh check                   Print OK/FAIL for each runbook row.
                                            Exit code 0 only when every row is OK.
  site-challenge.sh status                  Show whether setup/break are active (no spoilers).
  site-challenge.sh reveal                  Print the applied fault codes (ends the challenge).
  site-challenge.sh reset [--yes]           Stop the lab server, remove "# M02-LAB" lines from
                                            /etc/hosts and delete ~/m02-site, ~/m02-site.log,
                                            ~/m02-site.pid and ~/.m02-site-challenge.state.
                                            --yes also deletes unexpected extra files in
                                            ~/m02-site without asking.
  site-challenge.sh -h | --help             Show this help.

Notes:
  - Run as your normal user, not with sudo. sudo is used only to edit /etc/hosts
    (setup, break, reset) and you may be asked for your password.
  - The script only touches the files and processes listed in the header comment.
EOF
}

info() { printf '%s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

is_root() { [ "$(id -u)" -eq 0 ]; }

run_root() {
  if is_root; then "$@"; else sudo "$@"; fi
}

# ---------------------------------------------------------------- preflight

preflight() {
  local os missing=() cmd
  os="$(uname -s)"
  [ "${os}" = "Linux" ] || die "This script must run on the Linux lab machine (detected: ${os})."

  if is_root && [ -n "${SUDO_USER:-}" ]; then
    die "Do not run this script with sudo. Run it as your normal user; it calls sudo itself for /etc/hosts."
  fi

  for cmd in python3 curl ss pgrep ps getent grep awk sed find mktemp cksum readlink stat; do
    command -v "${cmd}" >/dev/null 2>&1 || missing+=("${cmd}")
  done
  if ! is_root; then
    command -v sudo >/dev/null 2>&1 || missing+=("sudo")
  fi
  if [ "${#missing[@]}" -gt 0 ]; then
    die "Missing commands: ${missing[*]}. Install them first (on RHEL: sudo dnf install -y python3 curl iproute procps-ng), then re-run."
  fi
}

sudo_notice() {
  # $1: reason
  if ! is_root; then
    info "sudo: needed to $1; you may be asked for your password."
  fi
}

# ---------------------------------------------------------------- state file

state_get() {
  [ -f "${STATE_FILE}" ] || return 0
  { grep -E "^$1=" "${STATE_FILE}" || true; } | tail -n 1 | cut -d= -f2-
}

state_set() {
  local tmp
  tmp="$(mktemp "${STATE_FILE}.XXXXXX")"
  if [ -f "${STATE_FILE}" ]; then
    { grep -v -E "^$1=" "${STATE_FILE}" || true; } >"${tmp}"
  fi
  printf '%s=%s\n' "$1" "$2" >>"${tmp}"
  chmod 600 "${tmp}"
  mv -f "${tmp}" "${STATE_FILE}"
}

# ---------------------------------------------------------------- /etc/hosts

hosts_tagged_count() {
  { grep -c -E "${TAG_REGEX}" "${HOSTS_FILE}" || true; } | head -n 1
}

# Replace all "# M02-LAB" lines with one new tagged line ($1 = "ADDR NAME"),
# or only remove them when $1 is empty. Writes only when content changes.
hosts_set_tagged_line() {
  local new_line="$1" reason="$2"
  TMP_FILE="$(mktemp "${TMPDIR:-/tmp}/m02-hosts.XXXXXX")"
  { grep -v -E "${TAG_REGEX}" "${HOSTS_FILE}" || [ "$?" -eq 1 ]; } >"${TMP_FILE}"
  if [ -n "${new_line}" ]; then
    printf '%s %s\n' "${new_line}" "${TAG}" >>"${TMP_FILE}"
  fi
  if [ "$(cksum <"${TMP_FILE}")" != "$(cksum <"${HOSTS_FILE}")" ]; then
    if [ -n "${reason}" ]; then sudo_notice "${reason}"; fi
    run_root cp "${TMP_FILE}" "${HOSTS_FILE}"
  fi
  rm -f "${TMP_FILE}"
  TMP_FILE=""
}

# ---------------------------------------------------------------- processes

# PIDs of http.server processes owned by this user that serve ~/m02-site.
lab_server_pids() {
  local pid cmd cwd
  for pid in $(pgrep -u "$(id -u)" -f 'http[.]server' || true); do
    [ -r "/proc/${pid}/cmdline" ] || continue
    cmd="$(tr '\0' ' ' <"/proc/${pid}/cmdline" 2>/dev/null || true)"
    case "${cmd}" in
      *python*http.server*) ;;
      *) continue ;;
    esac
    cwd="$(readlink "/proc/${pid}/cwd" 2>/dev/null || true)"
    case "${cmd}" in
      *m02-site*) printf '%s\n' "${pid}" ;;
      *) if [ "${cwd}" = "${SITE_DIR}" ]; then printf '%s\n' "${pid}"; fi ;;
    esac
  done
}

is_lab_pid() {
  local p
  for p in $(lab_server_pids); do
    if [ "${p}" = "$1" ]; then return 0; fi
  done
  return 1
}

proc_stopped() {
  local st
  st="$(ps -o stat= -p "$1" 2>/dev/null || true)"
  case "${st}" in
    T*|*T*) return 0 ;;
    *) return 1 ;;
  esac
}

# Local addresses (ADDR:PORT) listening on a TCP port.
listen_addrs() {
  ss -Htln "sport = :$1" 2>/dev/null | awk '{print $4}' | sort -u
}

# PIDs listening on a TCP port (only visible for this user's processes unless root).
listen_pids() {
  ss -Htlnp "sport = :$1" 2>/dev/null | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -u || true
}

is_listening() {
  # $1: addr, $2: port
  local addrs
  addrs="$(listen_addrs "$2")"
  grep -qx -F "$1:$2" <<<"${addrs}"
}

stop_lab_servers() {
  local pids pid tries
  pids="$(lab_server_pids)"
  if [ -z "${pids}" ]; then
    rm -f "${PID_FILE}"
    return 0
  fi
  for pid in ${pids}; do
    # A stopped process (SIGSTOP) keeps SIGTERM pending; continue it first.
    kill -CONT "${pid}" 2>/dev/null || true
    kill -TERM "${pid}" 2>/dev/null || true
  done
  tries=0
  while [ "${tries}" -lt 30 ] && [ -n "$(lab_server_pids)" ]; do
    sleep 0.1
    tries=$((tries + 1))
  done
  for pid in $(lab_server_pids); do
    kill -KILL "${pid}" 2>/dev/null || true
  done
  rm -f "${PID_FILE}"
}

start_server() {
  # $1: port, $2: bind address
  local port="$1" addr="$2" pid tries
  nohup python3 -m http.server "${port}" --bind "${addr}" --directory "${SITE_DIR}" \
    >"${LOG_FILE}" 2>&1 </dev/null &
  pid=$!
  printf '%s\n' "${pid}" >"${PID_FILE}"
  tries=0
  while [ "${tries}" -lt 50 ]; do
    if is_listening "${addr}" "${port}"; then return 0; fi
    if ! kill -0 "${pid}" 2>/dev/null; then break; fi
    sleep 0.1
    tries=$((tries + 1))
  done
  warn "The web server did not start. Last lines of ${LOG_FILE}:"
  tail -n 5 "${LOG_FILE}" >&2 || true
  die "Could not start: python3 -m http.server ${port} --bind ${addr} --directory ${SITE_DIR}"
}

# ---------------------------------------------------------------- checks

# Each check_* prints nothing and returns 0 (OK) or 1 (FAIL).

check_name() {
  local count resolved
  count="$({ grep -c -x -F "${HOSTS_LINE}" "${HOSTS_FILE}" || true; } | head -n 1)"
  [ "${count}" = "1" ] || return 1
  [ "$(hosts_tagged_count)" = "1" ] || return 1
  # ahostsv4: compare against the IPv4 /etc/hosts line even when the resolver prefers IPv6.
  resolved="$(getent ahostsv4 "${SITE_HOST}" 2>/dev/null | awk 'NR==1 {print $1}' || true)"
  [ "${resolved}" = "${BIND_ADDR}" ]
}

check_content() {
  [ -f "${INDEX_FILE}" ] || return 1
  [ "$(stat -c %u "${INDEX_FILE}")" = "$(id -u)" ] || return 1
  [ -r "${INDEX_FILE}" ] || return 1
  grep -q -F "${PAGE_TEXT}" "${INDEX_FILE}"
}

check_service() {
  local addrs pids pid out
  addrs="$(listen_addrs "${PORT}")"
  [ "${addrs}" = "${BIND_ADDR}:${PORT}" ] || return 1
  pids="$(listen_pids "${PORT}")"
  [ -n "${pids}" ] || return 1
  for pid in ${pids}; do
    is_lab_pid "${pid}" || return 1
    if proc_stopped "${pid}"; then return 1; fi
    out="$(readlink "/proc/${pid}/fd/1" 2>/dev/null || true)"
    [ "${out}" = "${LOG_FILE}" ] || return 1
  done
  return 0
}

check_health() {
  local out code body
  out="$(curl --noproxy '*' -s -m 5 -w '\n%{http_code}' "${URL}" 2>/dev/null || true)"
  code="${out##*$'\n'}"
  body="${out%$'\n'*}"
  [ "${code}" = "200" ] || return 1
  case "${body}" in
    *"${PAGE_TEXT}"*) return 0 ;;
    *) return 1 ;;
  esac
}

# $1: "verbose" or "quiet". Returns number of failed rows (0 = all OK).
run_checks() {
  local mode="$1" failed=0 row fn name expect
  local rows=(
    "check_name|Name resolution|/etc/hosts has exactly one line: ${HOSTS_LINE}"
    "check_content|Content|${INDEX_FILE} exists, is owned and readable by you, contains '${PAGE_TEXT}'"
    "check_service|Service|python3 -m http.server ${PORT} --bind ${BIND_ADDR} --directory ~/m02-site is running, listens only on ${BIND_ADDR}:${PORT}, logs to ~/m02-site.log"
    "check_health|Health check|curl ${URL} returns 200 with the site page"
  )
  for row in "${rows[@]}"; do
    IFS='|' read -r fn name expect <<<"${row}"
    if "${fn}"; then
      [ "${mode}" = "verbose" ] && printf 'OK    %s\n' "${name}"
    else
      failed=$((failed + 1))
      [ "${mode}" = "verbose" ] && printf 'FAIL  %s\n      expected: %s\n' "${name}" "${expect}"
    fi
  done
  return "${failed}"
}

warn_extra_servers() {
  local pid lpids extra=()
  lpids="$(listen_pids "${PORT}")"
  for pid in $(lab_server_pids); do
    if ! grep -qx -F "${pid}" <<<"${lpids}"; then extra+=("${pid}"); fi
  done
  if [ "${#extra[@]}" -gt 0 ]; then
    warn "Other m02-site web server process(es) still running (PID ${extra[*]}). Stop the ones you no longer need (kill PID)."
  fi
}

# ---------------------------------------------------------------- faults

fault_desc() {
  case "$1" in
    F1) echo "web server process stopped" ;;
    F2) echo "/etc/hosts maps ${SITE_HOST} to ${WRONG_ADDR}" ;;
    F3) echo "read permission removed from index.html (chmod 000)" ;;
    F4) echo "web server running on wrong port ${WRONG_PORT}" ;;
    F5) echo "web server listening on wrong address ${WRONG_ADDR}" ;;
    F6) echo "/etc/hosts line for ${SITE_HOST} removed" ;;
    F7) echo "/etc/hosts maps ${SITE_HOST} to unroutable ${UNROUTABLE_ADDR}" ;;
    F8) echo "web server process frozen (SIGSTOP)" ;;
    *) echo "unknown" ;;
  esac
}

in_list() {
  local needle="$1" item
  shift
  for item in "$@"; do
    if [ "${item}" = "${needle}" ]; then return 0; fi
  done
  return 1
}

pick_random() {
  local arr=("$@")
  printf '%s' "${arr[RANDOM % ${#arr[@]}]}"
}

apply_fault() {
  local pid
  case "$1" in
    F1) stop_lab_servers ;;
    F2) hosts_set_tagged_line "${WRONG_ADDR} ${SITE_HOST}" "" ;;
    F3) chmod 000 "${INDEX_FILE}" ;;
    F4) stop_lab_servers; start_server "${WRONG_PORT}" "${BIND_ADDR}" ;;
    F5) stop_lab_servers; start_server "${PORT}" "${WRONG_ADDR}" ;;
    F6) hosts_set_tagged_line "" "" ;;
    F7) hosts_set_tagged_line "${UNROUTABLE_ADDR} ${SITE_HOST}" "" ;;
    F8)
      for pid in $(lab_server_pids); do kill -STOP "${pid}"; done ;;
    *) die "Unknown fault code: $1" ;;
  esac
}

# ---------------------------------------------------------------- commands

cmd_setup() {
  local pid pids leftover untagged keep_server="no"
  [ "$#" -eq 0 ] || die "setup takes no arguments."
  preflight

  if [ -n "$(state_get faults)" ]; then
    info "Note: a break was active; setup restores the healthy state and clears it."
  fi

  # Port 8080 must be free or used only by this lab's server.
  pids="$(listen_pids "${PORT}")"
  if [ -n "$(listen_addrs "${PORT}")" ]; then
    [ -n "${pids}" ] || die "Port ${PORT} is in use by a process of another user. Free it, then re-run setup."
    for pid in ${pids}; do
      is_lab_pid "${pid}" || die "Port ${PORT} is in use by another process (PID ${pid}). Free it, then re-run setup."
    done
  fi

  # Content
  if [ -e "${SITE_DIR}" ] && [ ! -d "${SITE_DIR}" ]; then
    die "${SITE_DIR} exists but is not a directory."
  fi
  mkdir -p "${SITE_DIR}"
  [ "$(stat -c %u "${SITE_DIR}")" = "$(id -u)" ] || die "${SITE_DIR} is not owned by you."
  chmod u+rwx "${SITE_DIR}"
  if [ -f "${INDEX_FILE}" ]; then chmod u+rw "${INDEX_FILE}"; fi
  if [ ! -f "${INDEX_FILE}" ] || [ "$(cat "${INDEX_FILE}")" != "${PAGE_HTML}" ]; then
    printf '%s\n' "${PAGE_HTML}" >"${INDEX_FILE}"
  fi
  chmod 644 "${INDEX_FILE}"
  info "Content: ${INDEX_FILE} ready."

  # Name resolution
  leftover="$(hosts_tagged_count)"
  if [ "${leftover}" != "0" ] && ! grep -q -x -F "${HOSTS_LINE}" "${HOSTS_FILE}"; then
    warn "Replacing ${leftover} leftover '${TAG}' line(s) in ${HOSTS_FILE} (from earlier labs or a previous break)."
  fi
  hosts_set_tagged_line "${BIND_ADDR} ${SITE_HOST}" "add '${HOSTS_LINE}' to ${HOSTS_FILE}"
  untagged="$(grep -v -E "${TAG_REGEX}" "${HOSTS_FILE}" || true)"
  if grep -q -w -F "${SITE_HOST}" <<<"${untagged}"; then
    warn "${HOSTS_FILE} has an untagged line for ${SITE_HOST}; this script does not touch it. Remove it by hand."
  fi
  info "Name resolution: ${HOSTS_FILE} has '${HOSTS_LINE}'."

  # Service: keep a healthy running server, otherwise (re)start it.
  if check_service; then keep_server="yes"; fi
  if [ "${keep_server}" = "no" ]; then
    stop_lab_servers
    start_server "${PORT}" "${BIND_ADDR}"
  fi
  info "Service: python3 -m http.server ${PORT} --bind ${BIND_ADDR} --directory ${SITE_DIR} (log: ${LOG_FILE})."

  state_set setup_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  state_set faults ""

  info ""
  info "Running check:"
  if run_checks verbose; then
    info ""
    info "Setup complete. The site is healthy: ${URL}"
  else
    die "Setup finished but some checks failed (see above)."
  fi
}

cmd_break() {
  local count="" fault_arg="" faults=() f a b
  while [ "$#" -gt 0 ]; do
    case "$1" in
      1|2) count="$1" ;;
      --fault) [ "$#" -ge 2 ] || die "--fault needs a value, e.g. --fault F2 or --fault F2,F3"; fault_arg="$2"; shift ;;
      --fault=*) fault_arg="${1#--fault=}" ;;
      -h|--help) usage; return 0 ;;
      *) die "Unknown argument for break: $1 (use: break [1|2] or break --fault CODE[,CODE])" ;;
    esac
    shift
  done

  preflight
  [ -n "$(state_get setup_at)" ] || die "Run setup first."
  if ! run_checks quiet; then
    die "The site is not healthy yet. Fix it (see check) or run setup before break."
  fi

  if [ -n "${fault_arg}" ]; then
    IFS=',' read -r -a faults <<<"${fault_arg}"
    if [ "${#faults[@]}" -lt 1 ] || [ "${#faults[@]}" -gt 2 ]; then
      die "--fault takes one or two codes."
    fi
    if [ -n "${count}" ] && [ "${count}" != "${#faults[@]}" ]; then
      die "break ${count} does not match the number of --fault codes (${#faults[@]})."
    fi
    for f in "${faults[@]}"; do
      case "${f}" in F[1-8]) ;; *) die "Unknown fault code: ${f} (valid: F1..F8)" ;; esac
      if [ "${f}" = "F3" ] && is_root; then
        die "F3 has no visible effect when the server runs as root."
      fi
    done
    if [ "${#faults[@]}" -eq 2 ]; then
      a="${faults[0]}"; b="${faults[1]}"
      if ! { in_list "${a}" "${NAME_GROUP[@]}" && in_list "${b}" "${SERVICE_GROUP[@]}"; } &&
         ! { in_list "${b}" "${NAME_GROUP[@]}" && in_list "${a}" "${SERVICE_GROUP[@]}"; }; then
        die "Two faults must come from different groups: one of ${NAME_GROUP[*]} and one of ${SERVICE_GROUP[*]}."
      fi
    fi
  else
    count="${count:-1}"
    local service_pool=() level1_pool=()
    for f in "${SERVICE_GROUP[@]}"; do
      if [ "${f}" = "F3" ] && is_root; then continue; fi
      service_pool+=("${f}")
    done
    for f in "${LEVEL1_POOL[@]}"; do
      if [ "${f}" = "F3" ] && is_root; then continue; fi
      level1_pool+=("${f}")
    done
    if [ "${count}" = "1" ]; then
      faults=("$(pick_random "${level1_pool[@]}")")
    else
      faults=("$(pick_random "${NAME_GROUP[@]}")" "$(pick_random "${service_pool[@]}")")
    fi
  fi

  # Ask for sudo up front on every break so the password prompt does not
  # reveal whether /etc/hosts is part of the fault.
  if ! is_root; then
    info "sudo: break may edit ${HOSTS_FILE}; credentials are requested every time so the prompt reveals nothing."
    sudo -v
  fi

  state_set faults "${faults[*]}"
  state_set break_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  for f in "${faults[@]}"; do
    apply_fault "${f}"
  done

  info ""
  if [ -n "${fault_arg}" ]; then
    info "Applied: ${faults[*]}"
  else
    info "${#faults[@]} hidden fault(s) applied. The site is now broken."
    info "Clear the screen (clear) so the output above does not distract you."
  fi
  info "Start with the health check:"
  info "  curl -s -o /dev/null -w '%{http_code}\\n' ${URL}"
  info "When you have fixed it, verify with: bash $0 check"
}

cmd_check() {
  local failed=0
  [ "$#" -eq 0 ] || die "check takes no arguments."
  preflight
  if run_checks verbose; then failed=0; else failed=$?; fi
  warn_extra_servers
  info ""
  if [ "${failed}" -eq 0 ]; then
    info "All 4 checks OK."
    return 0
  fi
  info "${failed} of 4 checks FAILED."
  return 1
}

cmd_status() {
  local setup_at faults n=0 f setup_txt="no" faults_txt site_txt="absent"
  preflight
  setup_at="$(state_get setup_at)"
  faults="$(state_get faults)"
  for f in ${faults}; do n=$((n + 1)); done
  if [ -n "${setup_at}" ]; then setup_txt="yes (${setup_at})"; fi
  faults_txt="${n}"
  if [ "${n}" -gt 0 ]; then faults_txt="${n} (since $(state_get break_at); codes hidden, see: reveal)"; fi
  if [ -d "${SITE_DIR}" ]; then site_txt="present"; fi
  info "Setup done      : ${setup_txt}"
  info "Faults applied  : ${faults_txt}"
  # The tagged line count would give away F6 while a break is active.
  if [ "${n}" -gt 0 ]; then
    info "Tagged hosts    : hidden while a break is active"
  else
    info "Tagged hosts    : $(hosts_tagged_count) line(s) ending with '${TAG}'"
  fi
  info "Site directory  : ${site_txt}"
  info "Run 'bash $0 check' to see whether the site is healthy."
}

cmd_reveal() {
  local faults f
  [ "$#" -eq 0 ] || die "reveal takes no arguments."
  preflight
  faults="$(state_get faults)"
  if [ -z "${faults}" ]; then
    info "No fault is recorded (no break since the last setup, or reset was run)."
    return 0
  fi
  info "Faults applied at $(state_get break_at):"
  for f in ${faults}; do
    printf '  %s  %s\n' "${f}" "$(fault_desc "${f}")"
  done
  info "Details: modules/M02-networking-fundamentals/instructor/challenge-solutions.md (section 6)."
}

cmd_reset() {
  local assume_yes="no" extra answer tagged
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --yes|-y) assume_yes="yes" ;;
      -h|--help) usage; return 0 ;;
      *) die "Unknown argument for reset: $1" ;;
    esac
    shift
  done
  preflight

  # 1. Web server processes (frozen ones are continued first).
  if [ -n "$(lab_server_pids)" ]; then
    stop_lab_servers
    info "Stopped the m02-site web server process(es)."
  else
    rm -f "${PID_FILE}"
    info "No m02-site web server running."
  fi

  # 2. /etc/hosts tagged lines and the lab's temp file.
  tagged="$(hosts_tagged_count)"
  if [ "${tagged}" != "0" ]; then
    hosts_set_tagged_line "" "remove ${tagged} '${TAG}' line(s) from ${HOSTS_FILE}"
    info "Removed ${tagged} '${TAG}' line(s) from ${HOSTS_FILE}."
  else
    info "No '${TAG}' lines in ${HOSTS_FILE}."
  fi
  if [ -e "${HOSTS_TMP}" ]; then
    sudo_notice "remove the leftover ${HOSTS_TMP}"
    run_root rm -f "${HOSTS_TMP}"
    info "Removed ${HOSTS_TMP}."
  fi

  # 3. Site directory (ask before deleting files this lab did not create).
  if [ -L "${SITE_DIR}" ]; then
    rm -f "${SITE_DIR}"
    info "Removed symlink ${SITE_DIR}."
  elif [ -d "${SITE_DIR}" ]; then
    extra="$(find "${SITE_DIR}" -mindepth 1 -maxdepth 1 ! -name index.html -print 2>/dev/null || true)"
    if [ -n "${extra}" ] && [ "${assume_yes}" != "yes" ]; then
      info "${SITE_DIR} contains files this lab did not create:"
      printf '%s\n' "${extra}" | sed 's/^/  /'
      if [ -t 0 ]; then
        read -r -p "Delete ${SITE_DIR} with these files? [y/N] " answer
      else
        answer="n"
      fi
      case "${answer}" in
        y|Y|yes|YES) ;;
        *) warn "Kept ${SITE_DIR}. Remove it by hand or re-run: bash $0 reset --yes"; extra="keep" ;;
      esac
    fi
    if [ "${extra}" != "keep" ]; then
      chmod -R u+rwX "${SITE_DIR}" 2>/dev/null || true
      rm -rf -- "${SITE_DIR}"
      info "Removed ${SITE_DIR}."
    fi
  fi

  # 4. Log, pid and state files.
  rm -f -- "${LOG_FILE}" "${PID_FILE}" "${STATE_FILE}"
  info "Removed ${LOG_FILE}, ${PID_FILE} and ${STATE_FILE} (if present)."

  # 5. Report anything still listening on the lab ports (not ours to stop).
  if [ -n "$(listen_addrs "${PORT}")" ] || [ -n "$(listen_addrs "${WRONG_PORT}")" ]; then
    warn "Something else still listens on port ${PORT} or ${WRONG_PORT}; it was not started from ~/m02-site, so it was left alone. Check: ss -tlnp | grep -E ':(${PORT}|${WRONG_PORT})\\b'"
  fi
  info "Reset complete."
}

main() {
  local cmd="${1:-}"
  if [ "$#" -gt 0 ]; then shift; fi
  case "${cmd}" in
    setup)  cmd_setup "$@" ;;
    break)  cmd_break "$@" ;;
    check)  cmd_check "$@" ;;
    status) cmd_status "$@" ;;
    reveal) cmd_reveal "$@" ;;
    reset)  cmd_reset "$@" ;;
    -h|--help|help) usage ;;
    "") usage; exit 2 ;;
    *) printf 'ERROR: unknown command: %s\n\n' "${cmd}" >&2; usage >&2; exit 2 ;;
  esac
}

main "$@"
