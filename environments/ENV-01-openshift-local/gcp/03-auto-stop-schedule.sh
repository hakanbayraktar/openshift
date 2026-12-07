#!/usr/bin/env bash
# 03-auto-stop-schedule.sh - stop the OpenShift Local host VM every day at AUTO_STOP_TIME.
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Without --yes it only prints the plan. The schedule itself has no cost.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 03-auto-stop-schedule.sh [--yes] [--grant-service-agent-role] [--config PATH] [--help]

Creates an instance schedule resource policy (stop only, daily at
AUTO_STOP_TIME in AUTO_STOP_TIMEZONE) in REGION and attaches it to VM_NAME.

Instance schedules are executed by the Compute Engine Service Agent
  service-PROJECT_NUMBER@compute-system.iam.gserviceaccount.com
which needs roles/compute.instanceAdmin.v1 on the project (permissions
compute.instances.start / compute.instances.stop). The script checks this
binding and prints the grant command if it is missing.

Notes from the docs: one schedule per VM; the VM must be in the schedule's
region; operations can run up to 15 minutes late; a schedule cannot stop
VMs with Local SSD; a schedule must be detached before it can be deleted.

Options:
  --yes                       create/attach the schedule
  --grant-service-agent-role  also grant roles/compute.instanceAdmin.v1 to the
                              Compute Engine Service Agent (IAM change; asks
                              for confirmation)
  --config PATH               use another config file (default: ./config.env)
  -h, --help                  show this help
EOF
}

APPLY=0
GRANT=0
CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --grant-service-agent-role) GRANT=1; shift ;;
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"

HOUR="${AUTO_STOP_TIME%%:*}"
MINUTE="${AUTO_STOP_TIME##*:}"
# Strip leading zeros for the cron expression (08 -> 8).
HOUR=$((10#$HOUR))
MINUTE=$((10#$MINUTE))
CRON="$MINUTE $HOUR * * *"

PROJECT_NUMBER="$(gc projects describe "$PROJECT_ID" --format='value(projectNumber)')"
[ -n "$PROJECT_NUMBER" ] || die "Could not read the project number of $PROJECT_ID"
SERVICE_AGENT="service-${PROJECT_NUMBER}@compute-system.iam.gserviceaccount.com"
ROLE="roles/compute.instanceAdmin.v1"

POLICY_CMD=(gcloud --project="$PROJECT_ID" compute resource-policies create instance-schedule "$SCHEDULE_POLICY_NAME"
  --region="$REGION"
  --vm-stop-schedule="$CRON"
  --timezone="$AUTO_STOP_TIMEZONE"
  --description="Daily stop of $VM_NAME (OpenShift Local course host)")
ATTACH_CMD=(gcloud --project="$PROJECT_ID" compute instances add-resource-policies "$VM_NAME"
  --resource-policies="$SCHEDULE_POLICY_NAME"
  --zone="$ZONE")
GRANT_CMD=(gcloud projects add-iam-policy-binding "$PROJECT_ID"
  --member="serviceAccount:$SERVICE_AGENT"
  --role="$ROLE"
  --condition=None)
# Flags checked against the gcloud reference for
# 'compute resource-policies create instance-schedule' (2026-12-07);
# --timezone takes a tz database name such as Europe/Istanbul.

header "Plan"
cat <<EOF
Project        : $PROJECT_ID
Schedule policy: $SCHEDULE_POLICY_NAME (region $REGION)
Stop schedule  : "$CRON" in $AUTO_STOP_TIMEZONE  (daily at $AUTO_STOP_TIME; may run up to 15 min late)
Start schedule : none (start the VM yourself with 06-start-vm.sh)
Attach to VM   : $VM_NAME (zone $ZONE)
Service agent  : $SERVICE_AGENT needs $ROLE
EOF
warn "A scheduled stop does not run 'crc stop' first. Stop CRC yourself before the scheduled time when you can (05-stop-vm.sh does it)."

header "Commands"
printf '%q ' "${POLICY_CMD[@]}"; echo
printf '%q ' "${ATTACH_CMD[@]}"; echo
printf '%q ' "${GRANT_CMD[@]}"; echo "   # only if the binding is missing"

header "Service agent permission"
HAS_ROLE="$(gcloud projects get-iam-policy "$PROJECT_ID" --flatten='bindings[].members' \
    --filter="bindings.role=$ROLE AND bindings.members=serviceAccount:$SERVICE_AGENT" \
    --format='value(bindings.role)' 2>/dev/null || true)"
if [ -n "$HAS_ROLE" ]; then
  ok "$SERVICE_AGENT has $ROLE"
else
  warn "$SERVICE_AGENT does not have $ROLE (or the IAM policy could not be read). Without it the schedule may stop working without notice."
fi

if [ "$APPLY" -ne 1 ]; then
  echo
  info "Plan only. Nothing was changed. Run again with --yes (add --grant-service-agent-role to fix the IAM binding)."
  exit 0
fi

STATUS="$(vm_status)"
[ -n "$STATUS" ] || die "VM $VM_NAME does not exist in $ZONE. Run 02-create-vm.sh first."

if [ -z "$HAS_ROLE" ]; then
  if [ "$GRANT" -eq 1 ]; then
    if confirm_tty "Grant $ROLE on project $PROJECT_ID to the Compute Engine Service Agent? Type 'yes': " "yes"; then
      "${GRANT_CMD[@]}" --format=none
      ok "Role granted"
    else
      warn "Role not granted. The schedule will be created but may not stop the VM."
    fi
  else
    warn "Re-run with --grant-service-agent-role, or grant it yourself with the command shown above."
  fi
fi

header "Schedule policy"
if gc compute resource-policies describe "$SCHEDULE_POLICY_NAME" --region="$REGION" --format='value(name)' >/dev/null 2>&1; then
  # TODO(verify): field path instanceSchedulePolicy.vmStopSchedule.schedule / timeZone.
  CUR="$(gc compute resource-policies describe "$SCHEDULE_POLICY_NAME" --region="$REGION" \
      --format='value(instanceSchedulePolicy.vmStopSchedule.schedule,instanceSchedulePolicy.timeZone)' 2>/dev/null || true)"
  ok "Policy $SCHEDULE_POLICY_NAME already exists (current: ${CUR:-unknown})"
  info "      To change it: detach (remove-resource-policies), delete, and run this script again."
else
  "${POLICY_CMD[@]}"
  ok "Policy $SCHEDULE_POLICY_NAME created"
fi

header "Attachment"
ATTACHED="$(gc compute instances describe "$VM_NAME" --zone="$ZONE" --format='value(resourcePolicies.list())' 2>/dev/null || true)"
case "$ATTACHED" in
  *"/resourcePolicies/$SCHEDULE_POLICY_NAME"*|"$SCHEDULE_POLICY_NAME")
    ok "Policy already attached to $VM_NAME" ;;
  *)
    if [ -n "$ATTACHED" ]; then
      warn "VM already has resource policies: $ATTACHED (a VM can follow only one instance schedule)."
    fi
    "${ATTACH_CMD[@]}"
    ok "Policy attached to $VM_NAME" ;;
esac

info "Check the next run time with: gcloud compute resource-policies describe $SCHEDULE_POLICY_NAME --region=$REGION --project=$PROJECT_ID"
