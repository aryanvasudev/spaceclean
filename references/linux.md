# spaceclean-linux

Perform safe, evidence-based Linux storage audits and cleanups across any major distro. Never break the OS, never uninstall required packages, never delete personal data or unrecoverable files silently, ask concise confirmation questions for borderline items, and always report exact before/after disk usage.

For the full cross-distro target list (including tools that may not be installed on every machine — Snapper, Timeshift, Nix, zypper, apk, Homebrew, Ollama, Steam/Proton, libvirt, Vagrant, AUR helpers, etc.), read [linux-catalog.md](linux-catalog.md) when scanning unfamiliar setups or hunting extra space.

## Safety Tiers

Classify every cleanup candidate into one of three tiers before acting:

- **Tier 1 — Auto-safe (execute without asking when user asks to clean waste):**
  - Config/cache/state dirs of apps the user explicitly asked to uninstall — *only after* verifying no user notes, databases, vaults, or `.bak` backups sit inside.
  - Strictly regenerable user caches for **non-running** apps: package manager caches (`npm`, `uv`, `pip`, `go-build`, `pnpm` cache, `yarn`, `bun`, `cargo` archive cache, `libdnf5`), `thumbnails`, `gnome-software`/`discover` icon caches, `mesa_shader_cache`, `prisma`, inactive browser HTTP caches (never `~/.config/<browser>` profiles/logins/bookmarks), inactive Electron `Cache`/`Code Cache`/`GPUCache`.
  - Dangling-only container images (`podman image prune -f` or `docker image prune -f` — never `-a` or `--volumes`).

- **Tier 2 — Ask the user first (always confirm before deleting):**
  - `~/.local/share/Trash` (always list the top largest items inside first).
  - Project build/dependency dirs (`node_modules`, `.next`, `.venv`, `target`, `dist`, `build`, `.gradle`, etc.) — unless the user explicitly requested deleting those specific dirs.
  - Caches of currently running browsers or desktop apps (ask them to close the app or confirm skip).
  - App config/data dirs containing real user files, notes, DBs, or `.bak` backups; orphaned `~/.var/app/<app-id>` dirs of uninstalled Flatpaks.
  - Large tool/model caches (Ollama/LM Studio/Hugging Face models, Android AVDs/NDK/SDK system-images, Gradle/Cargo/pnpm stores, Copilot/Codex runtimes, Steam/Lutris/Wine/Bottles prefixes).
  - Non-dangling container caches/images/stopped containers/volumes, VM images (`*.vdi`, `*.vmdk`, `*.qcow2`, `*.ova`), Vagrant boxes.
  - Installer/archive leftovers in `~/Downloads` (`*.iso`, `*.rpm`, `*.deb`, `*.AppImage`, large `.zip`/`.tar.gz`).
  - Old kernels (keep running kernel + at least 1 fallback), Btrfs/Snapper/Timeshift snapshots (only via their own CLI, never `rm -rf`).
  - System-level removals requiring `sudo`, explicitly-installed unused Flatpak SDKs missed by `--unused`, or removing `snapd` itself.

- **Tier 3 — Never delete automatically (protect & warn):**
  - Source code, `.env` files, secrets/API-key folders, SSH/GPG keys, active databases/volumes.
  - Browser profiles, cookies, bookmarks, saved passwords, Service Worker `CacheStorage` (may hold offline PWA data).
  - Personal documents, backups, photos, and dotfile/reference repos that happen to share an app's name.
  - Running kernel, core desktop/boot/networking packages, and anything that fails a dry-run check.

## Hard Rules

- Never bypass `sudo` or authentication prompts. Test `sudo -n true` first; if a password is required, run Tier 1 user-space cleanup directly and give the user one dry-run-verified `sudo` command block.
- Never delete system packages without running a dry-run simulation first and inspecting the full removal list.
- Never use `pkill -f 'pattern'` inside a shell command containing that same pattern (it kills the wrapper shell). Stop processes by exact PID (`kill <pid>`) or bracketed pattern (`pkill -f '[p]attern'`).
- Never `rm -rf` Btrfs/Snapper/Timeshift snapshots directly — always use the snapshot tool's CLI.

## Workflow

### 1. Capture Baseline & Scan (Read-Only)

Locate this skill's directory (commonly `~/.agents/skills/spaceclean` or symlinked into the agent's skills dir) and run its read-only scanner:

