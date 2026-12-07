#!/usr/bin/env bash
# 10-host-prep.sh - prepare a RHEL 10/9 or CentOS Stream 10/9 Google Cloud VM as an OpenShift Local host.
# Runs ON THE VM as a normal user with sudo rights (never as root).
# Without --yes it only runs the read-only checks and prints the plan.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: 10-host-prep.sh [--yes] [--allow-unsupported-os] [--help]

Read-only checks (always):
  - not running as root, sudo available
  - CPU virtualization flag (vmx/svm) present -> nested virtualization works
  - /dev/kvm present
  - OS is RHEL 10, RHEL 9, CentOS Stream 10 or CentOS Stream 9
    (RHEL: packages must be reachable before any dnf install. BYOS images
    must be registered with subscription-manager; PAYG images from the
    rhel-cloud project use Google RHUI repositories and need no registration.
    If neither is true the script only prints how to register)
  - memory and free disk space for OpenShift Local
  - SELinux mode (reported only; never changed)

With --yes it also:
  - installs libvirt, libvirt-daemon-kvm, qemu-kvm, NetworkManager, tar, xz
    with dnf (idempotent)
  - enables NetworkManager and the libvirt daemon sockets
  - adds your user to the 'libvirt' group
  - enables systemd lingering for your user, so the per-user CRC daemon keeps
    running after you close the SSH session

Options:
  --yes                    install and configure (uses sudo)
  --allow-unsupported-os   continue on an OS other than RHEL 10/9 or CentOS Stream 10/9

Note: the OpenShift Local docs list "RHEL latest two minor releases" and
"CentOS 8 and 9" without naming RHEL 10 / CentOS Stream 10. On a 10.x host
the script warns; if 'crc setup' fails there, recreate the VM with RHEL 9.
  -h, --help               show this help
EOF
}

info() { printf '%s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

APPLY=0
ALLOW_OS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --yes) APPLY=1; shift ;;
    --allow-unsupported-os) ALLOW_OS=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown argument: $1" ;;
  esac
done

# Optional config (CRC_MEMORY_MIB, CRC_DISK_SIZE_GIB) copied next to the scripts.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for c in "$SCRIPT_DIR/config.env" "$SCRIPT_DIR/../config.env"; do
  # shellcheck source=/dev/null
  if [ -f "$c" ]; then . "$c"; break; fi
done
CRC_MEMORY_MIB="${CRC_MEMORY_MIB:-24576}"
CRC_DISK_SIZE_GIB="${CRC_DISK_SIZE_GIB:-80}"

echo "== User =="
if [ "$(id -u)" -eq 0 ]; then
  die "Do not run this script as root. Log in as your normal user (the one 'gcloud compute ssh' creates) and run it again; it uses sudo where needed."
fi
ME="$(id -un)"
if sudo -n true 2>/dev/null; then
  ok "User $ME has passwordless sudo"
else
  info "sudo will ask for your password."
  sudo -v || die "User $ME cannot use sudo. OpenShift Local needs a user with sudo rights."
fi

echo "== Virtualization =="
VMX_COUNT="$(grep -cwE 'vmx|svm' /proc/cpuinfo || true)"
if [ "${VMX_COUNT:-0}" -gt 0 ]; then
  ok "CPU virtualization flags present on $VMX_COUNT logical CPUs (nested virtualization is enabled)"
else
  die "No vmx/svm CPU flag. Nested virtualization is not enabled on this VM (needs --enable-nested-virtualization and an Intel machine series such as N2)."
fi
if [ -e /dev/kvm ]; then
  ok "/dev/kvm exists"
else
  warn "/dev/kvm is missing. It usually appears after the KVM packages are installed (or after 'sudo modprobe kvm_intel')."
fi

