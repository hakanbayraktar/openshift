#!/usr/bin/env bash
#
# aws-preflight.sh - read-only checks before an OpenShift IPI installation on
# AWS (LAB-17-02, LAB-17-03, LAB-17-04, LAB-17-05).
#
# Purpose:
#   1. tools      aws CLI, openshift-install (version), dig, jq/python3
#   2. identity   aws sts get-caller-identity (account ID masked by default);
#                 warns when the root user is used
#   3. region     the region exists and is enabled; available zones
#   4. instances  the chosen instance types are offered in the region; vCPUs
#   5. DNS        a PUBLIC Route 53 hosted zone exists for the base domain,
#                 the public NS delegation matches it, and (with
#                 --cluster-name) no records of an old cluster remain
#   6. quotas     Service Quotas for vCPU (standard instances), Elastic IPs,
#                 VPCs, NAT gateways per zone, internet gateways, compared
#                 with current usage and what the installation needs
#   7. inputs     pull secret file is valid JSON with registry entries
#                 (content never printed), SSH public key file looks right
#
# Usage:
#   aws-preflight.sh --region REGION --base-domain DOMAIN [options]
#   aws-preflight.sh --help
#
# READ-ONLY: every AWS call goes through a guard that only allows get-*,
# list-* and describe-* operations. It never creates, changes or deletes an
# AWS resource and never requests a quota increase.
#
# Requirements: aws CLI v2 with credentials for the target account
# (AWS_PROFILE / --profile or environment variables); jq or python3.
#
# Exit codes: 0 no failed check (warnings allowed), 1 at least one check
#             failed, 2 usage error or missing prerequisite.

set -euo pipefail

# Never open a pager for AWS CLI output.
export AWS_PAGER=""

usage() {
  cat <<'EOF'
aws-preflight.sh - read-only AWS checks before "openshift-install create cluster"

Usage:
  aws-preflight.sh --region REGION --base-domain DOMAIN [options]

Required:
  --region REGION            AWS region of the cluster, e.g. eu-central-1.
  --base-domain DOMAIN       baseDomain of install-config.yaml; needs a public
                             Route 53 hosted zone in this account.

Options:
  --cluster-name NAME        Also check that no api.NAME.DOMAIN / *.apps records
                             are left in the zone from an earlier cluster.
  --profile PROFILE          AWS CLI profile (default: AWS_PROFILE or default).
  --control-plane-type TYPE  Default m6i.xlarge (also used for the bootstrap).
  --compute-type TYPE        Default m6i.xlarge.
  --control-plane-replicas N Default 3.
  --compute-replicas N       Default 3.
  --zones N                  Availability zones the cluster will use (one NAT
                             gateway + one Elastic IP each). Default: number of
                             available zones in the region.
  --pull-secret FILE         Check the pull secret file (never printed).
  --ssh-key FILE             Check the SSH PUBLIC key file (.pub).
  --show-account             Print the account ID unmasked.
  -h, --help                 Show this help and exit.

Read-only: only get-*, list-* and describe-* AWS calls are allowed.
Exit codes: 0 no failed check (warnings allowed), 1 a check failed, 2 usage error.
EOF
}

die_usage() {
  echo "ERROR: $*" >&2
  echo "Run 'aws-preflight.sh --help' for usage." >&2
  exit 2
}

