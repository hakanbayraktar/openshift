#!/usr/bin/env bash
# Shared helpers for the local / Cloud Shell scripts in this directory.
# Sourced, not executed. Written to work with bash 3.2 (macOS default) and newer.
# shellcheck disable=SC2034  # variables are consumed by the sourcing scripts

IAP_SOURCE_RANGE="35.235.240.0/20"

if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_YEL=$'\033[33m'; C_GRN=$'\033[32m'; C_BLD=$'\033[1m'; C_RST=$'\033[0m'
else
  C_RED=""; C_YEL=""; C_GRN=""; C_BLD=""; C_RST=""
fi

info()  { printf '%s\n' "$*"; }
ok()    { printf '%s[ OK ]%s %s\n' "$C_GRN" "$C_RST" "$*"; }
warn()  { printf '%s[WARN]%s %s\n' "$C_YEL" "$C_RST" "$*" >&2; }
err()   { printf '%s[FAIL]%s %s\n' "$C_RED" "$C_RST" "$*" >&2; }
die()   { err "$*"; exit 1; }
header() { printf '\n%s== %s ==%s\n' "$C_BLD" "$*" "$C_RST"; }

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1. $2"
}

is_cloud_shell() {
  # Cloud Shell sets CLOUD_SHELL=true (documented in the Cloud Shell docs).
  [ "${CLOUD_SHELL:-}" = "true" ]
}

# confirm_tty PROMPT EXPECTED
# Reads an answer from the terminal and succeeds only if it equals EXPECTED.
# Refuses when there is no interactive terminal, so paid or destructive
# actions can never be confirmed by a pipe or a CI job.
confirm_tty() {
  local prompt="$1" expected="$2" answer=""
  if [ ! -t 0 ] || [ ! -r /dev/tty ]; then
    die "Interactive confirmation required, but no terminal is attached. Aborting."
  fi
  printf '%s' "$prompt" > /dev/tty
  IFS= read -r answer < /dev/tty || true
  [ "$answer" = "$expected" ]
}

# load_config [PATH]
# Sources config.env (default: next to the scripts) and validates it.
load_config() {
  local cfg="${1:-${CONFIG_FILE:-$SCRIPT_DIR/config.env}}"
  if [ ! -f "$cfg" ]; then
    die "Config file not found: $cfg
       Create it with: cp \"$SCRIPT_DIR/config.env.example\" \"$SCRIPT_DIR/config.env\" and edit it."
  fi
  # shellcheck source=/dev/null
  . "$cfg"
  CONFIG_PATH="$cfg"

  : "${PROJECT_ID:=}"
  : "${REGION:=europe-west1}"
  : "${ZONE:=europe-west1-b}"
  : "${VM_NAME:=crc-host}"
  : "${MACHINE_TYPE:=n2-standard-8}"
  : "${BOOT_DISK_SIZE_GB:=150}"
  : "${BOOT_DISK_TYPE:=pd-balanced}"
  # Default host image: RHEL 10 pay-as-you-go (PAYG). Optional BYOS:
  # IMAGE_PROJECT=rhel-byos-cloud IMAGE_FAMILY=rhel-10-byos (needs Red Hat Cloud Access).
  : "${IMAGE_FAMILY:=rhel-10}"
  : "${IMAGE_PROJECT:=rhel-cloud}"
  : "${MIN_CPU_PLATFORM:=}"
  : "${IMAGE_NAME:=}"
  : "${PROVISIONING_MODEL:=STANDARD}"
  : "${MAX_RUN_DURATION:=}"
  : "${NETWORK:=default}"
  : "${SSH_SOURCE_RANGE:=$IAP_SOURCE_RANGE}"
  : "${SOCKS_PORT:=1080}"
  : "${AUTO_STOP_TIME:=23:00}"
  : "${AUTO_STOP_TIMEZONE:=Europe/Istanbul}"
  : "${CRC_VERSION:=2.65.0}"
  : "${FIREWALL_RULE_NAME:=${VM_NAME}-allow-ssh}"
  : "${NETWORK_TAG:=${VM_NAME}-ssh}"
  : "${SCHEDULE_POLICY_NAME:=${VM_NAME}-auto-stop}"

  # Accept the combined form AUTO_STOP_TIME="23:00 Europe/Istanbul" as well.
  case "$AUTO_STOP_TIME" in
    *" "*)
      AUTO_STOP_TIMEZONE="${AUTO_STOP_TIME#* }"
      AUTO_STOP_TIME="${AUTO_STOP_TIME%% *}"
      ;;
  esac

  validate_config
}

