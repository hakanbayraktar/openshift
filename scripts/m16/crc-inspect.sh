#!/usr/bin/env bash
#
# crc-inspect.sh - read-only "X-ray" of an OpenShift Local (CRC) host
# (LAB-16-04, LAB-16-05; baseline for LAB-16-06).
#
# Purpose:
#   Collects the read-only inspections of LAB-16-04 and LAB-16-05 in one
#   report with PASS/WARN/FAIL/INFO lines:
#     1. host       OS, user, /dev/kvm, libvirt group, CPU/memory/disk, clock sync
#     2. crc        ~/.local/bin/crc link, installed crc-* programs, crc version,
#                   crc config view, pull secret file (path and mode only)
#     3. services   crc-daemon.service, crc-http.socket, crc-vsock.socket
#     4. libvirt    domain "crc", vCPU/memory vs crc config, disk, networks
#     5. files      ~/.crc layout, secret files (existence and mode only),
#                   bundle metadata (crc-bundle-info.json, selected fields)
#     6. names      /etc/hosts lines, getent vs dig, listeners 6443/443/80/2222,
#                   leftovers of LAB-16-06 (/etc/hosts.m16-backup, fault record)
#     7. cluster    crc status, /readyz, console HTTP code and, when oc is
#                   logged in: ClusterVersion, ClusterOperators, nodes,
#                   Infrastructure topology, etcd pods
#
# Usage:
#   crc-inspect.sh [--section NAME]... [--crc-kubeconfig] [--no-cluster]
#   crc-inspect.sh --help
#   Save a baseline:  crc-inspect.sh | tee ~/m16/lab-16-04/inspect-baseline.txt
#
# Read-only: never runs crc start/stop/setup/delete/cleanup, oc login, oc debug,
# oc rsh or any command that changes the host or the cluster. It never reads or
# prints the pull secret, the kubeadmin/developer passwords, the SSH private key or the
# contents of any kubeconfig; for those files only existence and mode are shown.
#
# Requirements: Linux host prepared with "crc setup" (RHEL 10 GCP VM of ENV-01
# or a local Linux machine). Run as the normal user that owns ~/.crc (not root).
# Optional commands (checks are skipped with INFO when missing): virsh, jq, dig,
# ss, curl, oc, timedatectl, timeout.
#
# Exit codes: 0 no FAIL (warnings allowed), 1 at least one FAIL,
#             2 usage error, 3 not supported (not Linux).

set -euo pipefail

readonly CRC_DIR="${HOME}/.crc"
readonly CRC_LINK="${HOME}/.local/bin/crc"
readonly MACHINE_DIR="${CRC_DIR}/machines/crc"
readonly STATE_FILE="${XDG_STATE_HOME:-${HOME}/.local/state}/m16-crc/fault.state"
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
indent() { sed 's/^/      /'; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'EOF'
crc-inspect.sh - read-only inspection of an OpenShift Local (CRC) host
                 (LAB-16-04, LAB-16-05; baseline for LAB-16-06)

Usage:
  crc-inspect.sh [options]

Options:
  --section NAME     Run only this section; repeatable. Names:
                     host, crc, services, libvirt, files, names, cluster.
                     Default: all sections.
  --no-cluster       Skip the cluster section (useful while the instance is
                     stopped; LAB-16-04 steps 1-2).
  --crc-kubeconfig   For the cluster section use ~/.crc/machines/crc/kubeconfig
                     (system:admin client certificate) instead of your current
                     oc login. The file is only passed to oc; it is never printed.
  -h, --help         Show this help and exit.

Save a baseline before LAB-16-06:
  crc-inspect.sh | tee ~/m16/lab-16-04/inspect-baseline.txt

Read-only: no crc start/stop/setup/delete/cleanup, no oc login/debug/rsh.
Secret files (pull secret, kubeadmin-password, developer-password, kubeconfig, id_ed25519) are
never read; only their existence and mode are reported.
Exit codes: 0 no FAIL (warnings allowed), 1 a check failed, 2 usage error,
3 not supported (not Linux).
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'crc-inspect.sh --help' for usage." >&2
  exit 2
}