REGION=""
BASE_DOMAIN=""
CLUSTER_NAME=""
PROFILE=""
CP_TYPE="m6i.xlarge"
COMPUTE_TYPE="m6i.xlarge"
CP_REPLICAS=3
COMPUTE_REPLICAS=3
ZONES=""
PULL_SECRET_FILE=""
SSH_KEY_FILE=""
SHOW_ACCOUNT=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --region) [ "$#" -ge 2 ] || die_usage "--region needs a value"; REGION="$2"; shift 2 ;;
    --base-domain) [ "$#" -ge 2 ] || die_usage "--base-domain needs a value"; BASE_DOMAIN="${2%.}"; shift 2 ;;
    --cluster-name) [ "$#" -ge 2 ] || die_usage "--cluster-name needs a value"; CLUSTER_NAME="$2"; shift 2 ;;
    --profile) [ "$#" -ge 2 ] || die_usage "--profile needs a value"; PROFILE="$2"; shift 2 ;;
    --control-plane-type) [ "$#" -ge 2 ] || die_usage "--control-plane-type needs a value"; CP_TYPE="$2"; shift 2 ;;
    --compute-type) [ "$#" -ge 2 ] || die_usage "--compute-type needs a value"; COMPUTE_TYPE="$2"; shift 2 ;;
    --control-plane-replicas) [ "$#" -ge 2 ] || die_usage "--control-plane-replicas needs a number"; CP_REPLICAS="$2"; shift 2 ;;
    --compute-replicas) [ "$#" -ge 2 ] || die_usage "--compute-replicas needs a number"; COMPUTE_REPLICAS="$2"; shift 2 ;;
    --zones) [ "$#" -ge 2 ] || die_usage "--zones needs a number"; ZONES="$2"; shift 2 ;;
    --pull-secret) [ "$#" -ge 2 ] || die_usage "--pull-secret needs a file"; PULL_SECRET_FILE="$2"; shift 2 ;;
    --ssh-key) [ "$#" -ge 2 ] || die_usage "--ssh-key needs a file"; SSH_KEY_FILE="$2"; shift 2 ;;
    --show-account) SHOW_ACCOUNT=1; shift ;;
    *) die_usage "unknown argument: $1" ;;
  esac
done
[ -n "${REGION}" ] || die_usage "--region is required"
[ -n "${BASE_DOMAIN}" ] || die_usage "--base-domain is required"
for n in "${CP_REPLICAS}" "${COMPUTE_REPLICAS}" ${ZONES:+"${ZONES}"}; do
  case "${n}" in ''|*[!0-9]*) die_usage "replica and zone counts must be whole numbers" ;; esac
done

PASS=0; WARN=0; FAIL=0
pass() { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$*"; }
warn() { WARN=$((WARN + 1)); printf 'WARN  %s\n' "$*"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$*"; }
info() { printf 'INFO  %s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

mask() {
  if [ "${SHOW_ACCOUNT}" -eq 1 ]; then
    cat
  else
    sed 's/[0-9]\{8\}\([0-9]\{4\}\)/********\1/g'
  fi
}

# aws_ro SERVICE OPERATION [ARGS...] - run a read-only AWS CLI call.
# Refuses anything that is not get-*, list-* or describe-*.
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

# quota SERVICE CODE - print "<value>|<quota name>" (applied value, falling
# back to the AWS default value).
quota() {
  local out
  if out="$(aws_ro service-quotas get-service-quota --region "${REGION}" \
      --service-code "$1" --quota-code "$2" \
      --query 'Quota.[Value,QuotaName]' --output text 2>/dev/null)"; then
    :
  elif out="$(aws_ro service-quotas get-aws-default-service-quota --region "${REGION}" \
      --service-code "$1" --quota-code "$2" \
      --query 'Quota.[Value,QuotaName]' --output text 2>/dev/null)"; then
    :
  else
    return 1
  fi
  printf '%s\n' "${out}" | awk -F'\t' '{printf "%d|%s\n", $1, $2}'
}

# check_quota LABEL SERVICE CODE EXPECTED_NAME_PART NEED USED
check_quota() {
  local label="$1" svc="$2" code="$3" expect="$4" need="$5" used="$6" q value name
  if ! q="$(quota "${svc}" "${code}")"; then
    warn "quota ${label} (${svc}/${code}): cannot read (servicequotas:GetServiceQuota permission?)"
    return 0
  fi
  value="${q%%|*}"; name="${q#*|}"
  # Quota codes are hard-coded; show the name AWS returns so a wrong code is
  # visible. verify: codes against "aws service-quotas list-service-quotas".
  case "${name}" in
    *"${expect}"*) ;;
    *) warn "quota code ${code} returned '${name}', expected a name containing '${expect}'" ;;
  esac
  if [ -z "${used}" ]; then
    if [ "${value}" -ge "${need}" ]; then
      pass "quota ${label}: ${value} (need at least ${need})"
    else
      fail "quota ${label}: ${value} < ${need} needed (request an increase in Service Quotas)"
    fi
  else
    if [ $((value - used)) -ge "${need}" ]; then
      pass "quota ${label}: ${value}, used ${used}, free $((value - used)), need ${need}"
    else
      fail "quota ${label}: ${value}, used ${used}, free $((value - used)) < ${need} needed"
    fi
  fi
}

# ---- 1. Tools ----------------------------------------------------------------
section "1. Tools"
if have aws; then
  pass "aws CLI: $(aws --version 2>&1 | head -n 1)"
else
  echo "ERROR: aws CLI not found (AWS CLI v2 is required)" >&2
  exit 2
fi
if have openshift-install; then
  pass "openshift-install: $(openshift-install version 2>/dev/null | head -n 1)"
else
  warn "openshift-install not found in PATH"
fi
if have dig; then
  pass "dig available"
else
  warn "dig not found; NS delegation not checked (bind-utils)"
fi
JSON_TOOL=""
if have python3; then JSON_TOOL="python3"; elif have jq; then JSON_TOOL="jq"; fi
if [ -n "${JSON_TOOL}" ]; then
  pass "JSON parser: ${JSON_TOOL}"
else
  warn "neither python3 nor jq found; pull secret not checked"
fi

# ---- 2. Identity -------------------------------------------------------------
section "2. Identity"
if arn="$(aws_ro sts get-caller-identity --query Arn --output text 2>/dev/null)"; then
  pass "credentials work: $(printf '%s' "${arn}" | mask)"
  case "${arn}" in
    *":root") warn "you are using the account root user; use an IAM identity (LAB-17-02)" ;;
  esac
