#!/usr/bin/env bash
#
# lib-m18.sh - shared helpers for the scripts/m18/*.sh checks.
#
# Sourced by the M18 scripts; not meant to be run directly. Provides:
#   - result counters and PASS/WARN/FAIL/INFO output
#   - a safe KEY=VALUE parser for cluster.env (the file is never sourced)
#   - small helpers used by several checks
#   - firewalld zone lookup (fw_zone_for, fw_accepts_all, fw_allows)
#
# Works with bash 3.2+ (no associative arrays, no mapfile).

# Guard against direct execution.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  echo "lib-m18.sh is a library; run one of the scripts/m18/*.sh checks instead." >&2
  exit 2
fi

M18_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
M18_REPO_ROOT="$(cd "${M18_LIB_DIR}/../.." && pwd)"
M18_COMMON_DIR="${M18_REPO_ROOT}/modules/M18-cluster-installation-bare-metal/labs/files/common"

M18_PASS=0
M18_WARN=0
M18_FAIL=0

# Colors only when stdout is a terminal.
if [ -t 1 ]; then
  M18_C_OK=$'\033[32m'; M18_C_WARN=$'\033[33m'; M18_C_FAIL=$'\033[31m'; M18_C_OFF=$'\033[0m'
else
  M18_C_OK=""; M18_C_WARN=""; M18_C_FAIL=""; M18_C_OFF=""
fi

pass() { M18_PASS=$((M18_PASS + 1)); printf '%sPASS%s  %s\n' "${M18_C_OK}" "${M18_C_OFF}" "$*"; }
warn() { M18_WARN=$((M18_WARN + 1)); printf '%sWARN%s  %s\n' "${M18_C_WARN}" "${M18_C_OFF}" "$*"; }
fail() { M18_FAIL=$((M18_FAIL + 1)); printf '%sFAIL%s  %s\n' "${M18_C_FAIL}" "${M18_C_OFF}" "$*"; }
info() { printf 'INFO  %s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }

# summary NAME - print the counters; return 0 when there is no FAIL.
summary() {
  printf '\n%s: %d passed, %d warnings, %d failed\n' "$1" "${M18_PASS}" "${M18_WARN}" "${M18_FAIL}"
  [ "${M18_FAIL}" -eq 0 ]
}

have() { command -v "$1" >/dev/null 2>&1; }

is_root() { [ "$(id -u)" -eq 0 ]; }

# resolve_env_file [PATH] - print the env file to use.
# Order: explicit path, $CLUSTER_ENV, common/cluster.env, common/cluster.env.example.
resolve_env_file() {
  local explicit="${1:-}"
  if [ -n "${explicit}" ]; then
    printf '%s\n' "${explicit}"
  elif [ -n "${CLUSTER_ENV:-}" ]; then
    printf '%s\n' "${CLUSTER_ENV}"
  elif [ -f "${M18_COMMON_DIR}/cluster.env" ]; then
    printf '%s\n' "${M18_COMMON_DIR}/cluster.env"
  else
    printf '%s\n' "${M18_COMMON_DIR}/cluster.env.example"
  fi
}

# Keys accepted from cluster.env. Anything else (PATH, IFS ...) is ignored.
M18_ENV_KEYS="CLUSTER_NAME BASE_DOMAIN MACHINE_NETWORK GATEWAY_IP UPSTREAM_DNS
HELPER_NAME HELPER_IP DNS_SERVER NTP_SERVER HTTP_PORT HTTP_BASE_URL
API_IP API_INT_IP APPS_IP MASTER_NAMES MASTER_IPS WORKER_NAMES WORKER_IPS
RENDEZVOUS_IP BOOTSTRAP_NAME BOOTSTRAP_IP SNO_CLUSTER_NAME SNO_NODE_NAME SNO_IP"
M18_ENV_KEYS="$(printf '%s' "${M18_ENV_KEYS}" | tr '\n' ' ')"

# load_env FILE - read KEY=VALUE lines into shell variables.
# Only the keys listed in M18_ENV_KEYS are accepted; one pair of
# surrounding quotes is stripped; nothing is evaluated.
load_env() {
  local file="$1" line key value
  if [ ! -r "${file}" ]; then
    echo "ERROR: cannot read env file: ${file}" >&2
    return 2
  fi
  while IFS= read -r line || [ -n "${line}" ]; do
    # Drop comments and blank lines.
    case "${line}" in
      ''|'#'*) continue ;;
    esac
    case "${line}" in
      *=*) ;;
      *) continue ;;
    esac
    key="${line%%=*}"
    value="${line#*=}"
    # Trim spaces around the key.
    key="$(printf '%s' "${key}" | tr -d '[:space:]')"
    case " ${M18_ENV_KEYS} " in
      *" ${key} "*) ;;
      *) echo "WARNING: ignoring unknown key in ${file}: ${key}" >&2; continue ;;
    esac
    # Strip one pair of surrounding quotes.
    case "${value}" in
      \"*\") value="${value#\"}"; value="${value%\"}" ;;
      \'*\') value="${value#\'}"; value="${value%\'}" ;;
    esac
    printf -v "${key}" '%s' "${value}"
  done < "${file}"
  case "${file}" in
    *.example) info "using example values from ${file} (copy it to cluster.env and adapt it)" ;;
    *) info "using values from ${file}" ;;
  esac
}

