# spaceclean-linux Cleanup Catalog

Cross-distro reference of common Linux disk hogs, safe cleanup commands, dry-run checks, and risk tiers. Consult this when auditing unfamiliar distros or hunting extra space beyond user caches.

## Table of Contents
1. [Package Managers & Old Kernels](#1-package-managers--old-kernels)
2. [Universal App Formats (Flatpak, Snap, AppImage)](#2-universal-app-formats-flatpak-snap-appimage)
3. [Logs, Crash Dumps, Temp & Snapshots](#3-logs-crash-dumps-temp--snapshots)
4. [Containers, VMs & Gaming](#4-containers-vms--gaming)
5. [Developer, Mobile & AI Tool Caches](#5-developer-mobile--ai-tool-caches)
6. [Browsers, Desktop Apps & User Leftovers](#6-browsers-desktop-apps--user-leftovers)

---

## 1. Package Managers & Old Kernels

| Distro / Manager | Dry-Run Check | Remove App | Clear Package Cache | Orphans / Extras |
|---|---|---|---|---|
| **Fedora / RHEL (`dnf5`/`dnf`)** | `dnf5 remove --assumeno <pkgs>` | `sudo dnf remove -y <pkgs>` | `sudo dnf clean all` + `/var/cache/dnf5daemon-server/*` `/var/cache/PackageKit/*` | `dnf5 repoquery --unneeded`; old kernels: `rpm -q kernel` + `sudo dnf remove --oldinstallonly`; check `/var/cache/akmods`, `/var/cache/fwupd`, `*.rpmsave`/`*.rpmnew` |
| **Debian / Ubuntu / Mint (`apt`)** | `apt-get remove --dry-run <pkgs>` | `sudo apt purge -y <pkgs>` | `sudo apt clean` (or `autoclean`) | `apt-get autoremove --dry-run`; residual configs: `dpkg -l \| awk '/^rc/ {print $2}'`; old kernels: keep running (`uname -r`) + 1 fallback |
| **Arch / Manjaro / CachyOS (`pacman`)** | `pacman -Rs --print <pkgs>` | `sudo pacman -Rns <pkgs>` | `sudo paccache -rk1` (keep 1 old ver) or `paccache -ruk0` (uninstalled) | Orphans: `pacman -Qtdq`; AUR caches: `~/.cache/yay`, `~/.cache/paru`, `~/.cache/pikaur`; check `*.pacsave`/`*.pacnew` |
| **openSUSE (`zypper`)** | `zypper remove --dry-run <pkgs>` | `sudo zypper remove -u <pkgs>` | `sudo zypper clean --all` | `zypper packages --unneeded`; snapshots via `snapper` (never `rm -rf`) |
| **Alpine (`apk`)** | `apk del -s <pkgs>` | `sudo apk del <pkgs>` | `sudo rm -rf /var/cache/apk/*` | — |
| **Nix / NixOS (`nix`)** | `nix-collect-garbage --dry-run` | Profile/flake edit | `nix-collect-garbage -d` (Tier 2 — removes rollback gens!) | `nix-store --optimise` (hardlinks duplicates safely) |
| **Linuxbrew (`brew`)** | `brew cleanup --prune=all -n` | `brew uninstall <pkg>` | `brew cleanup --prune=all` | `brew autoremove --dry-run` |

## 2. Universal App Formats (Flatpak, Snap, AppImage)

- **Flatpak**
  - Check both `--system` and `--user`: `flatpak list --app --columns=application,runtime,installation` and `flatpak list --runtime --columns=application,branch,installation,size`.
  - Unused runtimes (dry-run by piping `n`): `flatpak uninstall --system --unused` and `flatpak uninstall --user --unused`.
  - Watch for **duplicate runtimes** installed in both `system` and `user`.
  - Watch for **leftover Wine / 32-bit runtimes**: `org.winehq.Wine.*`, `org.freedesktop.Platform.Compat.i386`, `*.GL32.*`, `*.VAAPI.*.i386`, `*.codecs_extra.i386`.
  - Watch for **explicitly-installed unused SDKs** (e.g. `org.freedesktop.Sdk//<old-branch>`): `--unused` won't catch them, and they keep duplicate GL/VAAPI extensions alive. Verify zero apps use that branch, confirm with user (Tier 2), then uninstall + re-run `--unused`.
  - Check **orphaned user data** in `~/.var/app/<app-id>` whose app is no longer in `flatpak list --app` (Tier 2 — may hold saves/settings!).
  - Optional repair/prune: `flatpak repair` (system/user).
- **Snap**
  - List all including disabled revisions: `snap list --all`.
  - **Disabled old revisions** (safe Tier 2): `sudo snap remove <name> --revision=<rev>`.
  - **Last snap app removed**: also remove unused bases (`gnome-*`, `gtk-common-themes`, `core*`, `bare`) with `sudo snap remove --purge <name>`. Optionally ask if user wants `sudo dnf remove snapd` / `sudo apt purge snapd`.
  - Download cache: `/var/lib/snapd/cache/*` (safe to clear with `sudo`, regenerable).
- **AppImage**
  - Check `~/Applications`, `~/AppImages`, `~/Downloads`, and Gear Lever dirs for obsolete `.AppImage` files (Tier 2) and stale `~/.local/share/applications/*.desktop` entries.
- **Unowned / Language-Manager Installs**
  - System `pip` installs: `python3 -m pip show <pkg>` and inspect `dist-info/RECORD`; remove with `sudo pip3 uninstall -y --break-system-packages <pkg>` plus any unowned `/usr/share/applications/*.desktop` file.
  - Check `pipx list`, `npm list -g --depth=0`, `cargo install --list`, `go/bin`, `/opt/*`, `/usr/local/bin/*`.

## 3. Logs, Crash Dumps, Temp & Snapshots

- **Systemd journal**: `journalctl --disk-usage` → `sudo journalctl --vacuum-size=100M` (or `--vacuum-time=2weeks`).
- **Crash dumps**: `/var/lib/systemd/coredump/*` (systemd-coredump), `/var/crash/*` (Ubuntu Apport). Safe to clear once user does not need crash backtraces.
- **Rotated old logs**: `/var/log/*.gz`, `/var/log/*.1`, `/var/log/messages-*`, `/var/log/syslog.*` (never delete active log files or directories).
- **Persistent temp**: `/var/tmp/*` (inspect ages; skip `systemd-private-*` and active caches). `/tmp` is usually `tmpfs` (RAM), not disk.
- **Btrfs / Snapper / Timeshift snapshots** (Tier 2 — NEVER `rm -rf`!):
  - Snapper: `sudo snapper list` → `sudo snapper delete <range>` (keep recent known-good snapshots).
  - Timeshift: `sudo timeshift --list` → `sudo timeshift --delete --snapshot '<name>'`.
  - Check `btrfs filesystem usage /` and `btrfs subvolume list /` (needs root).
- **Backup tools** (Tier 2 — ask first): Déjà Dup, Borg, Restic, `*-backups` folders in `~` or `~/Desktop`.

## 4. Containers, VMs & Gaming

- **Docker** (`docker system df`):
  - Tier 1 (safe): `docker image prune -f` (dangling `<none>` images only).
  - Tier 2 (confirm): `docker builder prune` (build cache), `docker container prune`, `docker image prune -a` (unused images), `docker volume prune` (persistent data — warn loudly!).
- **Podman** (`podman system df`):
  - Tier 1 (safe): `podman image prune -f` (dangling only).
  - Tier 2 (confirm): `podman system prune`, `podman volume prune` (warn about DB data!).
- **LXC / LXD / Incus / Distrobox / Toolbox**: check unused containers & cached images (Tier 2).
- **VMs** (Tier 2 — confirm before deleting!):
  - VirtualBox: `*.vdi`, `*.vmdk`, `*.ova`, `*.ovf`, `~/VirtualBox VMs`.
  - QEMU/KVM/libvirt: `/var/lib/libvirt/images/*.qcow2`, `~/.local/share/libvirt/images`.
  - Vagrant: `~/.vagrant.d/boxes`.
  - ISOs: `~/Downloads/*.iso`, `~/ISOs`.
- **Gaming / Wine** (Tier 2 — may hold game saves or shader caches!):
  - Wine / Bottles / Lutris / Heroic: `~/.wine`, `~/.local/share/bottles`, `~/.local/share/lutris`, `~/.local/share/umu` (Steam Linux Runtime).
  - Steam: `~/.local/share/Steam/steamapps/shadercache` (regenerable), `compatdata` (Proton prefixes — warn about non-cloud game saves!).

## 5. Developer, Mobile & AI Tool Caches

- **JS / TS**:
  - Tier 1: `npm cache clean --force`, `~/.npm/_npx`, `~/.cache/pnpm`, `~/.yarn/cache`, `~/.bun/install/cache`, `~/.cache/node-gyp`, `~/.cache/prisma`, `~/.cache/ms-playwright`, `~/.cache/Cypress`, `~/.cache/electron`.
  - Tier 2: `~/.local/share/pnpm/store` (prefer `pnpm store prune` first).
- **Python**:
  - Tier 1: `uv cache clean`, `~/.cache/pip`, `~/.cache/poetry`, `~/.cache/pypoetry`, `~/.cache/ruff`, `~/.cache/mypy`, `~/.cache/pytest`.
  - Tier 2: `~/.conda/pkgs`, `~/miniconda3/pkgs` (`conda clean --all --dry-run`), `~/.cache/huggingface`, `~/.cache/torch`.
- **Rust / Go / C++ / JVM / Mobile**:
  - Tier 1: `~/.cache/go-build`, `~/.cache/ccache`, `~/.cargo/registry/cache` (compressed tarballs).
  - Tier 2: `~/.cargo/registry/src`, `~/go/pkg/mod/cache`, `~/.rustup/toolchains` (unused toolchains), `~/.gradle/caches`, `~/.gradle/wrapper/dists`, `~/.m2/repository`, `~/.cache/bazel`, `~/.cache/JetBrains`, `~/.android/avd` (emulators), `~/.android/android-ndk*`, `~/Android/Sdk/system-images`.
- **AI / Local LLMs** (Tier 2 — large re-downloads!):
  - Ollama: `~/.ollama/models`, `/usr/share/ollama/.ollama/models` (`ollama list` / `ollama rm`).
  - LM Studio: `~/.cache/lm-studio`.
  - Coding agent caches/runtimes: `~/.cache/copilot`, `~/.cache/codex-runtimes`, `~/.config/Code/CachedExtensionVSIXs`, `~/.config/Code/Cache`.
- **Project Build/Dependency Caches** (verify all 4 gates in [linux.md](linux.md)!):
  - `node_modules`, `.next`, `.nuxt`, `.svelte-kit`, `.turbo`, `.parcel-cache`, `dist`, `.venv`, `venv`, `__pycache__`, `.pytest_cache`, `.mypy_cache`, `.ruff_cache`, `target`, `build`, `.gradle`, `vendor`, `Pods`.

## 6. Browsers, Desktop Apps & User Leftovers

- **Browser HTTP caches (Tier 1 *only when closed*, never touch `~/.config/<browser>` profiles!)**:
  - `~/.cache/google-chrome`, `~/.cache/chromium`, `~/.cache/BraveSoftware`, `~/.cache/microsoft-edge`, `~/.cache/mozilla`, `~/.cache/vivaldi`, `~/.cache/opera`, `~/.cache/zen`, `~/.cache/librewolf`, `~/.cache/net.imput.helium`, `~/.cache/google-chrome-headless`.
  - Note: `~/.config/<browser>/*/Service Worker/CacheStorage` is **Tier 2** (may hold offline PWA state).
- **Electron / Chat / Media app caches (Tier 1 *only when closed*)**:
  - `Cache`, `Code Cache`, `GPUCache` inside Discord, Slack, Teams, VS Code, Obsidian, etc.
  - `~/.cache/spotify` (Tier 1, regenerable offline cache).
- **Desktop / Indexer / Store caches (Tier 1)**:
  - `~/.cache/thumbnails`, `~/.cache/fontconfig`, `~/.cache/mesa_shader_cache`, `~/.cache/nvidia`, `~/.cache/tracker3`, `~/.cache/localsearch3`, `~/.cache/gnome-software`, `~/.cache/discover`.
- **Trash (Tier 2 — always summarize top items & ask first!)**:
  - `~/.local/share/Trash/files` and `~/.local/share/Trash/info`.
- **Broken desktop shortcuts & leftovers**:
  - Inspect `~/.local/share/applications/*.desktop` pointing to deleted binaries/AppImages.
  - Check `~/Downloads` for old `*.iso`, `*.rpm`, `*.deb`, `*.AppImage`, and duplicate archives (Tier 2).