else
  fail "aws sts get-caller-identity failed (no credentials, expired session or wrong profile)"
  printf '\naws-preflight: stopped early: %d passed, %d warnings, %d failed\n' "${PASS}" "${WARN}" "${FAIL}"
  exit 1
fi

# ---- 3. Region ---------------------------------------------------------------
section "3. Region ${REGION}"
if aws_ro ec2 describe-regions --region "${REGION}" --region-names "${REGION}" \
     --query 'Regions[0].RegionName' --output text >/dev/null 2>&1; then
  pass "region ${REGION} is enabled for this account"
else
  fail "region ${REGION} unknown or not enabled"
fi
az_list="$(aws_ro ec2 describe-availability-zones --region "${REGION}" \
  --filters Name=state,Values=available Name=zone-type,Values=availability-zone \
  --query 'AvailabilityZones[].ZoneName' --output text 2>/dev/null | tr '\t' ' ' || true)"
az_count="$(printf '%s\n' "${az_list}" | wc -w | tr -d ' ')"
info "available zones (${az_count}): ${az_list}"
[ -n "${ZONES}" ] || ZONES="${az_count}"
info "planning with ${ZONES} zone(s): one NAT gateway and one Elastic IP per zone"

# ---- 4. Instance types -------------------------------------------------------
section "4. Instance types"
vcpus_of() {
  aws_ro ec2 describe-instance-types --region "${REGION}" --instance-types "$1" \
    --query 'InstanceTypes[0].VCpuInfo.DefaultVCpus' --output text 2>/dev/null || true
}
for t in "${CP_TYPE}" "${COMPUTE_TYPE}"; do
  offered="$(aws_ro ec2 describe-instance-type-offerings --region "${REGION}" --location-type region \
    --filters "Name=instance-type,Values=${t}" --query 'length(InstanceTypeOfferings)' --output text 2>/dev/null || echo 0)"
  if [ "${offered}" -ge 1 ] 2>/dev/null; then
    pass "${t} is offered in ${REGION}"
  else
    fail "${t} is not offered in ${REGION}"
  fi