# require_vars VAR... - fail with exit 2 if a variable is empty.
require_vars() {
  local v missing=""
  for v in "$@"; do
    if [ -z "${!v:-}" ]; then
      missing="${missing} ${v}"
    fi
  done
  if [ -n "${missing}" ]; then
    echo "ERROR: missing values in the env file:${missing}" >&2
    exit 2
  fi
}

# nth_word INDEX WORDS... - print the INDEX-th (0-based) word.
nth_word() {
  local idx="$1"; shift
  local i=0 w
  for w in "$@"; do
    if [ "${i}" -eq "${idx}" ]; then
      printf '%s\n' "${w}"
      return 0
    fi
    i=$((i + 1))
  done
  return 1
}

# word_count WORDS... - print the number of words.
word_count() { printf '%s\n' "$#"; }

# ---- firewalld helpers (need root) ------------------------------------------
# The zone that filters traffic from the nodes to the helper is not always
# the default zone: a source binding (e.g. the machine network added to the
# "internal" zone) wins over the interface binding, and an interface can be
# bound to any zone. firewalld itself picks the zone in that order.

# fw_zone_for NETWORK LOCAL_IP - print the zone firewalld uses for traffic
# from NETWORK to LOCAL_IP: the zone of source NETWORK if bound, else the
# zone of the interface that carries LOCAL_IP, else the default zone.
fw_zone_for() {
  local net="$1" ip="$2" zone="" ifc=""
  if [ -n "${net}" ]; then
    zone="$(firewall-cmd --get-zone-of-source="${net}" 2>/dev/null || true)"
  fi
  if [ -z "${zone}" ] && [ -n "${ip}" ] && have ip; then
    ifc="$(ip -o -4 addr show 2>/dev/null | awk -v want="${ip}" '{split($4, a, "/"); if (a[1] == want) {print $2; exit}}')"
    if [ -n "${ifc}" ]; then
      zone="$(firewall-cmd --get-zone-of-interface="${ifc}" 2>/dev/null || true)"
    fi
  fi
  if [ -z "${zone}" ]; then
    zone="$(firewall-cmd --get-default-zone 2>/dev/null || true)"
  fi
  printf '%s\n' "${zone}"
}

# fw_accepts_all ZONE - succeed if ZONE really accepts all traffic to the
# host: target ACCEPT and no reject/drop rich rule. "trusted" qualifies; the
# "libvirt" zone does not: its target ACCEPT is for forwarded traffic and a
# low-priority rich rule (rule priority="32767" reject) blocks every service
# to the host that is not listed explicitly.
fw_accepts_all() {
  local zone="$1" target
  target="$(firewall-cmd --permanent --zone="${zone}" --get-target 2>/dev/null || true)"
  [ "${target}" = "ACCEPT" ] || return 1
  if firewall-cmd --zone="${zone}" --list-rich-rules 2>/dev/null | grep -Eqw 'reject|drop'; then
    return 1
  fi
  return 0
}

# fw_allows ZONE SERVICE PORT/PROTO - succeed if ZONE accepts all traffic
# (fw_accepts_all), lists SERVICE, lists PORT/PROTO, or has an accepting
# rich rule for PORT/PROTO (e.g. limited to the machine network). Reads the
# runtime configuration; the target is only available from the permanent one.
fw_allows() {
  local zone="$1" svc="$2" port="$3"
  fw_accepts_all "${zone}" && return 0
  if [ -n "${svc}" ] && firewall-cmd --zone="${zone}" --list-services 2>/dev/null | tr ' ' '\n' | grep -qx "${svc}"; then
    return 0
  fi
  if [ -n "${port}" ] && firewall-cmd --zone="${zone}" --list-ports 2>/dev/null | tr ' ' '\n' | grep -qx "${port}"; then
    return 0
  fi
  if [ -n "${port}" ] && firewall-cmd --zone="${zone}" --list-rich-rules 2>/dev/null \
       | grep -F "port port=\"${port%/*}\" protocol=\"${port#*/}\"" | grep -qw accept; then
    return 0
  fi
  return 1
}

# tcp_open HOST PORT TIMEOUT - succeed if a TCP connection can be opened.
# The single quotes are intended: $1/$2 expand in the child bash.
# shellcheck disable=SC2016
tcp_open() {
  local host="$1" port="$2" t="${3:-3}"
  if have timeout; then
    timeout "${t}" bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "${host}" "${port}" 2>/dev/null
  elif have nc; then
    nc -z -w "${t}" "${host}" "${port}" >/dev/null 2>&1
  else
    # No timeout available: an unreachable host can take minutes to fail.
    bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "${host}" "${port}" 2>/dev/null
  fi
}
