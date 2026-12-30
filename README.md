# tidy

A short, cross-agent skill for safe, evidence-based storage cleanup and complete app uninstallation.

Installs as **`tidy`** and routes by OS:
- **`tidy-linux`** — ready (Fedora, Debian/Ubuntu, Arch, openSUSE, NixOS, Alpine)
- **`tidy-windows`** — planned (will be authored on Windows)

Works with **Claude Code**, **Codex**, **Antigravity / Gemini**, **GitHub Copilot**, **OpenCode**, and any agent that supports the `SKILL.md` convention.

## What `tidy-linux` Does

- Captures exact before/after disk usage (`df -hT` + `btrfs filesystem usage` on Btrfs, explaining compression/reflink differences).
- Locates requested apps across **every** install source: `dnf`/`dnf5`, `apt`/`dpkg`, `pacman`/AUR, `zypper`, `apk`, `nix`, `brew`, Flatpak (`--system` & `--user`), Snap, unowned `pip` installs, `.desktop` files, systemd units, autostart entries, and VM disk images.
- Audits extra Linux waste beyond app caches: duplicate Flatpak runtimes, unused explicitly-installed Flatpak SDKs, orphaned `~/.var/app/*` data, disabled Snap revisions, journal logs, crash dumps, dangling container images, Snapper/Timeshift snapshots, local LLM models, and project build caches (`node_modules`, `.next`, `.venv`, `target`, `dist`, `build`, `.gradle`, `vendor`, `Pods`).
- Enforces **3 safety tiers**:
  - **Tier 1 (auto-safe):** regenerable inactive dev/browser/thumbnail caches, dangling-only container images, verified-empty uninstalled app leftovers.
  - **Tier 2 (asks first):** Trash, project build caches, running browser caches, backups inside app configs, orphaned Flatpak user data, old kernels, snapshots, VMs, installers in `~/Downloads`, unused SDKs/models, non-dangling container data.
  - **Tier 3 (protected):** source code, `.env`/API-key dirs, browser profiles/logins, active databases/volumes, personal documents/backups, running kernel + 1 fallback.
- Dry-runs system package removals before producing a single copy-pasteable `sudo` block when root access requires a password.
- Outputs a structured final report with old vs new storage status, what was cleaned, restore commands for cleared project caches, verified `sudo` commands, and optional items left intact.

## Structure

```text
tidy/
├── SKILL.md                    # name: tidy — OS router (tidy-linux now, tidy-windows planned)
├── README.md
├── LICENSE                     # MIT
├── references/
│   ├── linux.md                # tidy-linux workflow, safety tiers, confirmation flow, report template
│   └── linux-catalog.md        # Cross-distro Linux cleanup reference
└── scripts/
    └── scan_linux.sh           # Read-only, distro-agnostic Linux storage scanner
```

## Install

```bash
git clone https://github.com/aryanvasudev/tidy.git ~/.agents/skills/tidy
chmod +x ~/.agents/skills/tidy/scripts/scan_linux.sh

# Or keep the repo in ~/Documents/Projects/tidy and symlink:
# ln -sfn ~/Documents/Projects/tidy ~/.agents/skills/tidy

# Link for whichever agents you use:
for dir in \
  ~/.claude/skills \
  ~/.codex/skills \
  ~/.gemini/config/skills \
  ~/.copilot/skills \
  ~/.config/opencode/skills; do
  mkdir -p "$dir"
  ln -sfn ~/.agents/skills/tidy "$dir/tidy"
done
```

## Usage

Ask your coding agent naturally:

- *"Run tidy to clean up my storage safely and tell me old vs new disk space."*
- *"Use tidy to uninstall VirtualBox, LibreOffice, and Quick Share completely with leftovers."*
- *"Scan what's eating disk space, clear safe caches, and ask before touching Trash or project folders."*

## License

MIT — see [LICENSE](LICENSE).