done
cp_vcpu="$(vcpus_of "${CP_TYPE}")"
compute_vcpu="$(vcpus_of "${COMPUTE_TYPE}")"
case "${cp_vcpu}${compute_vcpu}" in
  *[!0-9]*|'') need_vcpu=""; warn "cannot read vCPU counts of the instance types" ;;
  *)
    # bootstrap (same type as the control plane, verify) + control plane + compute
    need_vcpu=$(( cp_vcpu + CP_REPLICAS * cp_vcpu + COMPUTE_REPLICAS * compute_vcpu ))
    info "vCPUs needed during installation: bootstrap ${cp_vcpu} + control plane ${CP_REPLICAS}x${cp_vcpu} + compute ${COMPUTE_REPLICAS}x${compute_vcpu} = ${need_vcpu}"
    ;;
esac

# ---- 5. DNS ------------------------------------------------------------------
section "5. Route 53 public hosted zone for ${BASE_DOMAIN}"
zone_line="$(aws_ro route53 list-hosted-zones-by-name --dns-name "${BASE_DOMAIN}" --max-items 1 \
  --query 'HostedZones[0].[Id,Name,Config.PrivateZone]' --output text 2>/dev/null || true)"
zone_id="$(printf '%s' "${zone_line}" | awk -F'\t' '{print $1}')"
zone_name="$(printf '%s' "${zone_line}" | awk -F'\t' '{print $2}')"
zone_private="$(printf '%s' "${zone_line}" | awk -F'\t' '{print $3}')"
if [ "${zone_name}" = "${BASE_DOMAIN}." ] && [ "${zone_private}" = "False" ]; then
  pass "public hosted zone ${zone_name} (${zone_id##*/})"
  ns_r53="$(aws_ro route53 get-hosted-zone --id "${zone_id}" --query 'DelegationSet.NameServers' --output text 2>/dev/null \
    | tr '\t' '\n' | sed 's/\.$//' | sort || true)"
  if have dig; then
    ns_pub="$(dig +short NS "${BASE_DOMAIN}" 2>/dev/null | sed 's/\.$//' | sort || true)"
    if [ -n "${ns_pub}" ] && [ "${ns_pub}" = "${ns_r53}" ]; then
      pass "public NS delegation matches the Route 53 zone"
    else
      fail "public NS for ${BASE_DOMAIN} [$(printf '%s' "${ns_pub}" | tr '\n' ' ')] != Route 53 [$(printf '%s' "${ns_r53}" | tr '\n' ' ')] (delegation missing or not propagated)"
    fi
  fi
  if [ -n "${CLUSTER_NAME}" ]; then
    left="$(aws_ro route53 list-resource-record-sets --hosted-zone-id "${zone_id}" \
      --query "ResourceRecordSets[?ends_with(Name, '${CLUSTER_NAME}.${BASE_DOMAIN}.')].Name" --output text 2>/dev/null || true)"
    if [ -z "${left}" ] || [ "${left}" = "None" ]; then
      pass "no records for ${CLUSTER_NAME}.${BASE_DOMAIN} in the zone"
    else
      fail "records of an earlier cluster remain: ${left} (run aws-orphan-scan.sh)"
    fi
  fi
elif [ "${zone_name}" = "${BASE_DOMAIN}." ]; then
  fail "hosted zone ${zone_name} is PRIVATE; IPI with publish External needs a public zone"
else
  fail "no hosted zone named ${BASE_DOMAIN}. in this account (first match: '${zone_name:-none}')"
fi

# ---- 6. Quotas ---------------------------------------------------------------
section "6. Service Quotas in ${REGION}"
# Usage figures come from describe-* calls; quotas from Service Quotas.
# Approximation: instance families starting with A, C, D, H, I, M, R, T, Z
# count against the standard vCPU quota.
if instances="$(aws_ro ec2 describe-instances --region "${REGION}" \
     --filters Name=instance-state-name,Values=pending,running \
     --query 'Reservations[].Instances[].[InstanceType,CpuOptions.CoreCount,CpuOptions.ThreadsPerCore]' \
     --output text 2>/dev/null)"; then
  used_vcpu="$(printf '%s\n' "${instances}" | awk '$1 ~ /^[acdhimrtz]/ {s += $2 * $3} END {print s + 0}')"
