#!/usr/bin/env bash
# 02-create-vm.sh - create the nested-virtualization VM that hosts OpenShift Local.
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Without --yes it only prints the plan. Creating the VM starts billing.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 02-create-vm.sh [--yes] [--config PATH] [--help]

Prints the full plan (VM name, machine type, disk, image, region/zone,
provisioning model, nested virtualization, SSH firewall rule).

With --yes, and after you confirm interactively, it:
  1. creates an ingress firewall rule allowing only TCP 22 from
     SSH_SOURCE_RANGE to VMs with the network tag (if the rule is missing)
  2. creates the VM with --enable-nested-virtualization (if it is missing)

Idempotent: existing firewall rule or VM are reported and left unchanged.
Ports 80, 443 and 6443 are never opened.

Options:
  --yes           perform the actions (still asks for confirmation)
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

if [ -n "$IMAGE_NAME" ]; then
  IMAGE_DESC="$IMAGE_PROJECT/$IMAGE_NAME (image)"
else
  IMAGE_DESC="$IMAGE_PROJECT/$IMAGE_FAMILY (latest image of the family)"
fi

header "Plan"
cat <<EOF
Project              : $PROJECT_ID
Region / zone        : $REGION / $ZONE
VM name              : $VM_NAME
Machine type         : $MACHINE_TYPE
Boot disk            : ${BOOT_DISK_SIZE_GB} GB $BOOT_DISK_TYPE (deleted together with the VM)
Image                : $IMAGE_DESC
Min CPU platform     : ${MIN_CPU_PLATFORM:-automatic}
Provisioning model   : $PROVISIONING_MODEL
Max run duration     : ${MAX_RUN_DURATION:-none} (then STOP; timer restarts on every start)
Nested virtualization: enabled (--enable-nested-virtualization)
Service account      : none (--no-service-account --no-scopes; the VM needs no Google API access)
External IP          : ephemeral (released on stop; needed to download the CRC bundle)
Network / tag        : $NETWORK / $NETWORK_TAG
Firewall rule        : $FIREWALL_RULE_NAME = allow tcp:22 from $SSH_SOURCE_RANGE to tag $NETWORK_TAG
Labels               : purpose=openshift-course,env=env-01,managed-by=helper-scripts
EOF
print_access_mode
case "$IMAGE_PROJECT" in
  rhel-byos-cloud) info "Host OS licensing   : RHEL BYOS - register the VM with your Red Hat Developer Subscription after boot (vm/10-host-prep.sh explains how)." ;;
  rhel-cloud) warn "Host OS licensing: PAID premium RHEL PAYG image (course default), license billed per vCPU-hour in addition to the VM. No subscription-manager registration needed; packages come from Google RHUI." ;;
esac
case "${IMAGE_NAME:-$IMAGE_FAMILY}" in
  *rhel-10*|*centos-stream-10*) warn "RHEL 10 / CentOS Stream 10 as an OpenShift Local host is not confirmed by the CRC docs. Fallback: rhel-9 (PAYG), rhel-9-byos or centos-stream-9." ;;
esac
if [ "$PROVISIONING_MODEL" = "SPOT" ]; then
  warn "SPOT VMs can be preempted at any time with up to 30 s notice. The CRC instance inside may not stop cleanly; prefer STANDARD for live classes."
  warn "SPOT is not available on a Google Cloud Free Trial (PREEMPTIBLE_CPUS quota 0 in the 2026-12-07 test run)."
fi
warn "OpenShift Local does not support nested virtualization. This setup is UNSUPPORTED / experimental."
info "Pricing sources: docs/references.md (\"Google Cloud: fiyatlandırma ve ücretsiz deneme\")."

# Build the instance create command (array is never empty, safe on bash 3.2).
CREATE_CMD=(gcloud --project="$PROJECT_ID" compute instances create "$VM_NAME"
  --zone="$ZONE"
  --machine-type="$MACHINE_TYPE"
  --enable-nested-virtualization
  --boot-disk-size="${BOOT_DISK_SIZE_GB}GB"
  --boot-disk-type="$BOOT_DISK_TYPE"
  --image-project="$IMAGE_PROJECT"
  --network="$NETWORK"
  --tags="$NETWORK_TAG"
  --labels="purpose=openshift-course,env=env-01,managed-by=helper-scripts"
  --no-service-account --no-scopes
  --provisioning-model="$PROVISIONING_MODEL")
if [ -n "$IMAGE_NAME" ]; then
  CREATE_CMD+=(--image="$IMAGE_NAME")
else
  CREATE_CMD+=(--image-family="$IMAGE_FAMILY")
fi
if [ -n "$MAX_RUN_DURATION" ] || [ "$PROVISIONING_MODEL" = "SPOT" ]; then
  # STOP keeps the disk; DELETE would destroy the VM. Explicit for both models.
  CREATE_CMD+=(--instance-termination-action=STOP)
