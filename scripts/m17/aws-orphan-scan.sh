#!/usr/bin/env bash
#
# aws-orphan-scan.sh - list AWS resources that are still tagged for an
# OpenShift cluster after "openshift-install destroy cluster" (LAB-17-08).
#
# Purpose:
#   The installer tags what it creates with (installer source,
#   pkg/asset/cluster/aws/aws.go):
#     kubernetes.io/cluster/<infraID> = owned
#     sigs.k8s.io/cluster-api-provider-aws/cluster/<infraID> = owned
#     openshiftClusterID = <clusterID>
#   "destroy cluster" deletes by these tags. This script LISTS whatever is
#   still found, so you can investigate and clean up by hand:
#     1. Resource Groups Tagging API, all three tags (regional resources and
#        S3 buckets; Route 53 zones through us-east-1)
#     2. EC2 detail: instances, volumes, Elastic IPs, NAT gateways, VPCs,
#        network interfaces, security groups (by tag)
#     3. Load balancers whose name starts with the infraID
#     4. IAM roles, users and instance profiles whose name starts with the
#        infraID or the cluster name. verify: the names the installer and
#        the CCO (mint mode) give to IAM objects on 4.22 and 5.0
#     5. Route 53: private zone of the cluster domain; records of the
#        cluster domain left in the public zone of --base-domain
#   With --user-tag KEY=VALUE it also lists everything carrying that tag
#   (for example the course "owner" tag from install-config.yaml).
#
# Usage:
#   aws-orphan-scan.sh --dir INSTALL_DIR [--base-domain DOMAIN] [options]
#   aws-orphan-scan.sh --infra-id ID --region REGION [--cluster-id UUID]
#                      [--cluster-domain DOMAIN] [--base-domain DOMAIN] [options]
#   aws-orphan-scan.sh --help
#
# READ-ONLY: every AWS call goes through a guard that only allows get-*,
# list-* and describe-* operations. Nothing is deleted or changed. The
# Tagging API is eventually consistent and can still list resources for a
# short time after they were deleted; confirm each finding with the service
# console or a describe call before acting on it.
#
# Requirements: aws CLI v2 with read permissions; jq or python3 for --dir.
#
# Exit codes: 0 nothing left, 1 leftovers found (or a query failed),
#             2 usage error or missing prerequisite.

set -euo pipefail

export AWS_PAGER=""

usage() {
  cat <<'EOF'
aws-orphan-scan.sh - list AWS resources left behind by an OpenShift cluster

Usage:
  aws-orphan-scan.sh --dir INSTALL_DIR [options]
  aws-orphan-scan.sh --infra-id ID --region REGION [options]

Identification (one of):
  --dir DIR               Install directory; reads DIR/metadata.json (infraID,
                          clusterID, clusterName, region, cluster domain).
                          A successful 'destroy cluster' deletes metadata.json:
                          copy it to a separate directory before destroying
                          and point --dir there.
  --infra-id ID           infraID, e.g. mycluster-a1b2c (from metadata.json or
                          the tag key kubernetes.io/cluster/<infraID>).
  --region REGION         Required with --infra-id.

Options:
  --cluster-id UUID       Also search the openshiftClusterID tag.
  --cluster-domain DOMAIN Cluster domain, e.g. mycluster.example.com.
  --base-domain DOMAIN    Public zone to search for left-over records of the
                          cluster domain.
  --user-tag KEY=VALUE    Also list resources carrying this tag.
  --profile PROFILE       AWS CLI profile.
  -h, --help              Show this help and exit.

Read-only: lists only, never deletes.
Exit codes: 0 nothing left, 1 leftovers found or a query failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'aws-orphan-scan.sh --help' for usage." >&2
  exit 2
}

have() { command -v "$1" >/dev/null 2>&1; }

