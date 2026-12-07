#!/usr/bin/env bash
# 05-stop-vm.sh - stop the OpenShift Local host VM (after a clean 'crc stop').
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Stopping ends compute billing; the boot disk keeps billing while stopped.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 05-stop-vm.sh [--yes] [--skip-crc-stop] [--config PATH] [--help]

With --yes:
  1. if the VM is RUNNING, connects over SSH and runs 'crc stop' as your VM
     user (best effort, up to 10 minutes) so the cluster shuts down cleanly
  2. stops the VM with 'gcloud compute instances stop'

Without --yes it only shows the VM status and what would happen.
The boot disk and all data on it are kept.

Note: 'crc stop' runs as the user that gcloud compute ssh logs in as. If you
installed CRC as a different VM user, run 'crc stop' yourself first.

Options:
  --yes            stop the VM
  --skip-crc-stop  do not try 'crc stop' over SSH first
  --config PATH    use another config file (default: ./config.env)
  -h, --help       show this help
EOF
}

APPLY=0
SKIP_CRC=0
CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --skip-crc-stop) SKIP_CRC=1; shift ;;
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"

STATUS="$(vm_status)"
info "VM $VM_NAME in $ZONE (project $PROJECT_ID): ${STATUS:-not found}"
[ -n "$STATUS" ] || die "VM does not exist."

if [ "$STATUS" != "RUNNING" ]; then
  ok "VM is not running (status $STATUS). Nothing to stop."
  exit 0
fi

if [ "$APPLY" -ne 1 ]; then
  info "Plan: run 'crc stop' on the VM (unless --skip-crc-stop), then stop the VM."
  info "Run again with --yes to do it. Reminder: a hard stop without 'crc stop' can leave the cluster in a bad state."
  exit 0
fi

if [ "$SKIP_CRC" -eq 0 ]; then
  header "Stopping OpenShift Local on the VM"
  # Remote command: only stops CRC if the binary exists; never fails the script.
  # Single quotes on purpose: $HOME and $PATH expand on the VM, not locally.
  # shellcheck disable=SC2016
  REMOTE='export PATH="$HOME/.local/bin:$PATH"; if command -v crc >/dev/null 2>&1; then timeout 600 crc stop || echo "crc stop returned non-zero (instance may already be stopped)"; else echo "crc not found for this user; skipping"; fi'
  if ! vm_ssh --command="$REMOTE"; then
    warn "Could not run 'crc stop' over SSH. Continuing with the VM stop."
  fi
else
  warn "Skipping 'crc stop'. Make sure you stopped CRC yourself."
fi

header "Stopping VM $VM_NAME"
gc compute instances stop "$VM_NAME" --zone="$ZONE"
ok "VM stopped. Compute billing has ended; the ${BOOT_DISK_SIZE_GB} GB boot disk is still billed."
info "Start again with: ./06-start-vm.sh --yes"
