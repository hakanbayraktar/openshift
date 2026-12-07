#!/usr/bin/env bash
# 99-delete-vm.sh - DESTRUCTIVE: delete the OpenShift Local host VM and its boot disk.
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Requires --yes AND typing the VM name. Everything on the boot disk is lost.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 99-delete-vm.sh [--yes] [--delete-firewall] [--delete-schedule] [--config PATH] [--help]

DESTRUCTIVE. Deletes VM_NAME (its boot disk is deleted with it when
autoDelete is true, which is the default for disks created with the VM).
Optionally also deletes the SSH firewall rule and the instance schedule
policy created by 02/03.

Without --yes: shows what would be deleted and what remains billable.
With --yes: you must also type the VM name to confirm.

Afterwards it lists project resources that can still cost money:
unattached disks, reserved static IP addresses, snapshots, custom images
and machine images.

Options:
  --yes              perform the deletion (asks you to type the VM name)
  --delete-firewall  also delete firewall rule FIREWALL_RULE_NAME
  --delete-schedule  also delete schedule policy SCHEDULE_POLICY_NAME
  --config PATH      use another config file (default: ./config.env)
  -h, --help         show this help
EOF
}

APPLY=0
DEL_FW=0
DEL_SCHED=0
CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --delete-firewall) DEL_FW=1; shift ;;
    --delete-schedule) DEL_SCHED=1; shift ;;
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"

list_billable() {
  header "Resources in $PROJECT_ID that can still be billed"
  info "Unattached disks:"
  gc compute disks list --filter='-users:*' --format='table(name,zone.basename(),sizeGb,type.basename())' || true
  info "Reserved static IP addresses (billed while reserved, even if unused):"
  gc compute addresses list --format='table(name,region.basename(),address,status)' || true
  info "Snapshots:"
  gc compute snapshots list --format='table(name,diskSizeGb,storageBytes)' || true
  info "Custom images:"
  gc compute images list --no-standard-images --format='table(name,family,diskSizeGb)' || true
  info "Machine images:"
  gc compute machine-images list --format='table(name,status)' 2>/dev/null || true
  info "Pricing sources: docs/references.md (\"Google Cloud: fiyatlandırma ve ücretsiz deneme\")."
}

STATUS="$(vm_status)"
header "Plan (DESTRUCTIVE)"
info "Project : $PROJECT_ID"
if [ -n "$STATUS" ]; then
  info "VM      : $VM_NAME in $ZONE (status $STATUS) -> DELETE"
  info "Disks attached to the VM (autoDelete=True disks are deleted with it):"
  gc compute instances describe "$VM_NAME" --zone="$ZONE" \
    --format='table(disks[].deviceName,disks[].autoDelete,disks[].boot)' || true
else
  info "VM      : $VM_NAME not found in $ZONE (nothing to delete)"
fi
if [ "$DEL_FW" -eq 1 ]; then info "Firewall: $FIREWALL_RULE_NAME -> DELETE (if present)"; else info "Firewall: $FIREWALL_RULE_NAME kept (no cost; use --delete-firewall to remove)"; fi
if [ "$DEL_SCHED" -eq 1 ]; then info "Schedule: $SCHEDULE_POLICY_NAME -> DELETE (if present)"; else info "Schedule: $SCHEDULE_POLICY_NAME kept (no cost; use --delete-schedule to remove)"; fi
warn "Deleting the VM destroys the OpenShift Local instance, the downloaded bundle and anything you saved on the VM. The pull secret copy on the VM is deleted too."

if [ "$APPLY" -ne 1 ]; then
  list_billable
  echo
  info "Plan only. Nothing was deleted. Run again with --yes to delete."
  exit 0
fi

if ! confirm_tty "Type the VM name ($VM_NAME) to confirm deletion in project $PROJECT_ID: " "$VM_NAME"; then
  die "Confirmation did not match. Nothing was deleted."
fi

if [ -n "$STATUS" ]; then
  header "Deleting VM $VM_NAME"
  # --quiet skips gcloud's own prompt; confirmation was done above.
  gc compute instances delete "$VM_NAME" --zone="$ZONE" --quiet
  ok "VM deleted"
fi

if [ "$DEL_SCHED" -eq 1 ]; then
  header "Deleting schedule policy $SCHEDULE_POLICY_NAME"
  if gc compute resource-policies describe "$SCHEDULE_POLICY_NAME" --region="$REGION" --format='value(name)' >/dev/null 2>&1; then
    # Fails if the policy is still attached to other VMs; that is intended.
    gc compute resource-policies delete "$SCHEDULE_POLICY_NAME" --region="$REGION" --quiet
    ok "Schedule policy deleted"
  else
    info "Schedule policy not found; nothing to delete."
  fi
fi

if [ "$DEL_FW" -eq 1 ]; then
  header "Deleting firewall rule $FIREWALL_RULE_NAME"
  if gc compute firewall-rules describe "$FIREWALL_RULE_NAME" --format='value(name)' >/dev/null 2>&1; then
    gc compute firewall-rules delete "$FIREWALL_RULE_NAME" --quiet
    ok "Firewall rule deleted"
  else
    info "Firewall rule not found; nothing to delete."
  fi
fi

list_billable
info "The script does not touch anything listed above. Delete leftovers yourself if they are no longer needed."
