#!/usr/bin/env bash
# 30-start-crc.sh - start the OpenShift Local cluster with a pull secret file.
# Runs ON THE VM as the same normal user that ran 20-install-crc.sh (never as root).
# Without --yes it only runs the checks. The pull secret content is never printed.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: 30-start-crc.sh PULL_SECRET_FILE [--yes] [--help]
       30-start-crc.sh --pull-secret PULL_SECRET_FILE [--yes]

Checks (always):
  - not root; crc installed; 'libvirt' group active in this session
  - pull secret file exists, is a regular file owned by you, mode 600 or 400,
    is valid JSON (checked without printing it), and is not inside a git
    working tree

With --yes:
  - crc start -p PULL_SECRET_FILE   (skipped if the cluster is already running)
  - crc status

Get the pull secret from https://console.redhat.com/openshift/create/local
(Red Hat account required). Never store it in a repository.

WARNING: 'crc start' prints the kubeadmin password at the end, and
'crc console --credentials' prints both passwords. Do not redirect this
output to a file, do not paste it anywhere, and mask it in screenshots.

Options:
  --pull-secret PATH   path to the pull secret file (or give it as the first argument)
  --yes                start the cluster
  -h, --help           show this help
EOF
}

info() { printf '%s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

APPLY=0
PULL_SECRET=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --pull-secret) [ $# -ge 2 ] || die "--pull-secret needs a path"; PULL_SECRET="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) usage >&2; die "Unknown argument: $1" ;;
    *) [ -z "$PULL_SECRET" ] || die "Only one pull secret path allowed"; PULL_SECRET="$1"; shift ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "Do not run as root. Use the normal user that installed crc."
[ -n "$PULL_SECRET" ] || { usage >&2; die "Pull secret path is required."; }

export PATH="$HOME/.local/bin:$PATH"
command -v crc >/dev/null 2>&1 || die "crc not found. Run ./20-install-crc.sh --yes first."
if [ -L "$HOME/.local/bin/crc" ]; then info "Active crc: $(readlink "$HOME/.local/bin/crc") (switch with ./25-switch-crc-version.sh)"; fi

echo "== Session =="
if id -nG | tr ' ' '\n' | grep -qx libvirt; then
  ok "'libvirt' group is active in this session"
else
  die "'libvirt' group is not active in this session. Log out, SSH in again, and rerun."
fi

echo "== Pull secret checks (content is never shown) =="
[ -e "$PULL_SECRET" ] || die "File not found: $PULL_SECRET"
if [ ! -f "$PULL_SECRET" ] || [ -L "$PULL_SECRET" ]; then
  die "Not a regular file (symlinks are rejected): $PULL_SECRET"
fi
OWNER="$(stat -c %U "$PULL_SECRET")"
MODE="$(stat -c %a "$PULL_SECRET")"
[ "$OWNER" = "$(id -un)" ] || die "File is owned by '$OWNER', not by you. Copy it into your home directory."
case "$MODE" in
  600|400) ok "Permissions $MODE" ;;
  *) die "Permissions are $MODE. Restrict them first: chmod 600 $PULL_SECRET" ;;
esac
[ -s "$PULL_SECRET" ] || die "File is empty: $PULL_SECRET"
if command -v python3 >/dev/null 2>&1; then
  # Parses the JSON and reports only success or failure; the content is not echoed.
  if python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if isinstance(d,dict) and "auths" in d else 1)' "$PULL_SECRET" >/dev/null 2>&1; then
    ok "Valid JSON with an 'auths' key"
  else
    die "File is not a valid pull secret JSON (expected an object with 'auths'). Download it again."
  fi
else
  warn "python3 not found; JSON format not checked."
fi
SECRET_DIR="$(cd "$(dirname "$PULL_SECRET")" && pwd)"
if command -v git >/dev/null 2>&1 && git -C "$SECRET_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  die "The pull secret is inside a git working tree ($SECRET_DIR). Move it out, e.g. to ~/pull-secret.txt."
fi
ok "Not inside a git working tree"

echo "== Current state =="
# 'crc status' exits non-zero when no instance exists; that is fine here.
STATUS_OUT="$(crc status 2>&1 || true)"
# Text format from cmd/crc/cmd/status.go v2.65.0: "<Preset>:<tab>Running (v<version>)".
# TODO(verify): preset display name is "OpenShift" for the openshift preset.
if printf '%s\n' "$STATUS_OUT" | grep -Eq '^OpenShift:[[:space:]]+Running'; then
  ALREADY=1
  ok "Cluster is already running"
else
  ALREADY=0
  info "Cluster is not running yet."
fi

if [ "$APPLY" -ne 1 ]; then
  info ""
  info "Checks only. Run again with --yes to start the cluster."
  exit 0
fi

if [ "$ALREADY" -eq 0 ]; then
  echo "== crc start =="
  warn "The end of the 'crc start' output contains the kubeadmin password. Do not log, share or screenshot it."
  info "Starting takes at least four minutes; on nested virtualization expect longer."
  crc start -p "$PULL_SECRET"
fi

echo "== crc status =="
crc status || true

cat <<'EOF'

== Next steps ==
On the VM:
  eval $(crc oc-env)                       # puts the bundled oc in PATH
  oc login -u developer https://api.crc.testing:6443
  crc console --credentials                # prints passwords to YOUR terminal only; do not log or share

From your computer (or Cloud Shell), in a separate terminal:
  ./04-tunnel.sh                           # SSH SOCKS5 tunnel; ports 80/443/6443 stay closed

Before stopping the VM: crc stop   (05-stop-vm.sh does this for you)
Optional cluster monitoring (needs >= 14336 MiB for the CRC instance; cannot be
turned off later without 'crc delete'): crc config set enable-cluster-monitoring true
See the crc.dev "Administrative tasks" page before enabling it.
EOF