else
  used_vcpu=""
fi
used_eip="$(aws_ro ec2 describe-addresses --region "${REGION}" --query 'length(Addresses)' --output text 2>/dev/null || echo "")"
used_vpc="$(aws_ro ec2 describe-vpcs --region "${REGION}" --query 'length(Vpcs)' --output text 2>/dev/null || echo "")"
used_igw="$(aws_ro ec2 describe-internet-gateways --region "${REGION}" --query 'length(InternetGateways)' --output text 2>/dev/null || echo "")"
if [ -n "${need_vcpu}" ]; then
  check_quota "running on-demand standard instances (vCPU)" ec2 L-1216C47A "Standard" "${need_vcpu}" "${used_vcpu}"
fi
check_quota "Elastic IP addresses" ec2 L-0263D0A3 "Elastic IP" "${ZONES}" "${used_eip}"
check_quota "VPCs per region" vpc L-F678F1CE "VPCs per Region" 1 "${used_vpc}"
check_quota "internet gateways per region" vpc L-A4707A72 "Internet gateways" 1 "${used_igw}"
check_quota "NAT gateways per zone" vpc L-FE5A380F "NAT gateways" 1 ""
info "load balancers, S3 buckets, security groups and network interfaces are also used; see the quota checklist (LAB-17-04)"

# ---- 7. Inputs ---------------------------------------------------------------
section "7. Installation inputs"
if [ -n "${PULL_SECRET_FILE}" ]; then
  if [ ! -r "${PULL_SECRET_FILE}" ]; then
    fail "pull secret file not readable: ${PULL_SECRET_FILE}"
  else
    if [ -n "$(find "${PULL_SECRET_FILE}" -perm -o=r 2>/dev/null)" ]; then
      warn "pull secret file is world-readable (chmod 600 ${PULL_SECRET_FILE})"
    fi
    registries=""
    if [ "${JSON_TOOL}" = "python3" ]; then
      registries="$(python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
print(" ".join(sorted(d.get("auths", {}).keys())))' "${PULL_SECRET_FILE}" 2>/dev/null || echo "__invalid__")"
    elif [ "${JSON_TOOL}" = "jq" ]; then
      registries="$(jq -r '(.auths // {}) | keys | join(" ")' "${PULL_SECRET_FILE}" 2>/dev/null || echo "__invalid__")"
    fi
    case "${registries}" in
      __invalid__) fail "pull secret is not valid JSON" ;;
      '') [ -n "${JSON_TOOL}" ] && fail "pull secret has no registry entries" ;;
      *) pass "pull secret is valid JSON; registries: ${registries}" ;;
    esac
  fi
else
  info "pull secret not checked (--pull-secret FILE)"
fi
if [ -n "${SSH_KEY_FILE}" ]; then
  if [ ! -r "${SSH_KEY_FILE}" ]; then
    fail "SSH key file not readable: ${SSH_KEY_FILE}"
  elif grep -q 'PRIVATE KEY' "${SSH_KEY_FILE}"; then
    fail "${SSH_KEY_FILE} is a PRIVATE key; install-config.yaml needs the .pub file"
  elif head -n 1 "${SSH_KEY_FILE}" | grep -Eq '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp[0-9]+) '; then
    pass "SSH public key: $(awk '{print $1}' "${SSH_KEY_FILE}")"
  else
    fail "${SSH_KEY_FILE} does not look like an OpenSSH public key"
  fi
else
  info "SSH key not checked (--ssh-key FILE)"
fi

printf '\naws-preflight: %d passed, %d warnings, %d failed\n' "${PASS}" "${WARN}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