INSTALL_DIR=""
INFRA_ID=""
REGION=""
CLUSTER_ID=""
CLUSTER_NAME=""
CLUSTER_DOMAIN=""
BASE_DOMAIN=""
USER_TAG=""
PROFILE=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --dir) [ "$#" -ge 2 ] || die_usage "--dir needs a directory"; INSTALL_DIR="$2"; shift 2 ;;
    --infra-id) [ "$#" -ge 2 ] || die_usage "--infra-id needs a value"; INFRA_ID="$2"; shift 2 ;;
    --region) [ "$#" -ge 2 ] || die_usage "--region needs a value"; REGION="$2"; shift 2 ;;
    --cluster-id) [ "$#" -ge 2 ] || die_usage "--cluster-id needs a value"; CLUSTER_ID="$2"; shift 2 ;;
    --cluster-domain) [ "$#" -ge 2 ] || die_usage "--cluster-domain needs a value"; CLUSTER_DOMAIN="${2%.}"; shift 2 ;;
    --base-domain) [ "$#" -ge 2 ] || die_usage "--base-domain needs a value"; BASE_DOMAIN="${2%.}"; shift 2 ;;
    --user-tag) [ "$#" -ge 2 ] || die_usage "--user-tag needs KEY=VALUE"; USER_TAG="$2"; shift 2 ;;
    --profile) [ "$#" -ge 2 ] || die_usage "--profile needs a value"; PROFILE="$2"; shift 2 ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done

have aws || { echo "ERROR: aws CLI not found" >&2; exit 2; }

# json_get FILE EXPR - EXPR is a dot path such as .aws.region
json_get() {
  if have jq; then
    jq -r "$2 // empty" "$1"
  elif have python3; then
    python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
for k in sys.argv[2].strip(".").split("."):
    d = d.get(k, {}) if isinstance(d, dict) else {}
print(d if isinstance(d, str) else "")' "$1" "$2"
  else
    echo "ERROR: jq or python3 is needed to read metadata.json" >&2
    return 2
  fi
}

if [ -n "${INSTALL_DIR}" ]; then
  meta="${INSTALL_DIR%/}/metadata.json"
  [ -r "${meta}" ] || die_usage "cannot read ${meta}"
  INFRA_ID="${INFRA_ID:-$(json_get "${meta}" .infraID)}"
  CLUSTER_ID="${CLUSTER_ID:-$(json_get "${meta}" .clusterID)}"
  CLUSTER_NAME="$(json_get "${meta}" .clusterName)"
  REGION="${REGION:-$(json_get "${meta}" .aws.region)}"
  CLUSTER_DOMAIN="${CLUSTER_DOMAIN:-$(json_get "${meta}" .aws.clusterDomain)}"
fi
[ -n "${INFRA_ID}" ] || die_usage "--dir or --infra-id is required"
[ -n "${REGION}" ] || die_usage "--region is required (not found in metadata.json)"
case "${INFRA_ID}" in
  *[!A-Za-z0-9-]*) die_usage "infraID has unexpected characters: ${INFRA_ID}" ;;
esac
if [ -n "${USER_TAG}" ]; then
  case "${USER_TAG}" in *=*) ;; *) die_usage "--user-tag must be KEY=VALUE" ;; esac
fi

FOUND=0
ERRORS=0
section() { printf '\n== %s ==\n' "$*"; }
found() { FOUND=$((FOUND + 1)); printf 'LEFT  %s\n' "$*"; }
clean() { printf 'OK    %s\n' "$*"; }
qerr()  { ERRORS=$((ERRORS + 1)); printf 'ERROR %s\n' "$*"; }

# aws_ro SERVICE OPERATION [ARGS...] - read-only AWS CLI call.
aws_ro() {
  case "${2:-}" in
    get-*|list-*|describe-*) ;;
    *) echo "BUG: refusing non-read-only call: aws $1 ${2:-}" >&2; return 99 ;;
  esac
  if [ -n "${PROFILE}" ]; then
    aws --profile "${PROFILE}" "$@"
  else
    aws "$@"
  fi
}

