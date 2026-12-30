#!/bin/bash
# Build the RootEmu Debian/Ubuntu package into dist/rootemu_<version>_all.deb
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(sed -n 's/^VERSION = "\(.*\)"/\1/p' "$ROOT/rootemu" | head -n1)"
[ -n "$VERSION" ] || { echo "cannot read VERSION from rootemu" >&2; exit 1; }

for bin in dpkg-deb gzip install; do
    command -v "$bin" >/dev/null || { echo "missing build tool: $bin (apt-get install -y dpkg-dev)" >&2; exit 1; }
done

BUILD="$ROOT/build/deb"
STAGE="$BUILD/root"
OUT_DIR="$ROOT/dist"
OUT="$OUT_DIR/rootemu_${VERSION}_all.deb"
rm -rf "$BUILD"
mkdir -p "$STAGE/DEBIAN" "$OUT_DIR"

# --- payload -----------------------------------------------------------------
install -Dm755 "$ROOT/rootemu" "$STAGE/usr/bin/rootemu"
install -Dm755 "$ROOT/rootemu-gui" "$STAGE/usr/bin/rootemu-gui"
install -Dm755 "$ROOT/rootfs/su" "$STAGE/usr/share/rootemu/rootfs/su"
install -Dm755 "$ROOT/rootfs/rootemu-sud" "$STAGE/usr/share/rootemu/rootfs/rootemu-sud"
install -Dm644 "$ROOT/rootfs/ssl-unpin.js" "$STAGE/usr/share/rootemu/rootfs/ssl-unpin.js"
for size in 512 256 128 64; do
    install -Dm644 "$ROOT/packaging/icons/${size}x${size}/rootemu.png" \
        "$STAGE/usr/share/icons/hicolor/${size}x${size}/apps/rootemu.png"
done
install -Dm644 "$ROOT/packaging/rootemu.desktop" \
    "$STAGE/usr/share/applications/rootemu.desktop"
install -Dm644 "$ROOT/packaging/rootemu-quick.desktop" \
    "$STAGE/usr/share/applications/rootemu-quick.desktop"
install -Dm644 "$ROOT/packaging/rootemu.bash-completion" \
    "$STAGE/usr/share/bash-completion/completions/rootemu"

install -Dm644 "$ROOT/packaging/rootemu.1" "$STAGE/usr/share/man/man1/rootemu.1"
gzip -9n -f "$STAGE/usr/share/man/man1/rootemu.1"

install -Dm644 "$ROOT/README.md" "$STAGE/usr/share/doc/rootemu/README.md"
install -Dm644 "$ROOT/debian/copyright" "$STAGE/usr/share/doc/rootemu/copyright"
install -Dm644 "$ROOT/LICENSE" "$STAGE/usr/share/doc/rootemu/LICENSE"
{
    printf 'rootemu (%s) unstable; urgency=medium\n\n' "$VERSION"
    printf '  * Release %s: graphical Device Manager (GTK4 / libadwaita), setup, AVD manager,\n' "$VERSION"
    printf '    quick-boot snapshots, root/rw helpers, desktop shortcuts, SDK manager and doctor.\n\n'
    printf ' -- 4m3rr0r <4m3rr0r@users.noreply.github.com>  %s\n' \
        "$(LC_ALL=C date -R -d '2026-12-28')"
} | gzip -9n > "$STAGE/usr/share/doc/rootemu/changelog.Debian.gz"
chmod 644 "$STAGE/usr/share/doc/rootemu/changelog.Debian.gz"

# --- maintainer scripts ------------------------------------------------------
install -m755 "$ROOT/debian/postinst" "$STAGE/DEBIAN/postinst"
install -m755 "$ROOT/debian/postrm" "$STAGE/DEBIAN/postrm"

# --- control -----------------------------------------------------------------
SIZE="$(du -sk "$STAGE/usr" | cut -f1)"
cat > "$STAGE/DEBIAN/control" <<EOF
Package: rootemu
Version: ${VERSION}
Section: devel
Priority: optional
Architecture: all
Installed-Size: ${SIZE}
Depends: python3 (>= 3.9), python3-gi, gir1.2-gtk-4.0, gir1.2-adw-1 (>= 1.5), curl, unzip, xz-utils, ca-certificates, default-jre-headless | openjdk-17-jre-headless | openjdk-21-jre-headless, libpulse0, libnss3, libx11-6, libxcomposite1, libxcursor1, libxi6, libxtst6, libgl1, libvulkan1, mesa-vulkan-drivers, desktop-file-utils
Recommends: vulkan-tools, scrcpy
Suggests: adb, frida-tools, mitmproxy, burpsuite
Conflicts: fastdroid
Replaces: fastdroid
Maintainer: 4m3rr0r <4m3rr0r@users.noreply.github.com>
Homepage: https://github.com/4m3rr0r/RootEmu
Description: graphical rootable Android emulator manager
 RootEmu wraps the official Android SDK command-line tools, Android
 Emulator and ADB in a lightweight graphical device manager (GTK4 /
 libadwaita) and a matching command-line tool.  It installs the SDK,
 platform-tools, emulator and a rootable Android 17 (API 37.2)
 google_apis system image, creates tuned AVDs (Pixel profiles,
 RAM/cores/disk/GPU), and manages adb root, writable /system remounts
 and quick-boot snapshots.
 .
 Designed for Android app developers, bug-bounty hunters and security
 researchers who want a fast Android Studio-style Device Manager without
 the IDE.  Uses KVM hardware virtualisation and the host GPU.
EOF
chmod 644 "$STAGE/DEBIAN/control"

# md5sums of payload files
(
    cd "$STAGE"
    find usr -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum > DEBIAN/md5sums
)
chmod 644 "$STAGE/DEBIAN/md5sums"

dpkg-deb --build --root-owner-group "$STAGE" "$OUT" >/dev/null
rm -rf "$BUILD"
echo "Built: $OUT ($(du -h "$OUT" | cut -f1))"
