# <img src="packaging/rootemu.png" width="96" align="right" alt="RootEmu icon" /> RootEmu

[![Latest release](https://img.shields.io/github/v/release/4m3rr0r/RootEmu?style=flat-square&label=release)](https://github.com/4m3rr0r/RootEmu/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Platform: Linux x86_64](https://img.shields.io/badge/platform-Linux%20x86__64-1793d1?style=flat-square)](#requirements)
[![Android 17 / API 37.2](https://img.shields.io/badge/Android-17%20%7C%20API%2037.2-3ddc84?style=flat-square)](#features)
[![GUI: GTK4 + libadwaita](https://img.shields.io/badge/GUI-GTK4%20%2B%20libadwaita-3584e4?style=flat-square)](#using-the-gui)
[![Root: app su + adb root](https://img.shields.io/badge/root-app%20su%20%2B%20adb%20root-2ec27e?style=flat-square)](#root-shell)

**A lightweight, rootable Android emulator manager with a native graphical Device Manager (GTK4 / libadwaita) for bug-bounty hunters and Android app developers — Android Studio's Device Manager speed without the IDE.**

RootEmu packages the official Google Android Emulator stack (Android SDK command-line tools, `platform-tools`, `emulator`, Android 17 system image) behind a small `.deb` package and a one-command installer, with a **graphical desktop app** for everything: create and start rooted Android 17 virtual devices, remount `/system`, manage quick-boot snapshots, install SDK packages and run diagnostics. No terminal needed, no manual SDK downloading, no license clicking, and no Android Studio.

![RootEmu Device Manager](docs/screenshot-devices.png)

```
  rootphone          37.2     google_apis/x86_64   pixel_10      3072    4 1080x2424  yes    5870M  running (emulator-5554)
  Android 17 (API 37)  userdebug  shell uid 0 (root)   cold boot ~30-70 s   quick boot ~8 s
```

---

## Features

| Area | What you get |
|---|---|
| **Graphical Device Manager (GUI)** | A native GTK4 / libadwaita desktop app — launch **RootEmu Device Manager** from the applications menu / Desktop, run `rootemu gui`, or simply run `rootemu`. Pages: **Devices** (start / cold boot / headless, stop, `adb root`, remount `/system` rw, writable-system switch, wipe, delete, create new AVDs), **Snapshots** (save, load, delete, boot from snapshot), **SDK Packages**, **Diagnostics** (`doctor` report) and **Activity** (live command output). |
| **One-command setup** | `rootemu setup` downloads/installs SDK cmdline-tools, platform-tools, emulator and the Android 17 (API 37.2, Dec 2026) `google_apis` system image, accepts licenses, writes shell env and creates a tuned `rootphone` AVD. Existing SDKs are detected automatically. Also available from the GUI (**Run Setup / Repair**). |
| **Resilient downloads** | If `sdkmanager` drops a big system-image download, RootEmu falls back to a resumable `curl -C -` download with SHA-1 verification and registers the image with a correct `package.xml` (works even after a manual unzip, which `avdmanager` normally rejects). |
| **Rootable by default — real app root** | Picks `google_apis` (`userdebug`) images, enables `adb root` (uid 0) and installs a `su` client + `rootemu-sud` root daemon into the writable-system overlay, so **apps** get real root too — Root Checker reports *“Congratulations! Root access is properly installed”*, terminal apps and Frida helpers can run `su -c id`. Rootable AVDs run with SELinux permissive. Play Store images remain unrootable. |
| **Writable `/system`** | Rootable AVDs always start with `--writable-system` (the overlay stores the `su`/`rootemu-sud` helpers and lets you remount `/system`). Run `rootemu rw <avd>` to remount read-write, then install a Burp/mitmproxy CA into `/system/etc/security/cacerts`, edit `/etc/hosts`, or drop files into `/system`. |
| **Quick-boot snapshots** | Save/load/list/delete named snapshots like Android Studio's Snapshots panel. Warm start restores the full VM state in ~8 s (measured, 1.1 GB snapshot on disk). Default boot is quick boot; `--cold` forces a clean boot. |
| **AVD manager** | Create AVDs with any Pixel/tablet profile (`pixel_10`, `pixel_10_pro`, `medium_phone`, …), choose API level, image type (`google_apis`, `default`, `google_apis_playstore`), RAM, CPU cores, data-partition size and GPU mode. List shows Android version, image, device, RAM, CPU, resolution, rootable flag, disk usage and running state. |
| **App install & file sharing** | Install `.apk`, `.xapk`, `.apks`, `.apkm`, `.zip` archives or split-APK folders with `rootemu install [--launch]`; in the GUI use **Install APK** or simply **drag an APK onto the window**. `rootemu share HOST_DIR` copies a host folder into `/sdcard/Computer/<name>`; in the GUI use **Share Folder** or drag a folder onto the window. |
| **Network toggle** | Turn the emulator network on/off (airplane mode) from the GUI device card (**Network: On/Off**) or `rootemu network on|off|toggle|status`. |
| **SSL interception & pinning bypass** | **SSL / Pinning** GUI page + CLI: install Burp Suite / mitmproxy / Charles CA certificates as **system CAs** (PEM/CRT/DER or fetch from `http://127.0.0.1:8080/cert`), persisted and automatically re-injected into Android 14–17's Conscrypt APEX certificate store after every boot/quick boot; set the global HTTP proxy (`rootemu proxy`); install `frida-server` and run a bundled SSL unpinning script for apps with certificate pinning (`rootemu frida unpin`). |
| **SDK manager** | `rootemu sdk list/install/update/licenses` wrapping `sdkmanager`, plus aliases like `image-37.2`. |
| **Multi-emulator** | Automatically picks the next free port (`5554`, `5556`, …) and targets the right ADB serial. |
| **Headless / CI mode** | `--headless` (software GPU by default) with `--no-wait`, or `--foreground`. |
| **Doctor** | One command checks KVM/SVM/VMX, `/dev/kvm` permissions, Java, curl, unzip, Vulkan/GPU, RAM, SDK tools, emulator acceleration, system image and AVD directory. |
| **Terminal menu (fallback)** | `rootemu menu` keeps a text-mode Device Manager for systems without a graphical display. |
| **Command-line tools** | Everything in the GUI is also scriptable from the terminal: `rootemu start/stop/root/rw/snapshot/sdk/doctor`. |
| **Desktop integration** | `.deb` ships **RootEmu Device Manager** and **Start Root Android Emulator** launchers in the applications menu, a custom teal-root app icon (in 64–512 px sizes), bash completion and a man page. The launchers open the GUI; the second one quick-boots the default emulator automatically. `rootemu setup` also places both launchers on your `~/Desktop` (disable with `--no-desktop-shortcuts`). |
| **Easy uninstall** | `uninstall.sh` removes the app; `--purge` also removes config, SDK and AVD data. |

### Why it is faster than a stock setup

RootEmu uses the **same official Android Emulator (QEMU/KVM) and system images** as Android Studio — nothing is re-implemented — but removes the overhead and ships tuned defaults:

- KVM hardware virtualisation (`/dev/kvm` verified at setup; `emulator -accel-check` checked by `doctor`)
- Host GPU via Vulkan/OpenGL (`-gpu host`; AMD RADV / Intel / NVIDIA)
- Boot animation and audio disabled for boot (`-no-boot-anim -no-audio`), re-enable with `--boot-anim` / `--audio`
- 4 vCPUs, 3072–4096 MB guest RAM, 6 GB sparse data partition, hardware keyboard
- Quick-boot snapshot restore: **~8.4 s** from `rootemu start` to rooted shell (vs ~30–70 s cold boot; first boot with image unpack can be ~2 min)
- No IDE, no Gradle daemon, no Android Studio indexer — the host only runs QEMU and ADB.

> Measured on Ubuntu 26.04, Ryzen 5 5600G (6c/12t), 13 GB RAM, AMD Radeon iGPU, Android Emulator 37.3.10, Android 17 (API 37, build `CE4A.260930.018`, security patch 2026-11-05).

---

## Requirements

- Linux **x86_64** with hardware virtualisation enabled in BIOS (Intel VT-x / AMD-V/SVM)
- `/dev/kvm` accessible to your user (`sudo usermod -aG kvm $USER`, then re-login)
- ~10 GB free disk for SDK + system image + AVD (more if you keep several snapshots)
- 6–8 GB+ free RAM while the emulator runs (the emulator reserves ~4 GB RAM for Android 17)
- Debian/Ubuntu (apt) for the installers; other distros can run `rootemu` directly if the dependencies are present
- `python3`, Java (JRE 17+), `curl`, `unzip`, `xz`, Vulkan/OpenGL user-space drivers
- For the GUI: `python3-gi`, `gir1.2-gtk-4.0`, `gir1.2-adw-1` (libadwaita 1.5+; installed automatically by `install.sh` and the `.deb`)

---

## Install

### Option A — one-command installer (recommended)

```bash
cd RootEmu
./install.sh
```

`install.sh` installs any missing apt dependencies, builds and installs the `.deb`, then runs `rootemu setup` as your normal user (downloads ~3.5 GB on first install). Extra arguments are forwarded to `rootemu setup`:

```bash
./install.sh --api 37.2 --image google_apis --device pixel_10 --avd rootphone
./install.sh --sdk-root /run/media/$USER/tools/android-sdk   # big/cheap disk for SDK
./install.sh --no-deb        # skip .deb; install to /usr/local/bin
./install.sh --no-setup      # install the tool only; run setup later
```

### Releases

Prebuilt packages are published on the **[Releases page](https://github.com/4m3rr0r/RootEmu/releases)**. Download the latest `rootemu_<version>_all.deb` and its `.sha256` checksum, then install with `sudo apt-get install -y ./rootemu_<version>_all.deb`.

Pushing a version tag such as `v1.6.0` triggers the `.github/workflows/release.yml` workflow, which builds the `.deb`, generates its SHA-256 checksum and creates a GitHub Release automatically.

### Option B — install the prebuilt `.deb`

```bash
sudo apt-get install -y ./dist/rootemu_1.6.0_all.deb   # or the .deb from Releases
rootemu setup        # as your normal user, NOT sudo
```

Build the package yourself with `./scripts/build_deb.sh` (output: `dist/rootemu_<version>_all.deb`).

### First run — graphical Device Manager

```bash
rootemu setup          # idempotent; re-run any time to repair/update
rootemu gui            # open the graphical Device Manager
```

Or click **RootEmu Device Manager** in your applications menu / on your Desktop (created by `rootemu setup`). Simply running `rootemu` with no arguments on a desktop session also opens the GUI. Click **Start** on `rootphone` to quick-boot rooted Android 17, and use **adb root** / **Remount /system rw** on the device card.

`rootemu setup` is safe to re-run: it detects the SDK (via `--sdk-root`, `ROOTEMU_SDK_ROOT`, `ANDROID_HOME`, an existing `~/.config/android-env.sh`, or `~/Android/Sdk`), skips installed packages and existing AVDs, and only downloads what is missing.

> **Renamed from FastDroid:** RootEmu 1.6.0 is the new name. The `.deb` replaces the old `fastdroid` package, and the first launch migrates `~/.config/fastdroid` and `~/.local/state/fastdroid` automatically and removes the old desktop shortcut.

---

## Using the GUI

The GUI drives the same RootEmu engine and config as the CLI, so devices created in the GUI show up on the command line and vice-versa.

| Page | What you can do |
|---|---|
| **Devices** | Device cards show Android version, rootable status, image, device profile, RAM/cores/resolution, disk usage and running serial. Stopped: **Start** (quick boot), **Cold boot**, **Headless**, **Writable `/system`** switch (on by default; required for app root `su` / Root Checker and `/system` remounts), **Wipe data**, **Delete**. Running: **Stop**, **adb root**, **Remount `/system` rw**, **Network: On/Off**, **Wipe data**. **Install APK** and **Share Folder** buttons sit above the cards; dragging an APK/app archive or a folder onto the window does the same. **New Device** dialog: name, API level, image (`google_apis` / `default` / Play Store), device profile (Pixel 10, Pixel 9, Pixel 5, tablet, foldable, …), RAM, CPU cores, data partition size and GPU mode. |
| **Snapshots** | Pick an AVD, **Save Snapshot** while it is running, **Load** a snapshot into a running device, **Boot with this snapshot** when stopped, or **Delete** snapshots (with confirmation). Default quick-boot snapshots and on-disk snapshots are listed with size and date. |
| **SDK Packages** | Installed package list, **Refresh**, **Update platform-tools + emulator**, **Accept licenses**, **Show available Android 37 images**, **Run Setup / Repair**, and an install box accepting aliases like `image-37.2`. |
| **Diagnostics** | Shows SDK root, AVD home, default AVD and config file, plus a full `rootemu doctor` report (KVM, Vulkan GPU, Java, RAM, SDK tools, emulator acceleration, image) with **Copy Report** and **Run Setup / Repair**. |
| **SSL / Pinning** | Manage system CA certificates (Install CA Certificate, Fetch from URL, Apply now, Remove CA), set/disable the global HTTP proxy (port `8080` maps to host `10.0.2.2:8080`), and install/start Frida or run background SSL unpinning for a target package. |
| **Activity** | Live streamed output of every command started from the GUI (start, stop, root, rw, snapshot, SDK, setup) with a task spinner, **Copy** and **Clear**. |

![RootEmu Snapshots page](docs/screenshot-snapshots.png)

Dialogs confirm destructive actions (wipe, delete AVD, delete snapshot); toasts report completion. The GUI needs GTK 4 and libadwaita 1.5+ (`python3-gi`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`). If no display is available, `rootemu menu` and the CLI commands still work.

### Command-line quick start (optional)

```bash
rootemu list                      # show AVDs and state

rootemu start rootphone           # quick boot (snapshot) + wait + adb root
rootemu start rootphone --writable-system   # rootable AVDs already default to writable-system
rootemu rw rootphone              # remount /system writable (auto-reboot once)
rootemu snapshot save rootphone clean
rootemu snapshot list rootphone
rootemu start rootphone --snapshot clean
rootemu stop rootphone            # stop (saved quick-boot snapshot is preserved)
rootemu menu                      # terminal Device Manager (no display needed)
```

Typical output:

```
[rootemu] starting 'rootphone' on emulator-5554 (gpu=host, quick-boot) ...
  waiting for Android to boot  ok
  ok   booted in 8.4s — Android 17 (API 37), userdebug, shell uid 0 (root)
  serial : emulator-5554
  log    : ~/.local/state/rootemu/emulator-rootphone.log
```

---

## Command reference

```
rootemu gui [--start]       # graphical Device Manager (--start quick-boots default AVD)
rootemu                     # with a display: opens the GUI; otherwise menu/setup guidance
rootemu setup [--api 37.2] [--image google_apis|default|google_apis_playstore]
                [--abi x86_64] [--device pixel_10] [--avd NAME] [--no-avd]
                [--no-desktop-shortcuts]
                [--sdk-root PATH] [--avd-home PATH] [--install-deps]
rootemu doctor
rootemu list
rootemu create NAME [--api 37.2] [--image ...] [--device pixel_10]
                       [--ram 3072] [--cores 4] [--disk 6G] [--gpu host] [--force]
rootemu start [AVD] [--headless|--no-window] [--gpu host|swiftshader_indirect]
                [--cold|--no-snapshot] [--snapshot NAME] [--writable-system]
                [--ram MB] [--cores N] [--port N] [--audio] [--boot-anim]
                [--foreground] [--no-wait]
rootemu stop [AVD]
rootemu status [AVD]
rootemu root [AVD]
rootemu rw [AVD]
rootemu shell [--avd AVD] [COMMAND...]
rootemu install [--avd AVD] [--launch] FILE...   # APK/XAPK/APKS/APKM/ZIP/folder
rootemu share [--avd AVD] [--name NAME] HOST_DIR # -> /sdcard/Computer/NAME
rootemu network [--avd AVD] [on|off|toggle|status]
rootemu cert install [--avd AVD] FILE...       # PEM/DER -> persistent system CA
rootemu cert fetch [--avd AVD] URL             # e.g. http://127.0.0.1:8080/cert
rootemu cert list|apply|remove [--avd AVD] [NAME|all]
rootemu proxy [--avd AVD] [HOST:PORT|PORT|off|status]
rootemu frida install|status|stop|unpin [--avd AVD] [--attach] [--background] PACKAGE
rootemu snapshot list [AVD]
rootemu snapshot save AVD NAME
rootemu snapshot load AVD NAME
rootemu snapshot delete AVD NAME
rootemu wipe AVD            # factory reset: delete user data + snapshots
rootemu delete AVD
rootemu sdk list [--available] [--filter TEXT]
rootemu sdk install PACKAGE|image-37.2|image ...
rootemu sdk update [PACKAGE...]
rootemu sdk licenses
rootemu sdk path
rootemu menu                # terminal Device Manager (fallback)
rootemu quickstart          # start default AVD without opening the GUI
```

Global options `--sdk-root PATH` and `--avd-home PATH` may be placed before or after the subcommand.

### Environment / configuration

| Path | Purpose |
|---|---|
| `~/.config/rootemu/config.json` | SDK root, AVD home, default API/tag/abi/device/AVD |
| `~/.config/rootemu/env.sh` | Sourced from `~/.bashrc` and `~/.zshrc` (`ANDROID_HOME`, `ANDROID_AVD_HOME`, `PATH`) |
| `~/.local/state/rootemu/emulator-<avd>.log` | Emulator/QEMU log for each AVD |
| `~/.local/state/rootemu/running-<avd>.json` | Last-launch metadata (pid, port, serial) |

Environment overrides: `ROOTEMU_SDK_ROOT`, `ROOTEMU_AVD_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `ANDROID_AVD_HOME`.

---

## Bug-bounty / security-testing recipes

### Root shell

```bash
rootemu root
rootemu shell id            # uid=0(root) ... context=u:r:su:s0
rootemu shell ls /data/data
```

Google APIs (`google_apis`) and AOSP (`default`) images are `userdebug` builds — no exploits, no Magisk needed. **Play Store images (`google_apis_playstore`) are signed user builds and cannot `adb root`.**

### Burp Suite / mitmproxy CA as a system certificate

```bash
rootemu stop rootphone
rootemu start rootphone --writable-system
rootemu rw rootphone                     # first time: auto-reboots once, then remounts
hash=$(openssl x509 -inform PEM -subject_hash_old -in burp-ca.pem | head -1)
adb push burp-ca.pem /system/etc/security/cacerts/$hash.0
adb shell chmod 644 /system/etc/security/cacerts/$hash.0
adb shell chcon u:object_r:system_file:s0 /system/etc/security/cacerts/$hash.0
rootemu stop rootphone && rootemu start rootphone --writable-system
```

### SSL interception & pinning bypass (Burp Suite / mitmproxy)

RootEmu automates the whole Android 14–17 workflow — the Conscrypt APEX certificate store, namespace injection, proxy and Frida unpinning:

```bash
# 1. Install your proxy CA as a system CA (persists across reboot and quick boot)
rootemu cert install --avd rootphone ~/Downloads/burp-ca.der
#    or fetch it directly from Burp:  rootemu cert fetch --avd rootphone http://127.0.0.1:8080/cert
#    mitmproxy:  rootemu cert install --avd rootphone ~/.mitmproxy/mitmproxy-ca-cert.cer
rootemu cert list --avd rootphone                 # verify it is installed and APPLIED=yes

# 2. Point Android's global HTTP proxy at your host listener
rootemu proxy --avd rootphone 8080          # -> 10.0.2.2:8080 (host loopback in emulator)
rootemu proxy --avd rootphone status
rootemu proxy --avd rootphone off

# 3. Apps that pin certificates: install frida-server and unpin the target
rootemu frida install --avd rootphone
rootemu frida unpin --avd rootphone com.example.app             # spawn with unpinning
rootemu frida unpin --avd rootphone --attach com.example.app    # attach to running app
rootemu frida stop --avd rootphone
```

The same controls are on the GUI **SSL / Pinning** page:

![RootEmu SSL / Pinning page](docs/screenshot-ssl.png)

How it works:

- Custom CAs are stored in the host AVD folder (`~/.android/avd/<avd>.avd/rootemu-certs/<hash>.0`, so they survive guest snapshot rollback and `/data` wipes) and synced to `/data/local/tmp/rootemu-certs/` on start. They are staged with all system CAs into `/data/local/tmp/rootemu-cacerts`; `rootemu cert apply` bind-mounts the staged store over `/apex/com.android.conscrypt/cacerts` in init, Zygote and every running process's mount namespace. Because `/apex` is private/read-only on Android 14+, direct copying to `/system/etc/security/cacerts` alone no longer works.
- `rootemu start` automatically re-applies saved CAs after every boot and quick-boot restore, so the setup is one-time.
- **Android 17 caveat:** API 37 apps enforce Certificate Transparency (CT) for system-trusted CAs, so a custom MitM CA can still be rejected by apps targeting API 37 even when it is installed. Use `rootemu frida unpin` (bundled `rootfs/ssl-unpin.js`: SSLContext/TrustManager, OkHttp CertificatePinner, HostnameVerifier, WebView SSL errors, native BoringSSL hooks) for those apps. Hardened apps with custom native TLS or anti-Frida checks may need app-specific scripts (HTTP Toolkit / Medusa / apk-mitm).
- Use only on devices and apps you are authorized to test.

### Frida server (manual)

```bash
rootemu root
adb shell 'getprop ro.product.cpu.abi'      # x86_64
adb push frida-server /data/local/tmp/
adb shell 'chmod 755 /data/local/tmp/frida-server && /data/local/tmp/frida-server &'
frida -U -f com.target.app
```

### Clean snapshot for repeatable testing

```bash
rootemu start rootphone --cold
# configure device / install app / certificate
rootemu snapshot save rootphone pre-exploit
... test and break things ...
rootemu start rootphone --snapshot pre-exploit     # instant rollback
```

### Headless automation / CI

```bash
rootemu start rootphone --headless --cold --no-wait
# run adb/tests, then
rootemu stop rootphone
```

### Multiple parallel devices

```bash
rootemu create fuzz1 --api 37.2 --image default --ram 2048 --cores 2 --disk 4G
rootemu start rootphone
rootemu start fuzz1          # automatically picks emulator-5556
rootemu status
rootemu shell --avd fuzz1 getprop ro.build.version.release
```

---

## How it works

```
┌──────────── rootemu-gui (GTK4 / libadwaita) ────────────┐
│  Devices · Snapshots · SDK Packages · Diagnostics · Activity │
└───────────────────────────┬───────────────────────────────┘
                            │ runs rootemu commands
┌───────────────────────────┴───────────────────────────────┐
│  rootemu (Python, stdlib only)                          │
│  setup / doctor / sdk / create / start / stop / root / rw │
│  snapshot / wipe / delete / gui / menu / quickstart       │
└───────────────┬──────────────────────────────┬────────────┴─────────────┐
                │                              │                          │
      sdkmanager / avdmanager          emulator (QEMU + KVM)                adb
                │                              │                              │
     ~/Android/Sdk (or --sdk-root)    AVD in ~/.android/avd          emulator-5554
       cmdline-tools/latest            rootphone.avd/config.ini       adb root / remount
       platform-tools (adb)            system image (Android 17)      snapshots / emu cmds
       emulator 37.x                   snapshots/default_boot
```

- **SDK**: `/cmdline-tools/latest`, `platform-tools`, `emulator`, `system-images/android-37.2/google_apis/x86_64` (revision 8).
- **AVD**: created by `avdmanager` with a Pixel device profile, then tuned in `config.ini` (`hw.ramSize`, `hw.cpu.ncore`, `disk.dataPartition.size`, `hw.keyboard=yes`, `hw.gpu.enabled=yes`, `hw.gpu.mode=host`, `showDeviceFrame=no`).
- **System image fallback**: Google's `sys-img2-3.xml` is parsed for the exact package; resumable `curl`, SHA-1 check, unzip and a generated `package.xml` (sys-img2/03 namespace, classic `<abi>` element — the v5 schema breaks `avdmanager` with an empty ABI list).
- **Root**: `adb root` on userdebug images; `rw` relies on the emulator's `-writable-system` overlayfs and handles the one-time reboot and re-remount.
- **Quick boot**: the emulator's native snapshot mechanism (`default_boot` on exit, restored on next start; named snapshots with `-snapshot NAME` / `adb emu avd snapshot ...`). Writable-system sessions always cold-boot with snapshots disabled so they never overwrite the quick-boot snapshot; the emulator gets extra shutdown time (`ANDROID_EMULATOR_WAIT_TIME_BEFORE_KILL=120`) so the snapshot save completes reliably.

### Project layout

```
RootEmu/
├── rootemu                      # main CLI engine (single-file Python 3, stdlib only)
├── rootemu-gui                  # graphical Device Manager (GTK4 / libadwaita)
├── rootfs/                      # freestanding su client + rootemu-sud daemon (+ C sources/build.sh)
├── install.sh                   # one-command installer (deps + deb + setup)
├── uninstall.sh                 # uninstaller (--purge removes SDK/AVDs too)
├── scripts/build_deb.sh         # builds dist/rootemu_<version>_all.deb
├── debian/
│   ├── postinst, postrm         # desktop/icon cache refresh
│   └── copyright                # Debian copyright
├── packaging/
│   ├── rootemu.png              # 512 px app icon (preview copy)
│   ├── icons/                   # app icon at 512, 256, 128 and 64 px
│   ├── rootemu.desktop          # "RootEmu Device Manager" launcher
│   ├── rootemu-quick.desktop    # "Start Root Android Emulator" launcher
│   ├── rootemu.bash-completion
│   └── rootemu.1                # man page
├── docs/                        # GUI screenshots
├── README.md
└── LICENSE                      # MIT
```

---

## Uninstall

```bash
./uninstall.sh            # removes the package/launchers; keeps SDK, AVDs and config
./uninstall.sh --purge    # also deletes SDK, AVDs, config and shell hooks
```

Or manually: `sudo apt remove rootemu` (leaves `~/.config/rootemu`, SDK and AVDs intact).

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| `KVM not available for your user` | Enable SVM/VT-x in BIOS; `sudo usermod -aG kvm $USER`; log out/in. Check `ls -l /dev/kvm` and `emulator -accel-check`. |
| `sdkmanager` download drops at ~34% | RootEmu's manual fallback handles it; if a raw `sdkmanager` call failed, just re-run `rootemu setup` (or `rootemu sdk install image-37.2`). |
| `avdmanager` says `Package path is not valid ... null` | The system image directory has no `package.xml`; `rootemu setup` / any `rootemu` AVD command repairs it automatically (`ensure_image_package_xml`). |
| Emulator boots slowly | First boot after image install/unpack is slow (30–120 s). RootEmu auto-creates `default_boot` after the first boot if no valid snapshot exists; later `rootemu start` restores quickly. Save new snapshots explicitly from the Snapshots page or `rootemu snapshot save <avd> default_boot` (stopping no longer overwrites the quick-boot snapshot). Keep AVD data on an SSD if possible. |
| `adb root` says `adbd cannot run as root in production builds` | You are using a `google_apis_playstore` image. Create with `--image google_apis` (or `default`). |
| `rootemu rw` says not started with writable system | Restart with `rootemu stop <avd> && rootemu start <avd> --writable-system`, then `rootemu rw <avd>`. |
| Out of disk space | Each snapshot can take ~1–2 GB. Delete old snapshots (`rootemu snapshot delete`), wipe (`rootemu wipe <avd>`) or move the AVD home with `--avd-home` / `~/.config/rootemu/config.json`. |
| Low host RAM warning (`Suggested minimum system RAM ... 16384 MiB`) | Harmless Pixel 10 profile suggestion; the emulator still runs with 13 GB host RAM. Use `--ram 2048 --cores 2` or `--headless` on smaller machines. |
| Emulator window is black / slow on Wayland | Try `rootemu start <avd> --gpu swiftshader_indirect`, or run headless. |
| `rootemu` says the GUI is not installed, or the window does not open | Install the GUI dependencies (`sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 libadwaita-1-0`) and re-install RootEmu; run `rootemu gui` from a terminal to see errors. On systems without a display, use `rootemu menu` or the CLI commands. |

---

## Development

```bash
python3 -m py_compile rootemu rootemu-gui
./rootemu --help
./scripts/build_deb.sh
dpkg-deb -I dist/rootemu_1.6.0_all.deb
desktop-file-validate packaging/rootemu.desktop packaging/rootemu-quick.desktop
```

The engine (`rootemu`) uses only the Python standard library. The GUI (`rootemu-gui`) uses PyGObject with GTK 4 and libadwaita via the system packages `python3-gi`, `gir1.2-gtk-4.0` and `gir1.2-adw-1` (>= 1.5); no pip installs are needed.

## License

MIT — see [LICENSE](LICENSE). RootEmu downloads and manages Google's Android SDK and Emulator, which are governed by Google's Android SDK License Agreement (accepted during `rootemu setup`).
