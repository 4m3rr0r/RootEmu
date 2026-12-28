#!/usr/bin/env bash
# Uninstall RootEmu.
#   ./uninstall.sh               remove the program + desktop entries (keep SDK/AVDs)
#   ./uninstall.sh --purge       also remove RootEmu config/state and the SDK & AVD folders
set -euo pipefail

PURGE=0
for a in "$@"; do
    case "$a" in
        --purge) PURGE=1 ;;
        --help|-h) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi
RUN_USER="${SUDO_USER:-$(id -un)}"

if dpkg -s rootemu >/dev/null 2>&1; then
    echo "Removing rootemu package ..."
    $SUDO apt-get remove -y rootemu
else
    $SUDO rm -f /usr/local/bin/rootemu /usr/local/bin/rootemu-gui \
        /usr/local/share/applications/rootemu.desktop \
        /usr/local/share/applications/rootemu-quick.desktop \
        /usr/local/share/icons/hicolor/scalable/apps/rootemu.svg \
        /usr/local/share/bash-completion/completions/rootemu
    $SUDO rm -rf /usr/local/share/rootemu
    for size in 512 256 128 64; do
        $SUDO rm -f "/usr/local/share/icons/hicolor/${size}x${size}/apps/rootemu.png"
    done
fi

CFG_DIR="/home/$RUN_USER/.config/rootemu"
STATE_DIR="/home/$RUN_USER/.local/state/rootemu"
rm -rf "$STATE_DIR"

if [ "$PURGE" -eq 1 ]; then
    echo "Purging RootEmu config, SDK and AVD data ..."
    SDK="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("sdk_root",""))' "$CFG_DIR/config.json" 2>/dev/null || true)"
    AVD="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("avd_home",""))' "$CFG_DIR/config.json" 2>/dev/null || true)"
    rm -rf "$CFG_DIR"
    [ -n "$SDK" ] && [ -d "$SDK" ] && rm -rf "$SDK"
    [ -n "$AVD" ] && [ -d "$AVD" ] && rm -rf "$AVD"
    for rc in "/home/$RUN_USER/.bashrc" "/home/$RUN_USER/.zshrc"; do
        [ -f "$rc" ] && sed -i '\|\. "/home/.*/.config/rootemu/env.sh"|d; /# RootEmu Android environment/d' "$rc" || true
    done
    echo "Purged."
else
    echo "Kept SDK, AVDs and $CFG_DIR (use --purge to remove them too)."
fi