validate_config() {
  local bad=0

  if [ -z "$PROJECT_ID" ] || [ "$PROJECT_ID" = "your-project-id" ]; then
    err "PROJECT_ID is not set in $CONFIG_PATH"; bad=1
  elif ! printf '%s' "$PROJECT_ID" | grep -Eq '^[a-z][a-z0-9-]{4,28}[a-z0-9]$'; then
    # Domain-scoped project IDs (example.com:proj) are not handled here.
    err "PROJECT_ID '$PROJECT_ID' does not look like a project ID (6-30 chars, lowercase, digits, hyphens)"; bad=1
  fi

  case "$ZONE" in
    "$REGION"-?) : ;;
    *) err "ZONE '$ZONE' is not a zone of REGION '$REGION'"; bad=1 ;;
  esac

  if ! printf '%s' "$VM_NAME" | grep -Eq '^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$'; then
    err "VM_NAME '$VM_NAME' is not a valid instance name"; bad=1
  fi

  # Machine series that cannot use nested virtualization (GCP nested
  # virtualization overview, verified 2026-12-07): E2, Arm, AMD except N4D.
  case "$MACHINE_TYPE" in
    e2-*|t2a-*|c4a-*|n4a-*|n2d-*|c2d-*|c3d-*|t2d-*|c4d-*|m1-*|m2-*|m3-*)
      err "MACHINE_TYPE '$MACHINE_TYPE' belongs to a series without nested virtualization support (E2/Arm/AMD/memory-optimized)"; bad=1 ;;
    n2-*|n1-*|n4-*|c2-*|c3-*|c4-*|n4d-*) : ;;
    *) warn "MACHINE_TYPE '$MACHINE_TYPE' is not in the known-good list (N1/N2/N4/C2/C3/C4/N4D); check the nested virtualization restrictions." ;;
  esac

  if ! printf '%s' "$BOOT_DISK_SIZE_GB" | grep -Eq '^[0-9]+$'; then
    err "BOOT_DISK_SIZE_GB must be a whole number of GB"; bad=1
  elif [ "$BOOT_DISK_SIZE_GB" -lt 80 ]; then
    err "BOOT_DISK_SIZE_GB=$BOOT_DISK_SIZE_GB is too small for OS + CRC bundle + CRC disk (use 150, or 100 for a single CRC version)"; bad=1
  elif [ "$BOOT_DISK_SIZE_GB" -lt 150 ]; then
    warn "BOOT_DISK_SIZE_GB=$BOOT_DISK_SIZE_GB may not fit both CRC versions (2.65.0 and 2.64.0) side by side; 150 is the default for that."
  fi

  # Host image notes.
  case "$IMAGE_PROJECT" in
    rhel-cloud)
      warn "IMAGE_PROJECT=rhel-cloud (course default) is a PAID premium RHEL image: Google bills the RHEL license per vCPU-hour on top of the VM (0.0144 USD per vCPU-hour up to 8 vCPUs, checked 2026-12-07)." ;;
    rhel-byos-cloud)
      : ;; # optional path; requires Red Hat Cloud Access enrollment; checked by 01-preflight-local.sh
    centos-cloud) : ;;
    *) warn "IMAGE_PROJECT '$IMAGE_PROJECT' is not one of the documented options (rhel-byos-cloud, centos-cloud, rhel-cloud)." ;;
  esac
  # RHEL 10 / CentOS Stream 10 require an x86-64-v3 CPU (Red Hat solution 7066628).
  # N1 can be placed on CPUs older than Haswell unless a minimum platform is set.
  case "${IMAGE_NAME:-$IMAGE_FAMILY}" in
    *rhel-10*|*centos-stream-10*)
      case "$MACHINE_TYPE" in
        n1-*)
          if [ -z "$MIN_CPU_PLATFORM" ]; then
            err "RHEL 10 / CentOS Stream 10 need an x86-64-v3 CPU. With N1 set MIN_CPU_PLATFORM (e.g. \"Intel Haswell\" or newer) or use N2."; bad=1
          fi ;;
      esac ;;
  esac

  case "$PROVISIONING_MODEL" in
    STANDARD|SPOT) : ;;
    *) err "PROVISIONING_MODEL must be STANDARD or SPOT"; bad=1 ;;
  esac

  if [ -n "$MAX_RUN_DURATION" ] && ! printf '%s' "$MAX_RUN_DURATION" | grep -Eq '^([0-9]+d)?([0-9]+h)?([0-9]+m)?([0-9]+s)?$'; then
    err "MAX_RUN_DURATION '$MAX_RUN_DURATION' must look like 8h, 90m or 1d2h"; bad=1
  fi

  if ! printf '%s' "$SSH_SOURCE_RANGE" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$'; then
    err "SSH_SOURCE_RANGE '$SSH_SOURCE_RANGE' must be one IPv4 CIDR (e.g. 203.0.113.10/32 or $IAP_SOURCE_RANGE)"; bad=1
  else
    case "$SSH_SOURCE_RANGE" in
      0.0.0.0/*) err "SSH_SOURCE_RANGE must not be 0.0.0.0/0 (SSH open to the whole internet)"; bad=1 ;;
    esac
    local prefix="${SSH_SOURCE_RANGE#*/}"
    if [ "$SSH_SOURCE_RANGE" != "$IAP_SOURCE_RANGE" ] && [ "$prefix" -lt 24 ]; then
      warn "SSH_SOURCE_RANGE '$SSH_SOURCE_RANGE' is wide (/$prefix). Prefer your own IP as /32."
    fi
  fi

  if ! printf '%s' "$SOCKS_PORT" | grep -Eq '^[0-9]{2,5}$'; then
    err "SOCKS_PORT must be a port number"; bad=1
  fi

  if ! printf '%s' "$AUTO_STOP_TIME" | grep -Eq '^([01][0-9]|2[0-3]):[0-5][0-9]$'; then
    err "AUTO_STOP_TIME '$AUTO_STOP_TIME' must be HH:MM (24h)"; bad=1
  fi

  [ "$bad" -eq 0 ] || die "Fix $CONFIG_PATH and run again."
}

