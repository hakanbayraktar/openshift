#!/usr/bin/env bash
# 01-preflight-local.sh - read-only checks before creating the OpenShift Local host VM.
# Runs on your computer (local gcloud) or in Google Cloud Shell. Changes nothing.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 01-preflight-local.sh [--config PATH] [--help]

Read-only checks for the ENV-01 Google Cloud host:
  - gcloud installed and an account authenticated
  - project exists, billing enabled, Compute Engine API enabled
  - VPC network exists; warns about rules that open SSH to 0.0.0.0/0
  - machine type offered in the zone, image resolvable
  - regional N2 CPU quota and global CPU quota have room for the VM
  - nested virtualization org policy (informational)

Exit code is non-zero if any check fails. Nothing is created or changed.

Options:
  --config PATH   use another config file (default: ./config.env)
  -h, --help      show this help
EOF
}

CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"

FAILS=0
fail_check() { err "$*"; FAILS=$((FAILS + 1)); }

header "Environment"
if is_cloud_shell; then
  info "Running in Google Cloud Shell."
  if ! use_iap; then
    warn "Cloud Shell has no fixed public IP. Direct SSH from SSH_SOURCE_RANGE=$SSH_SOURCE_RANGE will not work from here; use $IAP_SOURCE_RANGE (IAP) instead."
  fi
else
  info "Running with a local gcloud installation."
fi
info "Config          : $CONFIG_PATH"
info "Project         : $PROJECT_ID"
info "Region / zone   : $REGION / $ZONE"
print_access_mode

header "gcloud authentication"
ACCOUNT="$(gcloud auth list --filter=status:ACTIVE --format='value(account)' 2>/dev/null | head -n 1 || true)"
if [ -n "$ACCOUNT" ]; then
  ok "Active account: $ACCOUNT"
else
  fail_check "No active gcloud account. Run: gcloud auth login"
fi
ACTIVE_PROJECT="$(gcloud config get-value project 2>/dev/null || true)"
if [ "$ACTIVE_PROJECT" != "$PROJECT_ID" ]; then
  warn "gcloud default project is '${ACTIVE_PROJECT:-<unset>}', config uses '$PROJECT_ID'. The scripts always pass --project, so this is only a reminder."
  info "      Optional: gcloud config set project $PROJECT_ID"
fi

header "Project"
if PROJECT_NUMBER="$(gc projects describe "$PROJECT_ID" --format='value(projectNumber)' 2>/dev/null)" && [ -n "$PROJECT_NUMBER" ]; then
  ok "Project $PROJECT_ID exists (number $PROJECT_NUMBER)"
else
  fail_check "Project $PROJECT_ID not found or not accessible with $ACCOUNT"
fi

header "Billing"
# TODO(verify): output field name billingEnabled of 'gcloud billing projects describe'
# (field of the Cloud Billing API ProjectBillingInfo resource; not shown on the gcloud reference page).
BILLING="$(gcloud billing projects describe "$PROJECT_ID" --format='value(billingEnabled)' 2>/dev/null || true)"
case "$BILLING" in
  True|true) ok "Billing is enabled" ;;
  False|false) fail_check "Billing is NOT enabled for $PROJECT_ID. Link a billing account (Console > Billing) before creating a VM." ;;
  *) warn "Could not read billing status (missing permission or API). Check Console > Billing manually." ;;
esac

header "Compute Engine API"
if [ -n "$(gc services list --enabled --filter='config.name=compute.googleapis.com' --format='value(config.name)' 2>/dev/null || true)" ]; then
  ok "compute.googleapis.com is enabled"
else
  fail_check "Compute Engine API is not enabled. Enable it yourself (no cost by itself): gcloud services enable compute.googleapis.com --project=$PROJECT_ID"
fi
if use_iap; then
  # TODO(verify): whether iap.googleapis.com must be enabled for IAP TCP forwarding
  # (the IAP TCP forwarding page does not state it).
  if [ -n "$(gc services list --enabled --filter='config.name=iap.googleapis.com' --format='value(config.name)' 2>/dev/null || true)" ]; then
    ok "iap.googleapis.com is enabled"
  else
    warn "iap.googleapis.com is not enabled. If 'gcloud compute ssh --tunnel-through-iap' fails, enable it: gcloud services enable iap.googleapis.com --project=$PROJECT_ID"
  fi
  info "      IAP SSH needs roles/iap.tunnelResourceAccessor for your account (project Owner already has the permissions)."
fi

