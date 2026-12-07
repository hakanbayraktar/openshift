#!/usr/bin/env bash
# 25-switch-crc-version.sh - switch the active OpenShift Local (crc) version on the VM.
# Runs ON THE VM as the normal user that installed crc (never as root).
# DESTRUCTIVE for cluster state: the current CRC instance is deleted.
# Without --yes it only prints the plan.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: 25-switch-crc-version.sh VERSION [--yes] [--cleanup] [--clear-cache] [--help]

Switches ~/.local/bin/crc to ~/.local/bin/crc-VERSION, following the
upgrade procedure of the OpenShift Local docs (save data, crc delete,
replace the binary, crc setup, crc start):

  1. crc stop                      (current version, if running)
  2. crc delete --force            (DELETES the current cluster and all its data)
  3. crc cleanup                   (only with --cleanup; undoes 'crc setup' host changes)
  4. ln -sfn crc-VERSION ~/.local/bin/crc
  5. prints the next steps: crc setup, then ./30-start-crc.sh

Bundles in ~/.crc/cache are kept so both versions stay available offline;
--clear-cache passes --clear-cache to 'crc delete' and removes ALL cached
bundles (they are downloaded again by the next 'crc setup').

Install the target version first: ./20-install-crc.sh --version VERSION --yes

Options:
  --yes          perform the switch (asks you to type 'delete')
  --cleanup      also run 'crc cleanup' with the old version before switching
  --clear-cache  also delete all cached bundles (frees disk space)
  -h, --help     show this help
EOF
}

info() { printf '%s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

APPLY=0
CLEANUP=0
CLEAR_CACHE=0
TARGET_VERSION=""
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --cleanup) CLEANUP=1; shift ;;
    --clear-cache) CLEAR_CACHE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) usage >&2; die "Unknown argument: $1" ;;
    *) [ -z "$TARGET_VERSION" ] || die "Only one version allowed"; TARGET_VERSION="$1"; shift ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "Do not run as root. Use the normal user that installed crc."
[ -n "$TARGET_VERSION" ] || { usage >&2; die "VERSION is required (e.g. 2.64.0 or 2.65.0)."; }
printf '%s' "$TARGET_VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "Invalid version: $TARGET_VERSION"

case "$TARGET_VERSION" in
  2.65.0) OCP_VERSION="5.0.0" ;;
  2.64.0) OCP_VERSION="4.22.14" ;;
  *) OCP_VERSION="unknown"; warn "$TARGET_VERSION is not one of the course versions (2.65.0, 2.64.0)." ;;
esac

BIN_DIR="$HOME/.local/bin"
CRC_LINK="$BIN_DIR/crc"
TARGET_BIN="$BIN_DIR/crc-$TARGET_VERSION"

[ -x "$TARGET_BIN" ] || die "$TARGET_BIN not found. Install it first: ./20-install-crc.sh --version $TARGET_VERSION --yes"

ACTIVE=""
if [ -L "$CRC_LINK" ]; then
  LINK_TARGET="$(readlink "$CRC_LINK")"
  LINK_TARGET="${LINK_TARGET##*/}"
  ACTIVE="${LINK_TARGET#crc-}"
elif [ -e "$CRC_LINK" ]; then
  die "$CRC_LINK is a regular file, not the version symlink created by 20-install-crc.sh. Convert it first (see 20-install-crc.sh output)."
fi

if [ "$ACTIVE" = "$TARGET_VERSION" ]; then
  ok "crc $TARGET_VERSION is already the active version. Nothing to do."
  exit 0
fi

OLD_BIN=""
if [ -n "$ACTIVE" ] && [ -x "$BIN_DIR/crc-$ACTIVE" ]; then
  OLD_BIN="$BIN_DIR/crc-$ACTIVE"
fi

echo "== Plan (DESTRUCTIVE for the current cluster) =="
cat <<EOF
Active version : ${ACTIVE:-none}
Target version : $TARGET_VERSION (OpenShift $OCP_VERSION)
Steps          : crc stop; crc delete --force$( [ "$CLEAR_CACHE" -eq 1 ] && printf ' --clear-cache' )$( [ "$CLEANUP" -eq 1 ] && printf '; crc cleanup' ); ln -sfn crc-$TARGET_VERSION $CRC_LINK
Cached bundles : $( [ "$CLEAR_CACHE" -eq 1 ] && printf 'ALL deleted' || printf 'kept in ~/.crc/cache' )
EOF
warn "Everything inside the current cluster (projects, images, PVC data, users) is lost. Export what you need first (e.g. 'oc get -o yaml' of your resources)."
# TODO(verify): whether 'crc cleanup' between versions is required; the upgrade
# section of the docs only lists crc delete -> replace binary -> crc setup -> crc start.
# TODO(verify): 'crc setup' of the new version rewrites the crc-daemon systemd user
# units that point to the previous binary path.

if [ "$APPLY" -ne 1 ]; then
  info ""
  info "Plan only. Nothing was changed. Run again with --yes."
  exit 0
fi

if [ ! -t 0 ] || [ ! -r /dev/tty ]; then
  die "Interactive confirmation required, but no terminal is attached. Aborting."
fi
printf "Type 'delete' to delete the current CRC instance and switch to %s: " "$TARGET_VERSION" > /dev/tty
ANSWER=""
IFS= read -r ANSWER < /dev/tty || true
[ "$ANSWER" = "delete" ] || die "Not confirmed. Nothing was changed."

if [ -n "$OLD_BIN" ]; then
  echo "== Stopping and deleting the crc $ACTIVE instance =="
  "$OLD_BIN" stop || info "crc stop returned non-zero (instance may already be stopped or absent)."
  if [ "$CLEAR_CACHE" -eq 1 ]; then
    "$OLD_BIN" delete --force --clear-cache || info "crc delete returned non-zero (instance may not exist)."
  else
    "$OLD_BIN" delete --force || info "crc delete returned non-zero (instance may not exist)."
  fi
  if [ "$CLEANUP" -eq 1 ]; then
    echo "== crc cleanup ($ACTIVE) =="
    "$OLD_BIN" cleanup
  fi
else
  warn "No previous crc binary found; skipping stop/delete."
fi

ln -sfn "crc-$TARGET_VERSION" "$CRC_LINK"
ok "Active version: $CRC_LINK -> crc-$TARGET_VERSION"

export PATH="$BIN_DIR:$PATH"
crc version || true

cat <<'EOF'

== Next steps ==
1. Prepare the host for this version (downloads its bundle if not cached):
     crc setup
2. Start the cluster:
     ./30-start-crc.sh ~/pull-secret.txt --yes
3. In 'oc', the API URL stays https://api.crc.testing:6443; log in again.
EOF