```bash
bash <skill-dir>/scripts/scan_linux.sh
```

Record exact baseline numbers **before** deleting anything:
- `df -hT / /home` (Used, Avail, Use%)
- On Btrfs, also record `btrfs filesystem usage /` (exact GiB used/free). Explain briefly in the final report when apparent `du` sizes deleted exceed actual GiB freed due to Btrfs compression/reflinks.
- Non-interactive sudo status: `sudo -n true 2>/dev/null && echo "SUDO_NOPASSWD" || echo "SUDO_NEEDS_PASS"`

### 2. Audit Requested Apps Completely

When the user names apps to uninstall, check every install mechanism and leftover location (do not stop after checking one package manager):
1. **System packages**: `rpm -qa` (Fedora/RHEL), `dpkg -l` (Debian/Ubuntu), `pacman -Qs` (Arch), `zypper se -i` (openSUSE), `apk info` (Alpine), `brew list` (Linuxbrew). Include split packages, kernel modules (`akmod-*`, `kmod-*`, DKMS), guest additions, and language packs.
2. **Flatpak (`--system` and `--user`)**: list apps with their runtimes and list all runtimes with installation scope and size. Detect:
   - Runtimes duplicated in both `system` and `user`.
   - Orphaned Wine/32-bit/extra extensions (`org.winehq.*`, `*.Compat.i386`, `*.GL32.*`, `*.VAAPI.*.i386`).
   - Explicitly-installed unused SDKs missed by `--unused` (verify zero installed apps reference that SDK branch before recommending removal, and reassure the user that Flatpak re-downloads anything a future app needs).
   - Orphaned `~/.var/app/<app-id>` user data dirs whose Flatpak app is no longer installed (Tier 2 — ask before deleting!).
3. **Snap**: `snap list --all`. Check for disabled old revisions (safe to remove) and whether the target app is the *only* installed snap app (if so, note unused base/runtime snaps and optionally `snapd` itself).
4. **Unowned / manual / language-manager installs**: inspect `.desktop` files' `Exec=` lines in `/usr/share/applications` and `~/.local/share/applications`, check ownership (`rpm -qf`, `dpkg -S`, `pacman -Qo`), and for unowned Python wrappers check `python3 -m pip show <pkg>` + `dist-info/RECORD` (plus separate `.desktop` file removal). Check `npm list -g`, `pipx list`, `cargo install --list`, `/opt/*`, `/usr/local/bin/*`, and AppImages.
5. **Processes, services, autostart, VMs, leftovers**: check `pgrep -af`, `systemctl` / `systemctl --user`, `/etc/xdg/autostart`, `~/.config/autostart`, VM disk images (`*.vdi`, `*.vmdk`, `*.qcow2`, `*.ova`, `*.ovf`), and user dirs (`~/.config`, `~/.local/share`, `~/.local/state`, `~/.var/app`, `~/snap`). Do **not** confuse a dotfile/reference repo sharing the app's name with an installed app.

### 3. Run Safety Gates

1. **Dry-run every system package removal** (see [linux-catalog.md](linux-catalog.md) for all distro commands):
   - Fedora: `dnf5 remove --assumeno <pkgs>` (check `dnf5 autoremove --assumeno` separately; skip if low value or removes shared libs).
   - Debian/Ubuntu: `apt-get remove --dry-run <pkgs>`
   - Arch: `pacman -Rs --print <pkgs>`
   - openSUSE: `zypper remove --dry-run <pkgs>`
   - Flatpak: `flatpak uninstall --system --unused <<< "n"` and `flatpak uninstall --user --unused <<< "n"`
   Inspect the full output to confirm no desktop, boot, networking, or locale data is pulled in (check empty metapackages with `rpm -ql` / `dpkg -L` if unsure).