# report LABEL OUTPUT - print each non-empty line of OUTPUT as a leftover.
report() {
  local label="$1" out="$2" line n=0
  while IFS= read -r line; do
    case "${line}" in ''|None) continue ;; esac
    found "${label}: ${line}"
    n=$((n + 1))
  done <<EOF
$(printf '%s\n' "${out}" | tr '\t' '\n')
EOF
  [ "${n}" -gt 0 ] || clean "${label}: none"
}

# scan LABEL CMD... - run a read-only query and report its output.
scan() {
  local label="$1" out; shift
  if out="$("$@" 2>/dev/null)"; then
    report "${label}" "${out}"
  else
    qerr "${label}: query failed (permission? region?)"
  fi
}

TAG_OWNED="kubernetes.io/cluster/${INFRA_ID}"
TAG_CAPA="sigs.k8s.io/cluster-api-provider-aws/cluster/${INFRA_ID}"

printf 'Scanning for leftovers of infraID %s in %s (read-only)\n' "${INFRA_ID}" "${REGION}"
[ -n "${CLUSTER_ID}" ] && printf 'clusterID %s\n' "${CLUSTER_ID}"
[ -n "${CLUSTER_DOMAIN}" ] && printf 'cluster domain %s\n' "${CLUSTER_DOMAIN}"

# ---- 1. Tagging API ----------------------------------------------------------
section "1. Tagged resources (Resource Groups Tagging API)"
tag_query() {
  aws_ro resourcegroupstaggingapi get-resources --region "$1" --tag-filters "$2" \
    --query 'ResourceTagMappingList[].ResourceARN' --output text
}
scan "tag ${TAG_OWNED} (${REGION})" tag_query "${REGION}" "Key=${TAG_OWNED},Values=owned"
scan "tag ${TAG_CAPA} (${REGION})" tag_query "${REGION}" "Key=${TAG_CAPA},Values=owned"
if [ -n "${CLUSTER_ID}" ]; then
  scan "tag openshiftClusterID (${REGION})" tag_query "${REGION}" "Key=openshiftClusterID,Values=${CLUSTER_ID}"
fi
if [ "${REGION}" != "us-east-1" ]; then
  # Global services (Route 53 hosted zones) report their tags in us-east-1.
  # verify: Route 53 hosted zone coverage of the Tagging API in us-east-1.
  scan "tag ${TAG_OWNED} (us-east-1, global services)" tag_query us-east-1 "Key=${TAG_OWNED},Values=owned"
fi
if [ -n "${USER_TAG}" ]; then
  scan "user tag ${USER_TAG} (${REGION})" tag_query "${REGION}" "Key=${USER_TAG%%=*},Values=${USER_TAG#*=}"
fi

# ---- 2. EC2 detail -----------------------------------------------------------
section "2. EC2 and VPC resources tagged ${TAG_OWNED}"
F_TAG="Name=tag:${TAG_OWNED},Values=owned"
scan "instances" aws_ro ec2 describe-instances --region "${REGION}" \
  --filters "${F_TAG}" Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].[InstanceId]' --output text
scan "volumes" aws_ro ec2 describe-volumes --region "${REGION}" --filters "${F_TAG}" \
  --query 'Volumes[].[VolumeId]' --output text
scan "elastic IPs" aws_ro ec2 describe-addresses --region "${REGION}" --filters "${F_TAG}" \
  --query 'Addresses[].[AllocationId]' --output text
scan "NAT gateways" aws_ro ec2 describe-nat-gateways --region "${REGION}" \
  --filter "${F_TAG}" Name=state,Values=pending,available,failed \
  --query 'NatGateways[].[NatGatewayId]' --output text
scan "VPCs" aws_ro ec2 describe-vpcs --region "${REGION}" --filters "${F_TAG}" \
  --query 'Vpcs[].[VpcId]' --output text
