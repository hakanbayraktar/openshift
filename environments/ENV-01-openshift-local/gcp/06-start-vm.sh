#!/usr/bin/env bash
# 06-start-vm.sh - start the stopped OpenShift Local host VM.
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Starting the VM resumes compute billing, so it needs --yes and a confirmation.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 06-start-vm.sh [--yes] [--config PATH] [--help]

Without --yes: shows the VM status and the safety nets in place.
With --yes (and an interactive confirmation): starts the VM.

The VM gets a new ephemeral external IP on every start. OpenShift Local is
not started automatically; run vm/30-start-crc.sh on the VM afterwards.

Options:
  --yes           start the VM (asks for confirmation)
  --config PATH   use another config file (default: ./config.env)
  -h, --help      show this help
EOF
}

APPLY=0
CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"

STATUS="$(vm_status)"
info "VM $VM_NAME in $ZONE (project $PROJECT_ID): ${STATUS:-not found}"
[ -n "$STATUS" ] || die "VM does not exist. Create it with ./02-create-vm.sh --yes"

if [ "$STATUS" = "RUNNING" ]; then
  ok "VM is already running."
  exit 0
fi

header "Safety nets"
SCHED="$(gc compute instances describe "$VM_NAME" --zone="$ZONE" --format='value(resourcePolicies.list())' 2>/dev/null || true)"
MRD="$(gc compute instances describe "$VM_NAME" --zone="$ZONE" --format='value(scheduling.maxRunDuration.seconds)' 2>/dev/null || true)"
# TODO(verify): field path scheduling.maxRunDuration.seconds in the instance resource.
if [ -n "$SCHED" ]; then ok "Resource policy attached: $SCHED"; else warn "No instance schedule attached. Consider ./03-auto-stop-schedule.sh --yes"; fi
if [ -n "$MRD" ]; then ok "Max run duration: ${MRD}s (VM stops automatically)"; else warn "No max run duration set. Remember to stop the VM: ./05-stop-vm.sh --yes"; fi

if [ "$APPLY" -ne 1 ]; then
  info "Plan only. Run again with --yes to start the VM (compute billing resumes)."
  exit 0
fi

if ! confirm_tty "Start $VM_NAME now? Compute billing resumes. Type 'yes': " "yes"; then
  die "Not confirmed. VM left as $STATUS."
fi

gc compute instances start "$VM_NAME" --zone="$ZONE"
ok "VM started."

IAP_FLAG=""
if use_iap; then IAP_FLAG=" --tunnel-through-iap"; fi
cat <<EOF

Next steps:
  gcloud compute ssh $VM_NAME --zone=$ZONE --project=$PROJECT_ID$IAP_FLAG
  ~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes
Then, in a second terminal on your computer: ./04-tunnel.sh
EOF