SECTIONS=""
USE_CRC_KUBECONFIG=0
NO_CLUSTER=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --section)
      [ "$#" -ge 2 ] || die_usage "--section needs a name"
      case "$2" in
        host|crc|services|libvirt|files|names|cluster) SECTIONS="${SECTIONS} $2 " ;;
        *) die_usage "unknown section: $2" ;;
      esac
      shift 2 ;;
    --no-cluster) NO_CLUSTER=1; shift ;;
    --crc-kubeconfig) USE_CRC_KUBECONFIG=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done

want() {
  if [ "$1" = "cluster" ] && [ "${NO_CLUSTER}" -eq 1 ]; then
    return 1
  fi
  [ -z "${SECTIONS}" ] && return 0
  case "${SECTIONS}" in *" $1 "*) return 0 ;; esac
  return 1
}

if [ "$(uname -s)" != "Linux" ]; then
  echo "NOT SUPPORTED: crc-inspect.sh targets a Linux OpenShift Local host (libvirt driver). Detected: $(uname -s)." >&2
  exit "${EXIT_UNSUPPORTED}"
fi

# run_t SECONDS CMD... - run with a timeout when the timeout command exists.
run_t() {
  local secs="$1"; shift
  if have timeout; then
    timeout "${secs}" "$@"
  else
    "$@"
  fi
}

vsh() { virsh -c qemu:///system "$@"; }

# crc_bin - the crc program to use: PATH first, then ~/.local/bin/crc.
CRC=""
if have crc; then
  CRC="$(command -v crc)"
elif [ -x "${CRC_LINK}" ]; then
  CRC="${CRC_LINK}"
fi

# crc config view is read once; lines look like "- key   : value".
CRC_CONFIG_OUT=""
CRC_CONFIG_READ=0
crc_config_view() {
  if [ "${CRC_CONFIG_READ}" -eq 0 ] && [ -n "${CRC}" ]; then
    CRC_CONFIG_OUT="$(run_t 30 "${CRC}" config view 2>&1 || true)"
    CRC_CONFIG_READ=1
  fi
  printf '%s\n' "${CRC_CONFIG_OUT}"
}
# crc_config_get KEY - value from crc config view (empty when not set).
crc_config_get() {
  crc_config_view | awk -v k="$1" '
    /^- / {
      line = substr($0, 3); i = index(line, ":")
      if (i == 0) next
      key = substr(line, 1, i - 1); gsub(/[ \t]+$/, "", key)
      if (key != k) next
      val = substr(line, i + 1); gsub(/^[ \t]+|[ \t]+$/, "", val)
      print val; exit
    }'
}

# file_mode PATH - octal mode, e.g. 600.
file_mode() { stat -c '%a' "$1" 2>/dev/null || echo "?"; }

CRC_STATUS_OUT=""
crc_status_cached() {
  if [ -z "${CRC_STATUS_OUT}" ] && [ -n "${CRC}" ]; then
    CRC_STATUS_OUT="$(run_t 90 "${CRC}" status 2>&1 || true)"
  fi
  printf '%s\n' "${CRC_STATUS_OUT}"
}
status_field() {
  crc_status_cached | awk -F': *' -v k="$1" '$1==k {print $2; exit}'
}

# ------------------------------------------------------------------ 1 host
inspect_host() {
  local pretty mem_kib avail_kib cfg_mem free_h ntp in_libvirt
  section "1. Host"
  # shellcheck disable=SC1091
  pretty="$( (. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-unknown}") || echo unknown)"
  info "OS: ${pretty}; kernel $(uname -r); user $(id -un)"

  if [ "$(id -u)" -eq 0 ]; then
    fail "running as root; crc refuses to run as root. Run as the normal user that owns ~/.crc"
  else
    pass "running as a normal user ($(id -un))"
  fi

  if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    pass "/dev/kvm is readable and writable"
  elif [ -e /dev/kvm ]; then
    fail "/dev/kvm exists but is not accessible for $(id -un) (ls -l /dev/kvm; group kvm/libvirt)"
  else
    fail "/dev/kvm missing: no hardware/nested virtualization (ENV-01: nested virtualization on the VM)"
  fi

  case " $(id -nG) " in *" libvirt "*) in_libvirt=1 ;; *) in_libvirt=0 ;; esac
  if [ "${in_libvirt}" -eq 1 ]; then
    pass "user is in the libvirt group (this session)"
  else
    warn "user is not in the libvirt group in this session (id -nG); log out and in after crc setup"
  fi

  mem_kib="$(awk '/^MemTotal:/{print $2}' /proc/meminfo)"
  avail_kib="$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)"
  info "CPUs: $(nproc); memory total $((mem_kib / 1024)) MiB, available $((avail_kib / 1024)) MiB"
  cfg_mem="$(crc_config_get memory)"
  case "${cfg_mem}" in
    ''|*[!0-9]*) info "crc config memory not set (preset default applies)" ;;
    *)
      if [ "${cfg_mem}" -ge "$((mem_kib / 1024))" ]; then
        fail "crc config memory ${cfg_mem} MiB >= host memory $((mem_kib / 1024)) MiB (LAB-16-06 scenario 1b)"
      else
        info "crc config memory ${cfg_mem} MiB leaves $(( (mem_kib / 1024) - cfg_mem )) MiB for the host"
      fi ;;
  esac

  if [ -d "${CRC_DIR}" ]; then
    free_h="$(df -h --output=avail "${CRC_DIR}" 2>/dev/null | tail -1 | tr -d ' ')"
    info "free disk space on the ~/.crc file system: ${free_h:-?}"
  fi

  if have timedatectl; then
    ntp="$(timedatectl show -p NTPSynchronized --value 2>/dev/null || true)"
    if [ "${ntp}" = "yes" ]; then
      pass "system clock synchronized (timedatectl NTPSynchronized=yes)"
    else
      warn "system clock not synchronized (NTPSynchronized=${ntp:-unknown}); certificates may look invalid (LAB-16-06 scenario 5). Do not change the clock by hand"
    fi
    info "UTC now: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  else
    info "timedatectl not found; clock check skipped"
  fi
}