echo "== Operating system =="
[ -r /etc/os-release ] || die "/etc/os-release not found"
# shellcheck source=/dev/null
. /etc/os-release
OS_ID="${ID:-unknown}"
OS_MAJOR="${VERSION_ID%%.*}"
info "Detected: ${PRETTY_NAME:-$OS_ID $VERSION_ID}"
CRC_HOST_UNCONFIRMED=0
case "$OS_ID:$OS_MAJOR" in
  centos:9)
    ok "CentOS Stream 9 (listed as a supported OpenShift Local host OS)" ;;
  centos:10)
    ok "CentOS Stream 10"
    CRC_HOST_UNCONFIRMED=1 ;;
  rhel:9)
    ok "RHEL 9 (supported when the host is registered with Red Hat)" ;;
  rhel:10)
    ok "RHEL 10"
    CRC_HOST_UNCONFIRMED=1 ;;
  *)
    warn "$OS_ID $VERSION_ID is not covered by this guide (RHEL 10/9, CentOS Stream 10/9). It may be unsupported by OpenShift Local."
    if [ "$ALLOW_OS" -ne 1 ]; then die "Stopping. Use --allow-unsupported-os to continue anyway."; fi
    ;;
esac

if [ "$CRC_HOST_UNCONFIRMED" -eq 1 ]; then
  warn "OpenShift Local on a $OS_ID $OS_MAJOR host is not confirmed by an official page yet (docs name RHEL 'latest two minor releases' and CentOS 8/9)."
  warn "If 'crc setup' or 'crc start' fails on this host, recreate the VM with RHEL 9 (IMAGE_PROJECT=rhel-cloud IMAGE_FAMILY=rhel-9, or BYOS rhel-9-byos) or CentOS Stream 9."
  # RHEL 10 / CentOS Stream 10 require x86-64-v3 (Red Hat solution 7066628).
  # The OS would not boot otherwise; this only confirms the key AVX2 flag.
  if grep -qw avx2 /proc/cpuinfo; then
    ok "CPU reports avx2 (part of the x86-64-v3 baseline required by RHEL 10)"
  else
    warn "CPU does not report avx2; RHEL 10 requires x86-64-v3. Use the N2 machine series."
  fi
fi

if [ "$OS_ID" = "rhel" ]; then
  echo "== Red Hat package access =="
  # PAYG images (project rhel-cloud, course default) get packages from Google
  # RHUI repositories and must NOT be registered with subscription-manager.
  # BYOS images (rhel-byos-cloud) have no enabled repositories until registered.
  # TODO(verify): exit code of 'subscription-manager status' on a registered system with
  # Simple Content Access; 'identity' is used as a second check.
  # Count enabled repositories (header line "repo id ..." excluded). Never fails under set -e.
  ENABLED_REPOS="$( { sudo dnf -q repolist --enabled 2>/dev/null || true; } | grep -v -c '^repo id' || true)"
  if command -v subscription-manager >/dev/null 2>&1 && \
     { sudo subscription-manager status >/dev/null 2>&1 || sudo subscription-manager identity >/dev/null 2>&1; }; then
    ok "System is registered with Red Hat (BYOS)"
  elif [ "${ENABLED_REPOS:-0}" -gt 0 ]; then
    ok "Not registered with subscription-manager, but $ENABLED_REPOS enabled dnf repositories found (expected on a PAYG image: Google RHUI). No registration needed."
  else
    warn "System is NOT registered with Red Hat and has no enabled dnf repositories. BYOS images get packages only after registration."
    info "      Register it yourself, interactively (you are asked for your Red Hat login;"
    info "      never put a password or activation key into a script or a repository file):"
    info "        sudo subscription-manager register"
    info "      Then check:"
    info "        sudo subscription-manager status"
    info "        sudo dnf repolist"
    info "      Use the Red Hat account that holds the Developer Subscription for Individuals."
    if [ "$APPLY" -eq 1 ]; then die "Register the system first, then run this script again."; fi
  fi
  # TODO(verify): whether RHEL BYOS images need extra 'subscription-manager repos --enable'
  # for libvirt/qemu-kvm (they are expected in the AppStream repository).
fi
command -v dnf >/dev/null 2>&1 || die "dnf not found; this script supports dnf-based systems only."

echo "== Resources =="
MEM_KB="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)"
MEM_MIB=$((MEM_KB / 1024))
NEED_MIB=$((CRC_MEMORY_MIB + 4096))
if [ "$MEM_MIB" -ge "$NEED_MIB" ]; then
  ok "Memory: ${MEM_MIB} MiB total (CRC will get ${CRC_MEMORY_MIB} MiB, ~4 GiB left for the host)"
else
  warn "Memory: ${MEM_MIB} MiB total; CRC_MEMORY_MIB=${CRC_MEMORY_MIB} leaves less than 4 GiB for the host. Lower CRC_MEMORY_MIB (minimum 10752)."
