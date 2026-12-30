# Contributing to spaceclean

Thanks for helping make `spaceclean` safer and more useful across systems.

## Principles

1. **Read-only scanning first:** scripts in `scripts/` must never delete, modify, or touch privileged state.
2. **Evidence before deletion:** every destructive command belongs behind a dry-run check or explicit user confirmation.
3. **No personal paths or hardcoded machine data:** use `$HOME`, `<user>`, and generic placeholders.
4. **Progressive disclosure:** keep `SKILL.md` concise and put detailed platform guides inside `references/`.

## Adding Platform Support

### `spaceclean-windows` (planned)
- Add `references/windows.md` following the 3-tier safety model and mandatory report format in [references/linux.md](references/linux.md).
- Add a read-only PowerShell scanner at `scripts/scan_windows.ps1`.
- Update the Windows routing bullet in [SKILL.md](SKILL.md) and the Platforms table in [README.md](README.md).

### `spaceclean-linux` improvements
- Add new distro tools or cache paths to [references/linux-catalog.md](references/linux-catalog.md).
- Update [scripts/scan_linux.sh](scripts/scan_linux.sh) only with read-only checks.

## Local Checks Before Opening a PR

```bash
bash -n scripts/*.sh
shellcheck -S warning scripts/*.sh   # if installed
npx --yes skills add . --list
```