# ------------------------------------------------------------------ 2 crc
inspect_crc() {
  local target f psf ver
  section "2. crc program and configuration"
  if [ -L "${CRC_LINK}" ]; then
    target="$(readlink "${CRC_LINK}")"
    if [ -x "${CRC_LINK}" ]; then
      pass "${CRC_LINK} -> ${target}"
    else
      fail "${CRC_LINK} -> ${target} (target missing or not executable)"
    fi
  elif [ -x "${CRC_LINK}" ]; then
    info "${CRC_LINK} is a regular file (not the course symlink layout of ENV-01)"
  else
    warn "${CRC_LINK} not found"
  fi
  for f in "${HOME}"/.local/bin/crc-*; do
    [ -x "${f}" ] || continue
    ver="$("${f}" version 2>/dev/null | awk -F': *' '/^CRC version/{print $2; exit}' || true)"
    info "installed: ${f##*/} (CRC ${ver:-?})"
  done

  if [ -z "${CRC}" ]; then
    fail "crc not found in PATH or at ${CRC_LINK}"
    return 0
  fi
  info "crc in use: ${CRC}"
  if ver="$(run_t 30 "${CRC}" version 2>&1)"; then
    printf '%s\n' "${ver}" | grep -E '^(CRC|OpenShift|MicroShift|OKD)' | indent || true
  else
    fail "crc version failed:"
    printf '%s\n' "${ver}" | tail -3 | indent
  fi

  info "crc config view (pull-secret-file is a path, not the secret):"
  crc_config_view | indent

  psf="$(crc_config_get pull-secret-file)"
  if [ -z "${psf}" ]; then
    info "pull-secret-file not set (crc start asks for it; required for the openshift preset)"
  elif [ -f "${psf}" ]; then
    case "$(file_mode "${psf}")" in
      600|400) pass "pull secret file exists, mode $(file_mode "${psf}") (content not read)" ;;
      *) warn "pull secret file mode is $(file_mode "${psf}"); use chmod 600 \"${psf}\" (content not read)" ;;
    esac
  else
    fail "pull-secret-file points to a missing file: ${psf}"
  fi
}