header "Network and firewall"
if gc compute networks describe "$NETWORK" --format='value(name)' >/dev/null 2>&1; then
  ok "VPC network '$NETWORK' exists"
  # TODO(verify): filter expression on the network URL and sourceRanges list.
  OPEN_RULES="$(gc compute firewall-rules list \
      --filter="network~/networks/${NETWORK}\$ AND direction=INGRESS AND sourceRanges:0.0.0.0/0 AND disabled=false" \
      --format='value(name)' 2>/dev/null || true)"
  if [ -n "$OPEN_RULES" ]; then
    warn "Ingress rules open to 0.0.0.0/0 exist on '$NETWORK' (new projects ship with default-allow-ssh / default-allow-rdp / default-allow-icmp):"
    printf '%s\n' "$OPEN_RULES" | sed 's/^/        /' >&2
    warn "They apply to every VM on this network, including $VM_NAME. Review them in Console > VPC network > Firewall. The scripts do not change them."
  else
    ok "No enabled ingress rules open to 0.0.0.0/0 on '$NETWORK'"
  fi
else
  fail_check "VPC network '$NETWORK' not found. Create it or set NETWORK in config.env."
fi

header "Machine type and image"
GUEST_CPUS=""
if MT="$(gc compute machine-types describe "$MACHINE_TYPE" --zone="$ZONE" --format='value(guestCpus,memoryMb)' 2>/dev/null)" && [ -n "$MT" ]; then
  GUEST_CPUS="$(printf '%s' "$MT" | awk '{print $1}')"
  MEM_MB="$(printf '%s' "$MT" | awk '{print $2}')"
  ok "$MACHINE_TYPE is offered in $ZONE ($GUEST_CPUS vCPU, $MEM_MB MB)"
  info "      Offered does not guarantee capacity at creation time."
else
  fail_check "$MACHINE_TYPE is not offered in $ZONE. List options: gcloud compute machine-types list --zones=$ZONE --filter='name~^n2-standard'"
fi

if [ -n "$IMAGE_NAME" ]; then
  if gcloud compute images describe "$IMAGE_NAME" --project="$IMAGE_PROJECT" --format='value(name)' >/dev/null 2>&1; then
    ok "Image $IMAGE_PROJECT/$IMAGE_NAME is accessible"
  else
    fail_check "Image $IMAGE_PROJECT/$IMAGE_NAME not accessible (BYOS images need Red Hat Cloud Access enabled for your Google account/group)"
  fi
else
  if IMG="$(gcloud compute images describe-from-family "$IMAGE_FAMILY" --project="$IMAGE_PROJECT" --format='value(name)' 2>/dev/null)" && [ -n "$IMG" ]; then
    ok "Image family $IMAGE_PROJECT/$IMAGE_FAMILY resolves to $IMG"
  else
    if [ "$IMAGE_PROJECT" = "rhel-byos-cloud" ]; then
      fail_check "BYOS image family $IMAGE_PROJECT/$IMAGE_FAMILY not visible. Either Red Hat Cloud Access for Google Compute Engine is not linked yet (can take 3-4 hours), your account is not in the linked Google Group, or the family name differs."
      info "      List the BYOS images you can see: gcloud compute images list --project=rhel-byos-cloud --filter=\"name~rhel\""
      info "      Without Red Hat Cloud Access use the course default PAYG image: IMAGE_PROJECT=rhel-cloud IMAGE_FAMILY=rhel-10 (license fee billed by Google)"
      info "      No license fee and no Cloud Access: IMAGE_PROJECT=centos-cloud IMAGE_FAMILY=centos-stream-9"
    else
      fail_check "Image family $IMAGE_PROJECT/$IMAGE_FAMILY could not be resolved"
    fi
  fi
fi
case "${IMAGE_NAME:-$IMAGE_FAMILY}" in
  *rhel-10*|*centos-stream-10*)
    warn "OpenShift Local docs do not yet confirm RHEL 10 / CentOS Stream 10 as a host OS ('crc setup' passed on RHEL 10.3 PAYG in the 2026-12-07 test run; 'crc start' not tested yet). If it fails there, recreate the VM with rhel-9 (PAYG), rhel-9-byos or centos-stream-9." ;;
esac

header "CPU quota"
# Regional quota metric names per CPU family: N2 -> N2_CPUS, N1 -> CPUS.
# TODO(verify): quotas[] field layout (metric/limit/usage) of 'regions describe'
# and the CPUS_ALL_REGIONS metric of 'project-info describe'.
case "$MACHINE_TYPE" in
  n2-*) QUOTA_METRIC="N2_CPUS" ;;
  n1-*) QUOTA_METRIC="CPUS" ;;
  n4-*) QUOTA_METRIC="N4_CPUS" ;;
  c3-*) QUOTA_METRIC="C3_CPUS" ;;
  c2-*) QUOTA_METRIC="C2_CPUS" ;;
  c4-*) QUOTA_METRIC="C4_CPUS" ;;
  *) QUOTA_METRIC="" ;;