fi
FREE_GIB="$(df -Pk "$HOME" | awk 'NR==2 {printf "%d", $4/1024/1024}')"
# Heuristic, not an official number: ~6 GiB bundle download + extracted bundle + CRC disk growth.
if [ "$FREE_GIB" -ge 60 ]; then
  ok "Free disk in $HOME: ${FREE_GIB} GiB"
else
  warn "Free disk in $HOME: ${FREE_GIB} GiB. OpenShift Local downloads a ~5.3 GB bundle and its disk can grow up to CRC_DISK_SIZE_GIB=${CRC_DISK_SIZE_GIB} GiB. Consider a larger boot disk."
fi

echo "== SELinux =="
if command -v getenforce >/dev/null 2>&1; then
  info "SELinux mode: $(getenforce). Leave it as is; never disable SELinux to work around an error."
fi

# Package set from the crc docs (libvirt, NetworkManager) and the crc preflight fix
# (libvirt libvirt-daemon-kvm qemu-kvm). TODO(verify): same package names on EL10.
PKGS="libvirt libvirt-daemon-kvm qemu-kvm NetworkManager tar xz"
echo "== Plan =="
cat <<EOF
sudo dnf install -y $PKGS
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now virtqemud.socket virtnetworkd.socket virtstoraged.socket   (or libvirtd if the modular units are missing)
sudo usermod -a -G libvirt $ME
sudo loginctl enable-linger $ME
EOF

if [ "$APPLY" -ne 1 ]; then
  info ""
  info "Checks only. Nothing was installed. Run again with --yes to install and configure."
  exit 0
fi

echo "== Installing packages =="
# shellcheck disable=SC2086  # word splitting of the package list is intended
sudo dnf install -y $PKGS

echo "== Services =="
sudo systemctl enable --now NetworkManager
# EL9 and EL10 use the modular libvirt daemons; CRC 2.65.0 preflight accepts
# virtqemud.socket/.service or libvirtd.socket/.service, and 'crc setup' defines
# a libvirt network (virtnetworkd). The monolithic libvirtd is only a fallback.
# TODO(verify): which libvirt units are enabled by default on the GCP RHEL 10 / 9 and
# CentOS Stream images, and whether libvirtd still exists on EL10.
unit_exists() { systemctl list-unit-files "$1" 2>/dev/null | grep -q "^$1"; }
if unit_exists virtqemud.socket; then
  for unit in virtqemud.socket virtnetworkd.socket virtstoraged.socket; do
    if unit_exists "$unit"; then
      sudo systemctl enable --now "$unit"
      ok "$unit enabled"
    fi
  done
else
  sudo systemctl enable --now libvirtd
  ok "libvirtd enabled"
fi

echo "== KVM device =="
if [ ! -e /dev/kvm ]; then
  if grep -qw vmx /proc/cpuinfo; then sudo modprobe kvm_intel; else sudo modprobe kvm_amd; fi
fi
if [ -e /dev/kvm ]; then ok "/dev/kvm exists"; else die "/dev/kvm still missing after installing KVM packages."; fi

echo "== Groups and lingering =="
if id -nG "$ME" | tr ' ' '\n' | grep -qx libvirt; then
  ok "$ME is already in group libvirt"
else
  sudo usermod -a -G libvirt "$ME"
  ok "$ME added to group libvirt"
fi
# The CRC daemon runs as a systemd user service; without lingering it stops
# when the last SSH session of the user ends.
# TODO(verify): lingering is required for CRC user-mode networking after SSH logout on this setup.
sudo loginctl enable-linger "$ME"
ok "Lingering enabled for $ME"

NEED_RELOGIN=0
if ! id -nG | tr ' ' '\n' | grep -qx libvirt; then NEED_RELOGIN=1; fi

echo
echo "== Next steps =="
if [ "$NEED_RELOGIN" -eq 1 ]; then
  echo "1. Log out and SSH in again so the new 'libvirt' group membership is active."
else
  echo "1. Group membership is already active in this session."
fi
cat <<'EOF'
2. Install OpenShift Local (plan first, then --yes):
     ./20-install-crc.sh
     ./20-install-crc.sh --yes
EOF
