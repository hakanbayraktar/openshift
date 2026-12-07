#!/usr/bin/env bash
# 20-install-crc.sh - download, verify and install a pinned OpenShift Local (crc) release side by side
# with other releases, then (for the active release) configure it and run 'crc setup'.
# Runs ON THE VM as a normal user with sudo rights (never as root).
# Without --yes it only prints the plan.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: 20-install-crc.sh [--yes] [--version X.Y.Z] [--cpus N] [--memory MIB]
                         [--disk-size GIB] [--skip-setup] [--help]

Supported course versions (versions.yaml):
  2.65.0 -> OpenShift 5.0.0      (openshift_local)
  2.64.0 -> OpenShift 4.22.14    (openshift_local_previous)

Layout (side by side):
  ~/.local/bin/crc-2.65.0, ~/.local/bin/crc-2.64.0   versioned binaries
  ~/.local/bin/crc -> crc-<active version>            symlink used by all scripts

Steps (with --yes):
  1. download crc-linux-amd64.tar.xz and sha256sum.txt for the version
     from the Red Hat content gateway into ~/crc-downloads/VERSION/
  2. verify the SHA-256 checksum (aborts on mismatch)
  3. install the binary as ~/.local/bin/crc-VERSION
  4. if no version is active yet, point ~/.local/bin/crc at it
  5. only if this version is the active one:
       crc config set consent-telemetry no / preset openshift / cpus / memory / disk-size
       crc setup   (prepares the host; downloads the OpenShift bundle, 5-6 GB)
     If another version is active, the binary is only installed; switch with
     ./25-switch-crc-version.sh VERSION

Idempotent: an existing binary of the same version is reused.

Defaults come from config.env next to this script (if copied) or:
  version 2.65.0, cpus 6, memory 24576 MiB, disk-size 80 GiB

Options:
  --yes            perform the installation
  --version V      CRC version to install (2.65.0 or 2.64.0)
  --cpus N         vCPUs for the CRC instance (>= 4)
  --memory MIB     memory for the CRC instance in MiB (>= 10752)
  --disk-size GIB  disk size of the CRC instance in GiB (>= 31)
  --skip-setup     install and configure, but do not run 'crc setup'
  -h, --help       show this help
EOF
}

info() { printf '%s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for c in "$SCRIPT_DIR/config.env" "$SCRIPT_DIR/../config.env"; do
  # shellcheck source=/dev/null
  if [ -f "$c" ]; then . "$c"; break; fi
done
CRC_VERSION="${CRC_VERSION:-2.65.0}"
CRC_CPUS="${CRC_CPUS:-6}"
CRC_MEMORY_MIB="${CRC_MEMORY_MIB:-24576}"
CRC_DISK_SIZE_GIB="${CRC_DISK_SIZE_GIB:-80}"

APPLY=0
SKIP_SETUP=0
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --version) [ $# -ge 2 ] || die "--version needs a value"; CRC_VERSION="$2"; shift 2 ;;
    --cpus) [ $# -ge 2 ] || die "--cpus needs a value"; CRC_CPUS="$2"; shift 2 ;;
    --memory) [ $# -ge 2 ] || die "--memory needs a value"; CRC_MEMORY_MIB="$2"; shift 2 ;;
    --disk-size) [ $# -ge 2 ] || die "--disk-size needs a value"; CRC_DISK_SIZE_GIB="$2"; shift 2 ;;
    --skip-setup) SKIP_SETUP=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "Do not run as root. OpenShift Local must run as a normal user with sudo rights."
[ "$(uname -s)" = "Linux" ] || die "This script runs on the Linux VM, not on your computer."
[ "$(uname -m)" = "x86_64" ] || die "Only x86_64 hosts are covered by this guide (found $(uname -m))."

# Versions pinned in versions.yaml (verified 2026-12-07).
case "$CRC_VERSION" in
  2.65.0) OCP_VERSION="5.0.0" ;;
  2.64.0) OCP_VERSION="4.22.14" ;;
  *)
    printf '%s' "$CRC_VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "Invalid version: $CRC_VERSION"
    warn "CRC $CRC_VERSION is not one of the course versions (2.65.0, 2.64.0). Continuing, but it is untested here."
    OCP_VERSION="unknown"
    ;;
esac