# ------------------------------------------------------------------ 3 services
inspect_services() {
  local u state load
  section "3. crc user services"
  if ! systemctl --user show-environment >/dev/null 2>&1; then
    warn "systemctl --user is not available in this session (no user bus); log in over SSH as the crc user"
    return 0
  fi
  for u in ${CRC_UNITS}; do
    load="$(systemctl --user show -p LoadState --value "${u}" 2>/dev/null || echo unknown)"
    state="$(systemctl --user is-active "${u}" 2>/dev/null || true)"
    if [ "${load}" != "loaded" ]; then
      warn "${u}: LoadState=${load} (crc setup creates it)"
    elif [ "${state}" = "active" ]; then
      pass "${u}: active"
    elif [ "${u}" = "crc-daemon.service" ]; then
      # Socket activated: may be inactive until something connects (to be verified).
      warn "${u}: ${state:-unknown} (socket activated; may start on demand)"
    else
      fail "${u}: ${state:-unknown}"
    fi
  done
}

# ------------------------------------------------------------------ 4 libvirt
inspect_libvirt() {
  local dominfo state cpus maxmem_kib cfg_cpus cfg_mem disk
  section "4. libvirt"
  if ! have virsh; then
    info "virsh not found; libvirt section skipped (package name to be verified: libvirt-client)"
    return 0
  fi
  if ! vsh list --all >/dev/null 2>&1; then
    fail "cannot connect to qemu:///system (libvirt group? libvirtd/virtqemud running?)"
    return 0
  fi
  vsh list --all 2>/dev/null | indent
  if ! dominfo="$(vsh dominfo crc 2>/dev/null)"; then
    warn "no libvirt domain named crc (instance not created yet, or deleted)"
    return 0
  fi
  state="$(printf '%s\n' "${dominfo}" | awk -F': *' '/^State/{print $2}')"
  cpus="$(printf '%s\n' "${dominfo}" | awk -F': *' '/^CPU\(s\)/{print $2}')"
  maxmem_kib="$(printf '%s\n' "${dominfo}" | awk -F': *' '/^Max memory/{print $2}' | awk '{print $1}')"
  info "domain crc: state=${state:-?}, vCPU=${cpus:-?}, max memory=$(( ${maxmem_kib:-0} / 1024 )) MiB"
  cfg_cpus="$(crc_config_get cpus)"
  cfg_mem="$(crc_config_get memory)"
  if [ -n "${cfg_cpus}" ] && [ -n "${cpus}" ]; then
    if [ "${cfg_cpus}" = "${cpus}" ]; then pass "vCPU matches crc config cpus (${cpus})"
    else warn "vCPU ${cpus} != crc config cpus ${cfg_cpus} (config changes apply at the next crc start)"; fi
  fi
  if [ -n "${cfg_mem}" ] && [ -n "${maxmem_kib}" ]; then
    case "${cfg_mem}" in
      *[!0-9]*) : ;;
      *)
        case "${maxmem_kib}" in
          *[!0-9]*) : ;;
          *)
            if [ "${cfg_mem}" -eq "$((maxmem_kib / 1024))" ]; then pass "memory matches crc config memory (${cfg_mem} MiB)"
            else warn "memory $((maxmem_kib / 1024)) MiB != crc config memory ${cfg_mem} MiB (applies at the next crc start)"; fi ;;
        esac ;;
    esac
  fi
  disk="$(vsh domblklist crc 2>/dev/null | awk '$1 ~ /^[vsh]d[a-z]$/ {print $2; exit}')"
  info "disk: ${disk:-?}"
  info "libvirt networks:"
  vsh net-list --all 2>/dev/null | indent || true
}

