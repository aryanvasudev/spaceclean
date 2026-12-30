# spaceclean

Free disk space safely with your coding agent — without guessing what is safe to delete.

[![skills.sh](https://img.shields.io/badge/skills.sh-aryanvasudev%2Fspaceclean-111111?logo=github)](https://skills.sh)
[![CI](https://github.com/aryanvasudev/spaceclean/actions/workflows/ci.yml/badge.svg)](https://github.com/aryanvasudev/spaceclean/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20Windows%20(planned)-4c1)](https://github.com/aryanvasudev/spaceclean#platforms)

`spaceclean` installs as a single cross-agent skill and routes by OS. It scans read-only first, enforces strict safety tiers, asks before touching anything ambiguous, dry-runs system removals, and prints exact before/after storage numbers.

## Install

```bash
# Install globally across detected coding agents
npx skills add aryanvasudev/spaceclean -g

# Install into the current project only
npx skills add aryanvasudev/spaceclean

# Preview available skills without installing
npx skills add aryanvasudev/spaceclean --list
```

Works out of the box with **Claude Code**, **Codex**, **Antigravity / Gemini**, **GitHub Copilot**, **OpenCode**, **Cursor**, and any agent supporting the [`SKILL.md`](SKILL.md) standard.

<details>
<summary>Manual install (clone + symlink)</summary>

```bash
git clone https://github.com/aryanvasudev/spaceclean.git ~/.agents/skills/spaceclean
chmod +x ~/.agents/skills/spaceclean/scripts/scan_linux.sh

for dir in \
  ~/.claude/skills \
  ~/.codex/skills \
  ~/.gemini/config/skills \
  ~/.copilot/skills \
  ~/.config/opencode/skills; do
  mkdir -p "$dir"
  ln -sfn ~/.agents/skills/spaceclean "$dir/spaceclean"
done
```

</details>

## Usage

Ask your agent naturally:

- *"Run spaceclean to clean up my storage safely and show old vs new disk space."*
- *"Use spaceclean to uninstall VirtualBox, LibreOffice, and Quick Share completely with leftovers."*
- *"Scan what is eating disk space, clear safe caches, and ask before touching Trash or project folders."*

## Example Output

```markdown
| Metric | Old | New | Change |
|---|---:|---:|---:|
| Used (`df -h /`) | 74G | 59G | -15G |
| Free (`df -h /`) | 23G | 37G | +14G |
| Usage % | 77% | 62% | -15% |
```

Followed by:
1. Items cleaned (with exact sizes and restore commands like `npm ci` / `uv sync`)
2. Per-app uninstall status across RPM/DEB/Arch, Flatpak, Snap, `pip`, and leftovers
3. One dry-run-verified `sudo` command block (when elevation requires a password)
4. Optional items kept intact (Trash summary, backups, running browser caches, large dev/AI dirs)

## Safety Model

| Tier | Policy | Examples |
|---|---|---|
| **Tier 1 — Auto-safe** | Cleans directly | Inactive pkg/dev caches (`npm`, `uv`, `go-build`, `thumbnails`), inactive browser HTTP caches, dangling-only container images, empty uninstalled app configs |
| **Tier 2 — Ask first** | One batched prompt before deleting | Trash, project build dirs (`node_modules`, `.next`, `.venv`, `target`, `dist`), running app caches, `.bak` backups, orphaned `~/.var/app/*` data, unused Flatpak SDKs, Snap disabled revisions, old kernels, Snapper/Timeshift snapshots, VMs, local LLM models, `~/Downloads` installers |
| **Tier 3 — Protected** | Never auto-deleted | Source code, `.env` / API-key folders, SSH/GPG keys, active DBs/volumes, browser profiles/passwords/bookmarks, Service Worker `CacheStorage`, personal documents, running kernel + 1 fallback |

## Platforms

| Target | Status | Coverage |
|---|---|---|
| **`spaceclean-linux`** | Ready | Fedora (`dnf5`/`dnf`), Debian/Ubuntu (`apt`/`dpkg`), Arch (`pacman`/AUR), openSUSE (`zypper`/`snapper`), Alpine (`apk`), Nix/NixOS, Linuxbrew, Flatpak (`--system` & `--user`), Snap, AppImage, Docker/Podman, VMs, Steam/Wine/Bottles, dev & AI caches, project build caches |
| **`spaceclean-windows`** | Planned | Will be authored and tested on Windows (`references/windows.md` + `scripts/scan_windows.ps1`) |
| **macOS** | Not yet | Open to PRs |

## Project Cache 4-Gate Check

Before deleting any project build/dependency folder (`node_modules`, `.next`, `.venv`, `target`, `dist`, `build`, `.gradle`, `vendor`, `Pods`), `spaceclean` verifies:

1. Source manifest + lockfile exists in the parent directory (`package.json`, `pyproject.toml`/`uv.lock`, `Cargo.toml`, etc.)
2. Zero git-tracked files live inside the target directory
3. No running dev server or process is using the project
4. Only the exact cache subdir is deleted — never source code, `.env`, secrets, or databases

## Repository Structure

```text
spaceclean/
├── SKILL.md                    # Entry point & OS router (name: spaceclean)
├── README.md
├── CONTRIBUTING.md
├── LICENSE                     # MIT
├── .github/workflows/ci.yml    # Frontmatter, link & shell script checks
├── references/
│   ├── linux.md                # spaceclean-linux workflow, safety tiers & report format
│   └── linux-catalog.md        # Cross-distro Linux cleanup reference
└── scripts/
    └── scan_linux.sh           # Read-only Linux storage scanner
```

## Contributing

Contributions are welcome — especially distro edge cases and `spaceclean-windows`. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE](LICENSE).