# uint_at_least VALUE MIN: succeeds if VALUE is an unsigned integer >= MIN.
uint_at_least() {
  printf '%s' "$1" | grep -Eq '^[0-9]+$' || return 1
  [ "$1" -ge "$2" ]
}
# Minimums: crc refuses values below the preset defaults (crc.dev "Configuring";
# defaults from pkg/crc/constants in v2.65.0).
uint_at_least "$CRC_CPUS" 4 || die "--cpus must be a number >= 4 (openshift preset default)"
uint_at_least "$CRC_MEMORY_MIB" 10752 || die "--memory must be >= 10752 MiB (openshift preset default)"
uint_at_least "$CRC_DISK_SIZE_GIB" 31 || die "--disk-size must be >= 31 GiB (crc default)"
for cmd in curl tar xz sha256sum; do
  command -v "$cmd" >/dev/null 2>&1 || die "Missing command: $cmd (run ./10-host-prep.sh --yes first)"
done

HOST_CPUS="$(nproc)"
if [ "$CRC_CPUS" -ge "$HOST_CPUS" ]; then
  warn "CRC cpus=$CRC_CPUS is not lower than the host's $HOST_CPUS vCPUs; leave at least 2 for the host."
fi

# Download locations (versions.yaml: openshift_local.download / openshift_local_previous.download).
BASE_FILE="https://developers.redhat.com/content-gateway/file/pub/cgw/crc/${CRC_VERSION}"
BASE_MIRROR="https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/${CRC_VERSION}"
TARBALL="crc-linux-amd64.tar.xz"
TARBALL_URL="$BASE_FILE/$TARBALL"
SUMS_URL="$BASE_MIRROR/sha256sum.txt"
DL_DIR="$HOME/crc-downloads/$CRC_VERSION"
BIN_DIR="$HOME/.local/bin"
CRC_LINK="$BIN_DIR/crc"
CRC_VBIN="$BIN_DIR/crc-$CRC_VERSION"

# binary_version PATH: prints the X.Y.Z version reported by a crc binary.
# Format from cmd/crc/cmd/version.go v2.65.0: "CRC version: <version>+<commit>".
binary_version() {
  "$1" version 2>/dev/null | awk -F': *' '/^CRC version/ {print $2}' | cut -d+ -f1 || true
}

ACTIVE=""
if [ -L "$CRC_LINK" ]; then
  TARGET="$(readlink "$CRC_LINK")"
  TARGET="${TARGET##*/}"
  ACTIVE="${TARGET#crc-}"
elif [ -e "$CRC_LINK" ]; then
  LEGACY_VERSION="$(binary_version "$CRC_LINK")"
  die "$CRC_LINK is a regular file (crc ${LEGACY_VERSION:-unknown}), not the version symlink. Convert it once:
       mv $CRC_LINK $BIN_DIR/crc-${LEGACY_VERSION:-X.Y.Z} && ln -s crc-${LEGACY_VERSION:-X.Y.Z} $CRC_LINK"
fi

HAVE_VBIN=""
if [ -x "$CRC_VBIN" ] && [ "$(binary_version "$CRC_VBIN")" = "$CRC_VERSION" ]; then
  HAVE_VBIN=1
fi

if [ -z "$ACTIVE" ] || [ "$ACTIVE" = "$CRC_VERSION" ]; then
  WILL_CONFIGURE=1
  ACTION_DESC="install, make active, configure"
  if [ "$SKIP_SETUP" -eq 1 ]; then ACTION_DESC="$ACTION_DESC (crc setup skipped)"; else ACTION_DESC="$ACTION_DESC, crc setup (sudo; downloads the bundle)"; fi
else
  WILL_CONFIGURE=0
  ACTION_DESC="install side by side only; active version stays $ACTIVE (switch with ./25-switch-crc-version.sh $CRC_VERSION)"
fi

echo "== Plan =="
cat <<EOF
CRC version     : $CRC_VERSION (OpenShift $OCP_VERSION)
Active version  : ${ACTIVE:-none}
Binary          : $CRC_VBIN $( [ -n "$HAVE_VBIN" ] && echo "(already installed)" )
Download        : $TARBALL_URL
Checksums       : $SUMS_URL
Download dir    : $DL_DIR
Action          : $ACTION_DESC
crc config      : consent-telemetry=no preset=openshift cpus=$CRC_CPUS memory=$CRC_MEMORY_MIB disk-size=$CRC_DISK_SIZE_GIB
EOF
info "Note: sha256sum.txt comes from the same server as the tarball; it detects corruption, not a compromised server."
# TODO(verify): sha256sum.txt.sig is published next to sha256sum.txt; the signing key
# and a GPG verification procedure are not documented in the sources used here.