esac

check_quota() {
  # $1 label, $2 "limit usage"
  local label="$1" line="$2" limit usage free
  limit="$(printf '%s' "$line" | awk '{print $1}')"
  usage="$(printf '%s' "$line" | awk '{print $2}')"
  limit="${limit%%.*}"; usage="${usage%%.*}"
  if [ -z "$limit" ] || [ -z "$usage" ]; then
    warn "$label quota could not be read. Check Console > IAM & Admin > Quotas."
    return 0
  fi
  free=$((limit - usage))
  if [ -n "$GUEST_CPUS" ] && [ "$free" -lt "$GUEST_CPUS" ]; then
    fail_check "$label: limit $limit, used $usage, free $free < $GUEST_CPUS needed. Free Trial accounts cannot request quota increases."
  else
    ok "$label: limit $limit, used $usage, free $free"
  fi
}

if [ -n "$QUOTA_METRIC" ]; then
  REG_Q="$(gc compute regions describe "$REGION" --flatten='quotas[]' \
      --filter="quotas.metric=$QUOTA_METRIC" --format='value(quotas.limit,quotas.usage)' 2>/dev/null || true)"
  check_quota "$QUOTA_METRIC in $REGION" "$REG_Q"
else
  warn "No quota metric mapping for $MACHINE_TYPE; check Console > IAM & Admin > Quotas."
fi
if [ "$PROVISIONING_MODEL" = "SPOT" ]; then
  # Free Trial projects showed PREEMPTIBLE_CPUS limit 0 in the 2026-12-07 test run.
  PRE_Q="$(gc compute regions describe "$REGION" --flatten='quotas[]' \
      --filter="quotas.metric=PREEMPTIBLE_CPUS" --format='value(quotas.limit)' 2>/dev/null || true)"
  PRE_Q="${PRE_Q%%.*}"
  if [ "$PRE_Q" = "0" ]; then
    warn "PREEMPTIBLE_CPUS limit in $REGION is 0 (typical for a Free Trial): SPOT VMs will most likely fail. Use PROVISIONING_MODEL=STANDARD."
  fi
fi
GLOBAL_Q="$(gc compute project-info describe --flatten='quotas[]' \
    --filter='quotas.metric=CPUS_ALL_REGIONS' --format='value(quotas.limit,quotas.usage)' 2>/dev/null || true)"
if [ -n "$GLOBAL_Q" ]; then
  check_quota "CPUS_ALL_REGIONS" "$GLOBAL_Q"
else
  info "      CPUS_ALL_REGIONS quota not reported for this project (not every project has it)."
fi

header "Nested virtualization org policy (informational)"
# TODO(verify): 'gcloud resource-manager org-policies describe ... --effective' output
# for compute.disableNestedVirtualization in a project without an organization.
NV="$(gcloud resource-manager org-policies describe compute.disableNestedVirtualization \
      --project="$PROJECT_ID" --effective --format='value(booleanPolicy.enforced)' 2>/dev/null || true)"
case "$NV" in
  True|true) fail_check "Org policy compute.disableNestedVirtualization is ENFORCED; nested virtualization cannot be enabled." ;;
  *) ok "compute.disableNestedVirtualization is not enforced (or not readable: '${NV:-empty}')" ;;
esac

header "Existing resources"
STATUS="$(vm_status)"
if [ -n "$STATUS" ]; then
  info "VM $VM_NAME already exists in $ZONE (status: $STATUS)."
else
  info "VM $VM_NAME does not exist yet."
fi

header "Cost reminder"
cat <<EOF
A running $MACHINE_TYPE VM is billed per second; a stopped VM still bills its
${BOOT_DISK_SIZE_GB} GB boot disk (and a reserved static IP, if you create one).
IMAGE_PROJECT=rhel-cloud (PAYG) adds a RHEL license fee per vCPU-hour while
the VM runs; BYOS and CentOS Stream images add none.
On a Free Trial, a budget alert only fires if the budget EXCLUDES credits
(gcloud: --credit-types-treatment=exclude-all-credits).
Current prices and their sources: docs/references.md, section
"Google Cloud: fiyatlandırma ve ücretsiz deneme". Set a budget alert in
Console > Billing > Budgets & alerts before you start.
Running OpenShift Local with nested virtualization is UNSUPPORTED / experimental.
EOF

echo
if [ "$FAILS" -gt 0 ]; then
  err "$FAILS check(s) failed. Fix them before running 02-create-vm.sh."
  exit 1
fi
ok "All blocking checks passed. Next: ./02-create-vm.sh (prints the plan) then ./02-create-vm.sh --yes"