# True when SSH should go through IAP TCP forwarding.
use_iap() {
  [ "$SSH_SOURCE_RANGE" = "$IAP_SOURCE_RANGE" ]
}

# gcloud wrapper that always pins the project, so the active gcloud
# configuration can never redirect an action to another project.
gc() {
  gcloud --project="$PROJECT_ID" "$@"
}

# Prints the instance status (RUNNING, TERMINATED, ...) or nothing if the VM
# does not exist. Any other error (auth, permission, API disabled) aborts, so
# "not found" is never confused with "could not check".
vm_status() {
  local out rc=0
  out="$(gc compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)" 2>&1)" || rc=$?
  if [ "$rc" -eq 0 ]; then
    printf '%s\n' "$out"
  elif printf '%s' "$out" | grep -qi "not found"; then
    return 0
  else
    printf '%s\n' "$out" >&2
    die "Could not query VM $VM_NAME in $ZONE (see the gcloud error above)."
  fi
}

# Runs gcloud compute ssh with the access mode derived from SSH_SOURCE_RANGE.
vm_ssh() {
  if use_iap; then
    gc compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap "$@"
  else
    gc compute ssh "$VM_NAME" --zone="$ZONE" "$@"
  fi
}

require_gcloud() {
  require_cmd gcloud "Install the Google Cloud CLI (https://cloud.google.com/sdk/docs/install) or run these scripts from Google Cloud Shell."
}

print_access_mode() {
  if use_iap; then
    info "SSH access mode : IAP TCP forwarding (firewall source $IAP_SOURCE_RANGE)"
  else
    info "SSH access mode : direct SSH from $SSH_SOURCE_RANGE"
  fi
}
