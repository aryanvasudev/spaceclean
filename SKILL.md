---
name: spaceclean
description: Safely audit and clean disk storage, uninstall apps completely with leftovers, clear regenerable system and project build caches (node_modules, .next, .venv, target, dist, pkg caches), prune unused Flatpak/Snap/container/VM data, ask the user before risky or ambiguous deletions, and report exact old vs new disk usage with verified elevated commands. Routes to spaceclean-linux on Linux (Fedora, Debian/Ubuntu, Arch, openSUSE, NixOS, Alpine); spaceclean-windows is planned. Use whenever the user invokes spaceclean or asks to free disk space, clean up storage, clear temp/cache files, clean project caches, scan what is using space, uninstall apps completely, or remove leftover/obsolete files.
license: MIT
metadata:
  author: Aryan Vasudev
  version: "0.1.0"
---

# spaceclean

Cross-platform safe storage cleanup skill. Detects the host OS first, then loads the matching platform guide.

## Platform Routing

Detect the OS before doing anything else:

- **Linux (`spaceclean-linux`)** — ready now. Read [references/linux.md](references/linux.md) and follow every safety gate, confirmation rule, and report requirement in full. Consult [references/linux-catalog.md](references/linux-catalog.md) for cross-distro commands and extra disk hogs.
- **Windows (`spaceclean-windows`)** — not implemented yet. Tell the user `spaceclean-windows` is not built yet, and do not improvise destructive Windows cleanup commands using the Linux guide.
- **macOS / other OS** — not supported yet. Report cleanly and stop.

## Shared Core Rules (All Platforms)

1. **Measure baseline first** before deleting anything; report exact old vs new disk usage at the end.
2. **Respect 3 safety tiers:** auto-clean only Tier 1 strictly regenerable waste, **always ask** in one batched prompt before Tier 2 items (Trash, project caches unless requested, running app caches, backups, orphaned app data, large models/SDKs, VMs, snapshots), and never auto-delete Tier 3 personal/secret/system-critical files.
3. **Never bypass elevation (`sudo` / UAC):** run safe user-space cleanup directly, dry-run privileged removals, and hand the user one verified command block.
4. **Verify after cleanup** and list what was cleaned, what was left intact, and how to restore any cleared project caches.
