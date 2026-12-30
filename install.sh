#!/usr/bin/env bash
# RootEmu one-command installer for Debian/Ubuntu (and derivatives).
#
#   ./install.sh [--no-deb] [--no-setup] [setup options...]
#
# Installs host dependencies, builds/installs the rootemu .deb (or copies
# files to /usr/local/bin with --no-deb), then runs `rootemu setup` as your
# normal user to install the Android SDK, Android 17 image and default AVD.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USE_DEB=1
RUN_SETUP=1
SETUP_ARGS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --no-deb) USE_DEB=0 ;;
        --no-setup) RUN_SETUP=0 ;;
        --help|-h)
            sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
            exit 0 ;;
        *) SETUP_ARGS+=("$1") ;;
    esac
    shift
done

say()  { printf '\033[1;34m[install]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[install]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[install]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Linux" ] || die "RootEmu requires Linux."
[ "$(uname -m)" = "x86_64" ] || die "RootEmu requires an x86_64 host (this is $(uname -m))."
command -v apt-get >/dev/null || die "This installer targets Debian/Ubuntu (apt-get not found)."
command -v python3 >/dev/null || die "python3 is required."

RUN_USER="${SUDO_USER:-$(id -un)}"
if [ "$RUN_USER" = "root" ]; then
    if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
        RUN_USER="$SUDO_USER"
    else
        die "Run this installer as your normal user (it uses sudo only for apt/dpkg)."
    fi
fi

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
else
    command -v sudo >/dev/null || die "sudo is required (or run as root)."
    SUDO="sudo"
fi

say "Host: $(uname -srm)  |  user: $RUN_USER"

# --- 1. host dependencies ----------------------------------------------------
DEPS=(python3 python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 curl unzip xz-utils ca-certificates
      libpulse0 libnss3 libx11-6 libxcomposite1 libxcursor1 libxi6 libxtst6
      libgl1 libvulkan1 mesa-vulkan-drivers desktop-file-utils gzip)
command -v java >/dev/null 2>&1 || DEPS+=(default-jre-headless)

MISSING=()
for p in "${DEPS[@]}"; do
    dpkg -s "$p" >/dev/null 2>&1 || MISSING+=("$p")
done
if [ "${#MISSING[@]}" -gt 0 ]; then
    say "Installing missing host packages: ${MISSING[*]}"
    $SUDO apt-get update -qq
    $SUDO DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${MISSING[@]}"
else
    say "Host dependencies already installed."
fi
command -v java >/dev/null 2>&1 || die "Java still missing after install (need a JRE 17+)."

# --- 2. KVM / virtualisation check ------------------------------------------
if [ ! -e /dev/kvm ]; then
    warn "/dev/kvm not found — enable VT-x/AMD-V (SVM) in BIOS and reboot; the emulator will not run without KVM."
elif [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
    warn "/dev/kvm is not accessible by $RUN_USER — adding you to the kvm group (re-login afterwards)."
    $SUDO usermod -aG kvm "$RUN_USER" || true
fi

# --- 3. install rootemu ----------------------------------------------------
if [ "$USE_DEB" -eq 1 ]; then
    command -v dpkg-deb >/dev/null || die "dpkg-deb is required to build the package."
    say "Building rootemu Debian package ..."
    bash "$HERE/scripts/build_deb.sh"
    DEB="$(ls -t "$HERE"/dist/rootemu_*_all.deb | head -n1)"
    say "Installing $DEB ..."
    if command -v apt-get >/dev/null; then
        $SUDO apt-get install -y --no-install-recommends "$DEB"
    else
        $SUDO dpkg -i "$DEB" || $SUDO apt-get install -f -y
    fi
else
    say "Installing rootemu into /usr/local (--no-deb) ..."
    $SUDO install -Dm755 "$HERE/rootemu" /usr/local/bin/rootemu
    $SUDO install -Dm755 "$HERE/rootemu-gui" /usr/local/bin/rootemu-gui
    $SUDO install -Dm755 "$HERE/rootfs/su" /usr/local/share/rootemu/rootfs/su
    $SUDO install -Dm755 "$HERE/rootfs/rootemu-sud" /usr/local/share/rootemu/rootfs/rootemu-sud
    $SUDO install -Dm644 "$HERE/rootfs/ssl-unpin.js" /usr/local/share/rootemu/rootfs/ssl-unpin.js
    for size in 512 256 128 64; do
        $SUDO install -Dm644 "$HERE/packaging/icons/${size}x${size}/rootemu.png" \
            "/usr/local/share/icons/hicolor/${size}x${size}/apps/rootemu.png"
    done
    $SUDO install -Dm644 "$HERE/packaging/rootemu.desktop" /usr/local/share/applications/rootemu.desktop
    $SUDO install -Dm644 "$HERE/packaging/rootemu-quick.desktop" /usr/local/share/applications/rootemu-quick.desktop
    $SUDO install -Dm644 "$HERE/packaging/rootemu.bash-completion" /usr/local/share/bash-completion/completions/rootemu
    if command -v update-desktop-database >/dev/null; then
        $SUDO update-desktop-database -q /usr/share/applications /usr/local/share/applications 2>/dev/null || true
    fi
    if command -v gtk-update-icon-cache >/dev/null; then
        $SUDO gtk-update-icon-cache -q -t -f /usr/local/share/icons/hicolor 2>/dev/null || true
    fi
    hash -r 2>/dev/null || true
fi

if [ "$RUN_SETUP" -eq 1 ]; then
    say "Running 'rootemu setup' as $RUN_USER (downloads Android SDK ~3.5 GB on first run) ..."
    if [ "$(id -u)" -eq 0 ]; then
        sudo -u "$RUN_USER" -H env "PATH=$PATH" rootemu setup "${SETUP_ARGS[@]}"
    else
        rootemu setup "${SETUP_ARGS[@]}"
    fi
fi

cat <<EOF

  RootEmu is ready.

    rootemu gui               open the graphical Device Manager
    rootemu gui --start       open the GUI and quick-boot the default emulator
    rootemu list              list AVDs and their state
    rootemu doctor            check KVM / GPU / SDK

  The "RootEmu Device Manager" and "Start Root Android Emulator"
  launchers are in your applications menu and on your Desktop.
EOF