2. **Inspect user app config dirs before deleting**: check `backup/`, `Local Storage/leveldb/`, SQLite/DB files, vaults, and docs. If real user files exist, **keep** them and ask the user.
3. **Check running apps/browsers before clearing caches**: run `pgrep -af` and `lsof +D <cache_dir>`. An idle D-Bus stub with zero open files is safe to clear; an active browser window is not.
4. **4-gate check for project build caches**:
   Candidate dirs: `node_modules`, `.next`, `.nuxt`, `.svelte-kit`, `.turbo`, `.parcel-cache`, `.venv`, `venv`, `__pycache__`, `.pytest_cache`, `.mypy_cache`, `.ruff_cache`, `target`, `build`, `.gradle`, `dist`, `vendor`, `Pods`.
   A project cache is eligible **only when all 4 pass**:
   - **Manifest/lockfile exists** in parent dir (`package.json` + lockfile for JS; `pyproject.toml`/`requirements*.txt`/`uv.lock`/`Pipfile.lock` for Python; `Cargo.toml` for Rust; `pom.xml`/`build.gradle*` for JVM; `composer.json`/`Gemfile`/`go.mod`/`Podfile` accordingly).
   - **Zero git-tracked files** inside the dir (`git -C <repo> ls-files <relpath>` is empty).
   - **No running process** uses that project (`pgrep -af`).
   - **Exact subdir only** — never delete source code, `.env`, secrets, DBs, or assets; record its restore command (`npm ci`, `pnpm install`, `uv sync`, `cargo build`, etc.).

### 4. Ask the User Before Tier 2 Actions

After running the scan (and optionally executing clearly-requested Tier 1 cleanups), **ask one concise, batched confirmation message** covering any meaningful Tier 2 items found — never interrogate one item at a time.

Use your environment's interactive multi-choice question tool if available; otherwise present a short numbered checklist showing **exact size + contents summary + risk/restore note**. Ask only about items that actually exist and are meaningful (>~50 MB, or user-data backups):
- Empty Trash? (list top 3–5 largest files & total size)
- Clear verified project build caches? (list paths, sizes, restore commands)
- Clear running browser/app caches once closed?
- Delete leftover user files/backups inside an uninstalled app's config dir? (list exact filenames)
- Prune non-dangling container caches/stopped containers/volumes, VM images, or Snap disabled revisions?
- Remove old/unused Flatpak SDKs, Android AVDs/SDKs, local LLM models, or `~/Downloads` installers/ISOs?
- Remove `snapd` itself if the last snap app is being removed?
- Set journal vacuum target (default `100M` or `2weeks`) / remove old kernels (always keeping current + 1 fallback)?

Wait for the user's answer before touching any Tier 2 item.

### 5. Execute Approved Cleanups & Verify

1. Stop any running process of a requested app by exact PID and confirm it exited.
2. Execute Tier 1 + user-approved Tier 2 user-space cleanups.
3. Run `sync` and re-measure `df -h /` (plus `btrfs filesystem usage /` on Btrfs).
4. Verify deleted paths are gone and, after the user runs any `sudo` block, verify system packages (`rpm -q`, `dpkg -l`, `pacman -Q`, `flatpak info`, `snap list`) and report final updated numbers.

### 6. Mandatory Final Report Format

Always end with these sections in this order (concise, concrete numbers, exact paths):

1. **Storage Status (Old vs New)** — markdown table with `Used`, `Free`, `Usage %`, `Change` from `df -h /` (plus exact Btrfs GiB rows on Btrfs). Note if `sudo` steps are still pending.
2. **Already Cleaned / Uninstalled** — exact items removed, sizes reclaimed, and restore commands for any cleared project caches (`npm ci`, `uv sync`, `cargo build`, etc.).
3. **Requested Apps Status** — table listing each app, install method, what was removed, and remaining action (omit if user did not request specific apps).
4. **Verified `sudo` Commands** (only if root actions remain) — one clean, commented bash block ordered:
   1. System packages (`dnf` / `apt` / `pacman` / `zypper` / `apk`)
   2. Unowned system `pip`/manual installs + `.desktop` files
   3. Snap apps + disabled revisions + unused base runtimes (optional `snapd` note)
   4. Unused system Flatpak runtimes (+ any explicitly-installed unused SDKs, with 1-line proof zero current apps use them)
   5. Root package caches, `journalctl --vacuum-size=100M`, crash dumps (`/var/lib/systemd/coredump/*`, `/var/crash/*`)
   Include a 1-line dry-run safety summary above the block.
5. **Left Intact / Optional Cleanups** — grouped by *user data / backups* (exact filenames), *Trash summary*, *running caches*, *project caches skipped or awaiting confirmation*, and *large dev/tool/system items*, each with size and risk note. Invite the user to pick items and report back after running the `sudo` block so you can verify final storage status.