if [ "$APPLY" -ne 1 ]; then
  info ""
  info "Plan only. Nothing was downloaded or changed. Run again with --yes."
  exit 0
fi

if [ -n "$HAVE_VBIN" ]; then
  ok "crc $CRC_VERSION already installed at $CRC_VBIN; skipping download"
else
  echo "== Download =="
  mkdir -p "$DL_DIR"
  cd "$DL_DIR"
  curl -fSL --retry 3 -o "$TARBALL" "$TARBALL_URL"
  curl -fSL --retry 3 -o sha256sum.txt "$SUMS_URL"

  echo "== Verify checksum =="
  grep -E "[[:space:]]\*?${TARBALL}\$" sha256sum.txt > "${TARBALL}.sha256" \
    || die "No checksum line for $TARBALL in sha256sum.txt"
  sha256sum -c "${TARBALL}.sha256" || die "Checksum mismatch for $TARBALL. Delete $DL_DIR and try again."
  ok "Checksum verified"

  echo "== Install =="
  rm -rf "$DL_DIR/extract"
  mkdir -p "$DL_DIR/extract"
  tar -xJf "$TARBALL" -C "$DL_DIR/extract"
  FOUND="$(find "$DL_DIR/extract" -maxdepth 2 -type f -name crc | head -n 1)"
  [ -n "$FOUND" ] || die "crc binary not found in the archive"
  mkdir -p "$BIN_DIR"
  install -m 0755 "$FOUND" "$CRC_VBIN"
  rm -rf "$DL_DIR/extract"
  cd "$HOME"
  [ "$(binary_version "$CRC_VBIN")" = "$CRC_VERSION" ] || warn "$CRC_VBIN does not report version $CRC_VERSION; check 'crc-$CRC_VERSION version'."
  ok "Installed $CRC_VBIN"
fi

if [ -z "$ACTIVE" ]; then
  ln -sfn "crc-$CRC_VERSION" "$CRC_LINK"
  ok "Active version set: $CRC_LINK -> crc-$CRC_VERSION"
fi

if [ "$WILL_CONFIGURE" -ne 1 ]; then
  info ""
  info "crc $CRC_VERSION is installed next to the active version $ACTIVE."
  info "To switch (deletes the current cluster): ./25-switch-crc-version.sh $CRC_VERSION"
  exit 0
fi

case ":$PATH:" in
  *":$BIN_DIR:"*) : ;;
  *)
    warn "$BIN_DIR is not in PATH for this shell. Using the full path now."
    info "      Add it permanently: echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc"
    ;;
esac
export PATH="$BIN_DIR:$PATH"
crc version

echo "== Configure =="
# ~/.crc/crc.json is shared by all crc versions on this host.
crc config set consent-telemetry no
crc config set preset openshift
crc config set cpus "$CRC_CPUS"
crc config set memory "$CRC_MEMORY_MIB"
crc config set disk-size "$CRC_DISK_SIZE_GIB"
crc config view

if [ "$SKIP_SETUP" -eq 1 ]; then
  info "Skipping 'crc setup' as requested. Run it yourself: crc setup"
  exit 0
fi

echo "== crc setup =="
info "crc setup checks the host, may ask for your sudo password, and downloads the OpenShift $OCP_VERSION bundle (5-6 GB)."
crc setup

echo
if ! id -nG | tr ' ' '\n' | grep -qx libvirt; then
  warn "The 'libvirt' group is not active in this session yet. Log out and SSH in again before 'crc start'."
fi
cat <<'EOF'
== Next steps ==
1. Get your pull secret from https://console.redhat.com/openshift/create/local
   (Red Hat account required). Copy it to the VM, for example ~/pull-secret.txt,
   and run: chmod 600 ~/pull-secret.txt
   Never commit it, paste it into chat, or store it in this repository.
2. Start the cluster (checks first, then --yes):
     ./30-start-crc.sh ~/pull-secret.txt
     ./30-start-crc.sh ~/pull-secret.txt --yes
3. Optional second version side by side (e.g. OpenShift 4.22):
     ./20-install-crc.sh --version 2.64.0 --yes
     ./25-switch-crc-version.sh 2.64.0
EOF