# ------------------------------------------------------------------ 5 files
inspect_files() {
  local f b
  section "5. ~/.crc layout and bundles"
  if [ ! -d "${CRC_DIR}" ]; then
    fail "${CRC_DIR} not found (run crc setup first)"
    return 0
  fi
  find "${CRC_DIR}" -maxdepth 2 -printf '%M %10s  %p\n' 2>/dev/null | sort -k3 | indent || true

  for f in kubeconfig kubeadmin-password developer-password id_ed25519; do
    if [ -e "${MACHINE_DIR}/${f}" ]; then
      case "$(file_mode "${MACHINE_DIR}/${f}")" in
        600|400) pass "secret file ${MACHINE_DIR}/${f}: mode $(file_mode "${MACHINE_DIR}/${f}") (content not read)" ;;
        *) warn "secret file ${MACHINE_DIR}/${f}: mode $(file_mode "${MACHINE_DIR}/${f}"); expected 600 (content not read)" ;;
      esac
    else
      info "${MACHINE_DIR}/${f} not present (instance not created yet?)"
    fi
  done

  for b in "${CRC_DIR}"/cache/*/; do
    [ -f "${b}crc-bundle-info.json" ] || continue
    info "bundle: ${b}"
    if have jq; then
      # Same field selection as LAB-16-04 step 2; file name fields are not selected.
      jq -c '{name, type,
              installer: .buildInfo.openshiftInstallerVersion,
              openshiftVersion: .clusterInfo.openshiftVersion,
              clusterName: .clusterInfo.clusterName,
              baseDomain: .clusterInfo.baseDomain,
              appsDomain: .clusterInfo.appsDomain,
              nodes: [.nodes[]? | {hostname, internalIP}]}' "${b}crc-bundle-info.json" 2>&1 | indent || true
    else
      info "jq not found; bundle metadata skipped"
    fi
  done
}

# ------------------------------------------------------------------ 6 names
inspect_names() {
  local n api d
  section "6. Names, ports and LAB-16-06 leftovers"
  n="$(grep -c 'crc\.testing' /etc/hosts 2>/dev/null || true)"
  if [ "${n:-0}" -gt 0 ]; then
    pass "/etc/hosts has ${n} line(s) with crc.testing"
    grep -n 'crc\.testing' /etc/hosts | indent
  else
    fail "/etc/hosts has no crc.testing line (LAB-16-06 scenario 2 symptom)"
  fi

  api="$(getent hosts api.crc.testing 2>/dev/null | awk '{print $1; exit}' || true)"
  if [ "${api}" = "127.0.0.1" ]; then
    pass "getent hosts api.crc.testing -> 127.0.0.1"
  else
    fail "getent hosts api.crc.testing -> '${api:-no answer}' (expected 127.0.0.1 in user network mode)"
  fi
  info "getent console: $(getent hosts console-openshift-console.apps-crc.testing 2>/dev/null | awk '{print $1; exit}' || true)"

  if have dig; then
    d="$(dig +short +time=2 +tries=1 api.crc.testing 2>/dev/null || true)"
    if [ -z "${d}" ]; then
      pass "dig +short api.crc.testing is empty (expected: no DNS record; /etc/hosts is used)"
    else
      info "dig +short api.crc.testing -> ${d} (a DNS server answers for crc.testing)"
    fi
  else
    info "dig not found (bind-utils); DNS comparison skipped"
  fi

  if have ss; then
    info "listeners on 6443/443/80/2222 (process names only for your own processes):"
    ss -tlnp 2>/dev/null | grep -E ':(6443|443|80|2222)[[:space:]]' | indent || info "      none"
  fi

  if [ -e /etc/hosts.m16-backup ]; then
    warn "/etc/hosts.m16-backup still exists (LAB-16-06 card 2 undo step not finished)"
  else
    pass "no /etc/hosts.m16-backup left"
  fi
  if [ -f "${STATE_FILE}" ]; then
    warn "a LAB-16-06 fault is recorded (${STATE_FILE}); revert with: restore-crc.sh --apply"
  else
    pass "no break-crc.sh fault recorded"
  fi
}

# ------------------------------------------------------------------ 7 cluster
OC_BIN=""
OC_KUBECONFIG=""
# ocq ARGS... - read-only oc call with a request timeout.
ocq() {
  if [ -n "${OC_KUBECONFIG}" ]; then
    "${OC_BIN}" --kubeconfig="${OC_KUBECONFIG}" --request-timeout=20s "$@"
  else
    "${OC_BIN}" --request-timeout=20s "$@"
  fi
}

inspect_cluster() {
  local vm os ready code user out bad
  section "7. Cluster"
  if [ -z "${CRC}" ]; then
    fail "crc not found; cluster section skipped"
    return 0
  fi
  crc_status_cached | indent
  vm="$(status_field 'CRC VM')"
  os="$(status_field 'OpenShift')"
  case "${vm}" in
    Running) pass "CRC VM: Running" ;;
    "") fail "crc status gave no 'CRC VM' line (see output above)" ;;
    *) warn "CRC VM: ${vm} (start it with crc start for the cluster checks)" ;;
  esac
  case "${os}" in
    Running*) pass "OpenShift: ${os}" ;;
    "") : ;;
    *) fail "OpenShift: ${os}" ;;
  esac
  [ "${vm}" = "Running" ] || return 0

  if have curl; then
    ready="$(curl -sk --max-time 10 https://api.crc.testing:6443/readyz 2>/dev/null || true)"
    if [ "${ready}" = "ok" ]; then pass "GET https://api.crc.testing:6443/readyz -> ok"
    else fail "GET /readyz -> '${ready:-no answer}'"; fi
    code="$(curl -sk --max-time 10 -o /dev/null -w '%{http_code}' https://console-openshift-console.apps-crc.testing 2>/dev/null || true)"
    info "console https://console-openshift-console.apps-crc.testing -> HTTP ${code:-none}"
  fi

  if have oc; then
    OC_BIN="$(command -v oc)"
  elif [ -x "${CRC_DIR}/bin/oc/oc" ]; then
    OC_BIN="${CRC_DIR}/bin/oc/oc"
  fi
  if [ -z "${OC_BIN}" ]; then
    info "oc not found (eval \$(crc oc-env)); oc checks skipped"
    return 0
  fi
  if [ "${USE_CRC_KUBECONFIG}" -eq 1 ]; then
    if [ -r "${MACHINE_DIR}/kubeconfig" ]; then
      OC_KUBECONFIG="${MACHINE_DIR}/kubeconfig"
    else
      fail "--crc-kubeconfig given but ${MACHINE_DIR}/kubeconfig is not readable"
      return 0
    fi
  fi

  if ! user="$(ocq whoami 2>/dev/null)"; then
    info "oc is not logged in; oc checks skipped (log in as in LAB-16-04 step 5, or use --crc-kubeconfig)"
    return 0
  fi
  pass "oc whoami: ${user} on $(ocq whoami --show-server 2>/dev/null || echo '?')"

  if out="$(ocq get clusterversion 2>&1)"; then
    printf '%s\n' "${out}" | indent
    if [ "$(ocq get clusterversion version -o jsonpath='{.status.conditions[?(@.type=="Available")].status}' 2>/dev/null)" = "True" ]; then
      pass "ClusterVersion Available=True"
    else
      fail "ClusterVersion is not Available"
    fi
  else
    fail "oc get clusterversion failed (needs cluster-admin)"
  fi

  if ocq get clusteroperators 2>/dev/null | indent; then
    out="$(ocq get clusteroperators -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.conditions[?(@.type=="Available")].status}{" "}{.status.conditions[?(@.type=="Degraded")].status}{"\n"}{end}' 2>/dev/null || true)"
    if [ -z "${out}" ]; then
      warn "could not read ClusterOperators status"
    else
      bad="$(printf '%s\n' "${out}" | awk 'NF>0 && ($2!="True" || $3=="True") {print $1" (Available="$2", Degraded="$3")"}')"
      if [ -z "${bad}" ]; then
        pass "all $(printf '%s\n' "${out}" | grep -c . || true) ClusterOperators Available=True, Degraded not True"
      else
        warn "ClusterOperators not healthy:"
        printf '%s\n' "${bad}" | indent
      fi
    fi
  fi

  if out="$(ocq get nodes -o wide 2>/dev/null)"; then
    printf '%s\n' "${out}" | indent
    if printf '%s\n' "${out}" | awk 'NR>1 && $2 !~ /^Ready/ {f=1} END {exit !f}'; then
      fail "a node is not Ready"
    else
      pass "node(s) Ready"
    fi
  fi

  info "infrastructure: $(ocq get infrastructure cluster -o jsonpath='{"platform="}{.status.platformStatus.type}{" controlPlaneTopology="}{.status.controlPlaneTopology}{" infrastructureTopology="}{.status.infrastructureTopology}{" apiServerInternalURI="}{.status.apiServerInternalURI}' 2>/dev/null || echo '?')"
  info "etcd pods:"
  ocq get pods -n openshift-etcd -o wide 2>/dev/null | indent || true
}

printf 'crc-inspect.sh - read-only report, %s, host %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$(hostname -s 2>/dev/null || hostname)"

want host && inspect_host
want crc && inspect_crc
want services && inspect_services
want libvirt && inspect_libvirt
want files && inspect_files
want names && inspect_names
want cluster && inspect_cluster

printf '\ncrc-inspect: %d passed, %d warnings, %d failed\n' "${PASS_N}" "${WARN_N}" "${FAIL_N}"
[ "${FAIL_N}" -eq 0 ]