fi
if [ -n "$MAX_RUN_DURATION" ]; then
  CREATE_CMD+=(--max-run-duration="$MAX_RUN_DURATION")
fi
# --min-cpu-platform is only added when MIN_CPU_PLATFORM is set: the nested
# virtualization docs require a minimum CPU platform (Intel Haswell) only for
# the legacy enable-vmx license method, and N2 starts at Cascade Lake, which
# also satisfies the x86-64-v3 baseline of RHEL 10.
if [ -n "$MIN_CPU_PLATFORM" ]; then
  CREATE_CMD+=(--min-cpu-platform="$MIN_CPU_PLATFORM")
fi

FW_CMD=(gcloud --project="$PROJECT_ID" compute firewall-rules create "$FIREWALL_RULE_NAME"
  --network="$NETWORK"
  --direction=INGRESS
  --action=ALLOW
  --rules=tcp:22
  --source-ranges="$SSH_SOURCE_RANGE"
  --target-tags="$NETWORK_TAG"
  --priority=1000
  --description="SSH to the OpenShift Local host ($VM_NAME) only")

header "Commands"
printf '%q ' "${FW_CMD[@]}"; echo
printf '%q ' "${CREATE_CMD[@]}"; echo

if [ "$APPLY" -ne 1 ]; then
  echo
  info "Plan only. Nothing was created. Run again with --yes to create the resources."
  exit 0
fi

header "Current state"
STATUS="$(vm_status)"
FW_EXISTS=""
if gc compute firewall-rules describe "$FIREWALL_RULE_NAME" --format='value(name)' >/dev/null 2>&1; then
  FW_EXISTS=1
  FW_SRC="$(gc compute firewall-rules describe "$FIREWALL_RULE_NAME" --format='value(sourceRanges.list())')"
  if [ "$FW_SRC" = "$SSH_SOURCE_RANGE" ]; then
    ok "Firewall rule $FIREWALL_RULE_NAME already exists (source $FW_SRC)"
  else
    warn "Firewall rule $FIREWALL_RULE_NAME exists with source '$FW_SRC' (config: '$SSH_SOURCE_RANGE'). Left unchanged."
    info "      To change it yourself: gcloud --project=$PROJECT_ID compute firewall-rules update $FIREWALL_RULE_NAME --source-ranges=$SSH_SOURCE_RANGE"
  fi
fi

if [ -n "$STATUS" ]; then
  ok "VM $VM_NAME already exists in $ZONE (status: $STATUS). Nothing to create."
  NV="$(gc compute instances describe "$VM_NAME" --zone="$ZONE" --format='value(advancedMachineFeatures.enableNestedVirtualization)' 2>/dev/null || true)"
  case "$NV" in
    True|true) ok "Nested virtualization is enabled on the existing VM" ;;
    *) warn "Nested virtualization does not appear enabled on the existing VM (value: '${NV:-empty}'). See the 'enabling nested virtualization' docs (export / update-from-file)." ;;
  esac
  if [ -n "$FW_EXISTS" ]; then
    exit 0
  fi
fi

echo
if [ -z "$STATUS" ]; then
  warn "Creating the VM starts billing immediately."
fi
if ! confirm_tty "Type 'yes' to create the missing resources in project $PROJECT_ID: " "yes"; then
  die "Not confirmed. Nothing was created."
fi

if [ -z "$FW_EXISTS" ]; then
  header "Creating firewall rule $FIREWALL_RULE_NAME"
  "${FW_CMD[@]}"
  ok "Firewall rule created"
fi

if [ -z "$STATUS" ]; then
  header "Creating VM $VM_NAME"
  "${CREATE_CMD[@]}"
  ok "VM created"
fi

header "Next steps"
IAP_FLAG=""
if use_iap; then IAP_FLAG=" --tunnel-through-iap"; fi
SSH_HINT="gcloud compute ssh $VM_NAME --zone=$ZONE --project=$PROJECT_ID$IAP_FLAG"
cat <<EOF
1. Optional but recommended: ./03-auto-stop-schedule.sh --yes (daily stop at $AUTO_STOP_TIME $AUTO_STOP_TIMEZONE)
2. Copy the VM scripts to the VM:
     gcloud compute scp --recurse "$SCRIPT_DIR/vm" $VM_NAME:~/crc-gcp --zone=$ZONE --project=$PROJECT_ID$IAP_FLAG
   Optional: also copy config.env (it holds no secrets) so the VM scripts use your CRC_* values:
     gcloud compute scp "$CONFIG_PATH" $VM_NAME:~/crc-gcp/config.env --zone=$ZONE --project=$PROJECT_ID$IAP_FLAG
3. Connect and prepare the host (plan first, then --yes):
     $SSH_HINT
     ~/crc-gcp/10-host-prep.sh
     ~/crc-gcp/10-host-prep.sh --yes
EOF
