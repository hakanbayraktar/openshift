#!/usr/bin/env bash
#
# cluster-anatomy.sh - read-only component map of an OpenShift cluster (M09).
#
# Purpose:
#   Optional summary for module M09 (OpenShift architecture), README section
#   10. After the labs were done by hand (LAB-09-01, LAB-09-03, LAB-09-04),
#   this prints the same facts in one report:
#     version   ClusterVersion: version, channel, conditions
#     operators the control plane ClusterOperators (kube-apiserver, etcd,
#               kube-scheduler, kube-controller-manager, openshift-apiserver,
#               authentication, openshift-controller-manager)
#     pods      running Pods per control plane operand namespace with owner
#               kind (Node = static Pod, ReplicaSet = Deployment), revision
#               label and node
#     leases    leader election Leases (kube-scheduler, kube-controller-manager)
#               and node heartbeat Leases (kube-node-lease)
#     nodes     nodes and MachineConfigPools
#
# Usage:
#   cluster-anatomy.sh [options]
#   cluster-anatomy.sh --help
#
# Read-only: the script only runs "oc whoami", "oc auth can-i" and "oc get".
# It never creates, changes or deletes objects, never runs "oc debug" or
# "oc adm" and never prints tokens or Secrets. Cluster-wide read rights are
# needed (kubeadmin, or a user with the cluster-reader role); sections the
# user cannot read are reported as "not visible".
#
# Requirements: oc. Works with bash 3.2 (macOS) and later.

set -euo pipefail

CONTEXT=""
SECTIONS="version operators pods leases nodes"
OC="${OC:-oc}"

# Control plane operand namespaces (README 5 / LAB-09-01 component table).
OPERAND_NAMESPACES="openshift-kube-apiserver openshift-etcd openshift-kube-scheduler openshift-kube-controller-manager openshift-apiserver openshift-oauth-apiserver openshift-authentication openshift-controller-manager"
CONTROL_PLANE_COS="kube-apiserver etcd kube-scheduler kube-controller-manager openshift-apiserver authentication openshift-controller-manager"

usage() {
  cat <<'EOF'
cluster-anatomy.sh - read-only component map of an OpenShift cluster (M09)

Usage:
  cluster-anatomy.sh [options]

Options:
      --section NAME   Print only one section: version, operators, pods,
                       leases or nodes (repeatable; default: all).
      --context CTX    kubeconfig context to use (default: current context).
  -h, --help           Show this help.

Environment:
  OC                   oc binary to use (default: oc).

Exit codes:
  0  report printed (sections you cannot read are marked "not visible")
  1  oc not found, not logged in or the cluster is unreachable
  2  usage error

Read-only: only "oc whoami", "oc auth can-i" and "oc get" are run.
EOF
}

need_value() {
  [ $# -ge 2 ] && [ -n "$2" ] || { echo "error: $1 needs a value" >&2; exit 2; }
}

CHOSEN=""
while [ $# -gt 0 ]; do
  case "$1" in
    --section)
      need_value "$@"
      case "$2" in
        version|operators|pods|leases|nodes) CHOSEN="${CHOSEN}${2} " ;;
        *) echo "error: unknown section: $2 (version, operators, pods, leases, nodes)" >&2; exit 2 ;;
      esac
      shift 2 ;;
    --context) need_value "$@"; CONTEXT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done
[ -z "$CHOSEN" ] || SECTIONS="$CHOSEN"

oc_cmd() {
  if [ -n "$CONTEXT" ]; then
    "$OC" --context "$CONTEXT" "$@"
  else
    "$OC" "$@"
  fi
}

# show TITLE CMD... -> run a read-only oc get, indent its output
show() {
  local title="$1" out
  shift
  echo "-- ${title}"
  if out="$(oc_cmd "$@" 2>&1)"; then
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | sed 's/^/  /'
    else
      echo "  (none)"
    fi
  else
    echo "  not visible or not found: $(printf '%s\n' "$out" | head -n 1)"
  fi
}

if ! command -v "$OC" >/dev/null 2>&1; then
  echo "error: oc not found on PATH (ENV-01 VM: run 'eval \$(crc oc-env)')" >&2
  exit 1
fi
if ! USER_NAME="$(oc_cmd whoami 2>/dev/null)"; then
  echo "error: not logged in (oc login) or the cluster is unreachable" >&2
  exit 1
fi
SERVER="$(oc_cmd whoami --show-server 2>/dev/null || true)"

echo "== M09 cluster anatomy (read-only) =="
echo "INFO  user: ${USER_NAME}"
echo "INFO  API server: ${SERVER:-unknown}"
READ_ALL="$(oc_cmd auth can-i list pods --all-namespaces 2>/dev/null || true)"
if [ "$(printf '%s\n' "$READ_ALL" | head -n 1)" != "yes" ]; then
  echo "WARN  ${USER_NAME} cannot list Pods in all namespaces; most sections will be 'not visible' (use kubeadmin)"
fi

for section in $SECTIONS; do
  case "$section" in
    version)
      echo
      echo "== ClusterVersion =="
      show "version, channel" get clusterversion version \
        -o 'custom-columns=VERSION:.status.desired.version,CHANNEL:.spec.channel,CLUSTER-ID:.spec.clusterID'
      show "conditions" get clusterversion version \
        -o 'jsonpath={range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
      ;;
    operators)
      echo
      echo "== Control plane ClusterOperators =="
      # shellcheck disable=SC2086  # word splitting of the name list is intended
      show "oc get co (control plane)" get clusteroperators $CONTROL_PLANE_COS
      show "Available / Degraded of every ClusterOperator" get clusteroperators \
        -o 'jsonpath={range .items[*]}{.metadata.name}{" Available="}{.status.conditions[?(@.type=="Available")].status}{" Degraded="}{.status.conditions[?(@.type=="Degraded")].status}{"\n"}{end}'
      ;;
    pods)
      echo
      echo "== Control plane Pods by namespace (Running only) =="
      echo "   OWNER: Node = static Pod (kubelet), ReplicaSet = Deployment"
      for ns in $OPERAND_NAMESPACES; do
        show "$ns" get pods -n "$ns" --field-selector=status.phase=Running \
          -o 'custom-columns=POD:.metadata.name,OWNER:.metadata.ownerReferences[0].kind,REVISION:.metadata.labels.revision,NODE:.spec.nodeName'
      done
      ;;
    leases)
      echo
      echo "== Leases =="
      show "kube-scheduler leader (openshift-kube-scheduler)" get lease kube-scheduler -n openshift-kube-scheduler \
        -o 'custom-columns=LEASE:.metadata.name,HOLDER:.spec.holderIdentity,RENEWED:.spec.renewTime'
      show "kube-controller-manager leader (kube-system)" get lease kube-controller-manager -n kube-system \
        -o 'custom-columns=LEASE:.metadata.name,HOLDER:.spec.holderIdentity,RENEWED:.spec.renewTime'
      show "node heartbeats (kube-node-lease)" get lease -n kube-node-lease \
        -o 'custom-columns=LEASE:.metadata.name,HOLDER:.spec.holderIdentity,RENEWED:.spec.renewTime'
      ;;
    nodes)
      echo
      echo "== Nodes and MachineConfigPools =="
      show "nodes" get nodes -o wide
      show "MachineConfigPools" get machineconfigpools
      ;;
  esac
done

echo
echo "== Done (read-only; nothing was changed) =="
exit 0
