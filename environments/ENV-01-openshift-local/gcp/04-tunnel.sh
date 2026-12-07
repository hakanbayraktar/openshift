#!/usr/bin/env bash
# 04-tunnel.sh - open an SSH SOCKS5 tunnel to the OpenShift Local host VM.
# Runs on your computer (local gcloud) or in Google Cloud Shell.
# Creates no cloud resources and opens no firewall ports; it only holds an
# SSH session open until you press Ctrl+C.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: 04-tunnel.sh [--port N] [--print-only] [--config PATH] [--help]

Opens 'gcloud compute ssh VM -- -D 127.0.0.1:PORT -N' (through IAP when
SSH_SOURCE_RANGE is the IAP range) and prints how to point oc and a browser
at the SOCKS5 proxy. The proxy listens on 127.0.0.1 only.

DNS names *.crc.testing and *.apps-crc.testing are resolved on the VM, so
the client must use remote DNS through the proxy (socks5h / "Proxy DNS when
using SOCKS v5").

Options:
  --port N        local SOCKS port (default: SOCKS_PORT from config, 1080)
  --print-only    print the instructions and the command, do not connect
  --config PATH   use another config file (default: ./config.env)
  -h, --help      show this help
EOF
}

PORT=""
PRINT_ONLY=0
CFG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --port) [ $# -ge 2 ] || die "--port needs a number"; PORT="$2"; shift 2 ;;
    --print-only) PRINT_ONLY=1; shift ;;
    --config) [ $# -ge 2 ] || die "--config needs a path"; CFG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

require_gcloud
load_config "$CFG"
PORT="${PORT:-$SOCKS_PORT}"
printf '%s' "$PORT" | grep -Eq '^[0-9]{2,5}$' || die "Invalid port: $PORT"

header "Using the tunnel"
cat <<EOF
While the tunnel runs, the SOCKS5 proxy is socks5h://127.0.0.1:$PORT

oc (one command, all contexts):
  HTTPS_PROXY=socks5h://127.0.0.1:$PORT oc login -u developer https://api.crc.testing:6443

oc (only the CRC cluster entry in your kubeconfig, after the first login):
  oc config set clusters.api-crc-testing:6443.proxy-url socks5h://127.0.0.1:$PORT
  # or edit ~/.kube/config:
  #   clusters:
  #   - cluster:
  #       server: https://api.crc.testing:6443
  #       proxy-url: socks5h://127.0.0.1:$PORT
  # TODO(verify): cluster entry name written by 'oc login' (check: oc config get-clusters).
  # TODO(verify): oc honours socks5h in proxy-url and HTTPS_PROXY, including the
  # OAuth redirect to oauth-openshift.apps-crc.testing during 'oc login'.
  # The Kubernetes docs describe socks5/socks5h for kubectl; oc was not tested.

Browser (Firefox recommended, use a separate profile):
  Settings > Network Settings > Manual proxy configuration
    SOCKS Host 127.0.0.1   Port $PORT   SOCKS v5
    [x] Proxy DNS when using SOCKS v5
  Then open https://console-openshift-console.apps-crc.testing
  The console uses a self-signed certificate; your browser will warn about it.
  TODO(verify): console and OAuth login through the SOCKS proxy were not tested.

Passwords: run 'crc console --credentials' ON THE VM when you need them.
Do not paste them into chat, tickets, screenshots or logs.
EOF

if is_cloud_shell; then
  warn "You are in Cloud Shell. The proxy will listen inside the Cloud Shell VM, so only tools running in Cloud Shell (e.g. an oc binary you download there) can use it. The browser on your own computer cannot."
  info "      For browser access, run this script on your computer with a local gcloud install."
fi

SSH_ARGS=(-- -D "127.0.0.1:$PORT" -N -q -o ExitOnForwardFailure=yes -o ServerAliveInterval=30)
header "Command"
if use_iap; then
  printf '%q ' gcloud --project="$PROJECT_ID" compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap "${SSH_ARGS[@]}"; echo
else
  printf '%q ' gcloud --project="$PROJECT_ID" compute ssh "$VM_NAME" --zone="$ZONE" "${SSH_ARGS[@]}"; echo
fi

if [ "$PRINT_ONLY" -eq 1 ]; then
  exit 0
fi

STATUS="$(vm_status)"
[ "$STATUS" = "RUNNING" ] || die "VM $VM_NAME is not running (status: ${STATUS:-not found}). Start it with ./06-start-vm.sh --yes"

if command -v lsof >/dev/null 2>&1 && lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  die "Local port $PORT is already in use. Close the other tunnel or use --port."
fi

info "Opening the tunnel. Press Ctrl+C to close it."
vm_ssh "${SSH_ARGS[@]}"