scan "network interfaces" aws_ro ec2 describe-network-interfaces --region "${REGION}" --filters "${F_TAG}" \
  --query 'NetworkInterfaces[].[NetworkInterfaceId]' --output text
scan "security groups" aws_ro ec2 describe-security-groups --region "${REGION}" --filters "${F_TAG}" \
  --query 'SecurityGroups[].[GroupId]' --output text

# ---- 3. Load balancers -------------------------------------------------------
section "3. Load balancers named ${INFRA_ID}-*"
scan "NLB/ALB (elbv2)" aws_ro elbv2 describe-load-balancers --region "${REGION}" \
  --query "LoadBalancers[?starts_with(LoadBalancerName, '${INFRA_ID}')].[LoadBalancerName]" --output text
printf 'INFO  Classic load balancers of the router have generated names; they appear in section 1 by tag.\n'

# ---- 4. IAM ------------------------------------------------------------------
section "4. IAM (global)"
prefixes="${INFRA_ID}"
[ -n "${CLUSTER_NAME}" ] && prefixes="${prefixes} ${CLUSTER_NAME}-"
for p in ${prefixes}; do
  scan "IAM roles ${p}* (name match, check ownership)" aws_ro iam list-roles \
    --query "Roles[?starts_with(RoleName, '${p}')].[RoleName]" --output text
  scan "IAM users ${p}* (name match, check ownership)" aws_ro iam list-users \
    --query "Users[?starts_with(UserName, '${p}')].[UserName]" --output text
  scan "IAM instance profiles ${p}* (name match, check ownership)" aws_ro iam list-instance-profiles \
    --query "InstanceProfiles[?starts_with(InstanceProfileName, '${p}')].[InstanceProfileName]" --output text
done
printf 'INFO  Manual/STS mode: OIDC provider, bucket and roles from ccoctl are removed with "ccoctl aws delete", not by destroy cluster.\n'

# ---- 5. Route 53 -------------------------------------------------------------
section "5. Route 53"
if [ -n "${CLUSTER_DOMAIN}" ]; then
  scan "hosted zones named ${CLUSTER_DOMAIN}" aws_ro route53 list-hosted-zones-by-name \
    --dns-name "${CLUSTER_DOMAIN}" \
    --query "HostedZones[?Name=='${CLUSTER_DOMAIN}.'].[Id]" --output text
  if [ -n "${BASE_DOMAIN}" ]; then
    zone_id="$(aws_ro route53 list-hosted-zones-by-name --dns-name "${BASE_DOMAIN}" --max-items 1 \
      --query "HostedZones[?Name=='${BASE_DOMAIN}.' && Config.PrivateZone==\`false\`].Id | [0]" --output text 2>/dev/null || true)"
    if [ -n "${zone_id}" ] && [ "${zone_id}" != "None" ]; then
      scan "records of ${CLUSTER_DOMAIN} in public zone ${BASE_DOMAIN}" aws_ro route53 list-resource-record-sets \
        --hosted-zone-id "${zone_id}" \
        --query "ResourceRecordSets[?ends_with(Name, '${CLUSTER_DOMAIN}.')].[Name]" --output text
    else
      qerr "public hosted zone ${BASE_DOMAIN} not found"
    fi
  else
    printf 'INFO  public zone records not checked (--base-domain DOMAIN)\n'
  fi
else
  printf 'INFO  Route 53 not checked (no cluster domain; use --dir or --cluster-domain)\n'
fi

printf '\naws-orphan-scan: %d leftover item(s), %d failed query(ies)\n' "${FOUND}" "${ERRORS}"
if [ "${FOUND}" -gt 0 ]; then
  printf 'Next: rerun "openshift-install destroy cluster --dir <dir>" with the same install dir,\n'
  printf 'then remove what remains by hand and check the bill (LAB-17-08).\n'
fi
[ "${FOUND}" -eq 0 ] && [ "${ERRORS}" -eq 0 ]
