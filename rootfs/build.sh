#!/usr/bin/env bash
# Rebuild the freestanding (no-libc) x86_64 Android root helpers in this folder.
# They are shipped prebuilt in the .deb; this script is for auditing/rebuilding.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
CFLAGS=(-nostdlib -static -no-pie -fno-pie -fno-builtin -fno-tree-loop-distribute-patterns
        -fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables
        -Os -s -Wl,--build-id=none)
gcc "${CFLAGS[@]}" -o rootemu-sud start.S rootemu-sud.c
gcc "${CFLAGS[@]}" -o su start.S su.c
chmod 755 rootemu-sud su
ls -lh rootemu-sud su
