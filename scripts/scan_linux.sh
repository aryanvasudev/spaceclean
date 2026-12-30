#!/usr/bin/env bash
# Read-only Linux storage audit script for spaceclean (spaceclean-linux).
# Makes zero modifications to the filesystem.

set -u

echo "=== OS & KERNEL ==="
[ -r /etc/os-release ] && grep -E '^(NAME|VERSION|ID)=' /etc/os-release
uname -r

echo "=== DISK BASELINE ==="
df -hT / /home 2>/dev/null || df -hT
if command -v btrfs >/dev/null 2>&1 && df -T / 2>/dev/null | awk 'NR==2{print $2}' | grep -qx btrfs; then
  echo "--- BTRFS ---"
  btrfs filesystem usage / 2>/dev/null | head -n 14 || true
fi

echo "=== SUDO CHECK ==="
sudo -n true 2>/dev/null && echo "SUDO_NOPASSWD" || echo "SUDO_NEEDS_PASS"

echo "=== PACKAGE MANAGERS & TOOLS ==="
for pm in dnf dnf5 apt apt-get dpkg pacman paccache yay paru zypper apk nix brew flatpak snap pip3 pipx npm pnpm yarn bun uv cargo go conda podman docker ollama snapper timeshift fwupdmgr; do
  command -v "$pm" >/dev/null 2>&1 && echo "has $pm"
done

echo "=== HOME TOP DIRS ==="
du -xh --max-depth=1 "$HOME" 2>/dev/null | sort -hr | head -n 20

echo "=== ROOT TOP DIRS ==="
du -xh --max-depth=1 / 2>/dev/null | sort -hr | head -n 15

echo "=== USER CACHES ==="
du -sh "$HOME"/.cache/* 2>/dev/null | sort -hr | head -n 25
du -sh "$HOME"/.npm "$HOME"/.npm/* "$HOME"/.local/share/pnpm "$HOME"/.yarn "$HOME"/.bun "$HOME"/.cargo/registry "$HOME"/.gradle/caches "$HOME"/.m2 "$HOME"/.android "$HOME"/Android "$HOME"/.ollama "$HOME"/.local/share/umu "$HOME"/.local/share/bottles "$HOME"/.wine 2>/dev/null | sort -hr | head -n 20

echo "=== TRASH ==="
du -sh "$HOME/.local/share/Trash" 2>/dev/null || true
ls -lhS "$HOME/.local/share/Trash/files" 2>/dev/null | head -n 15 || true

echo "=== DOWNLOADS (LARGEST) ==="
ls -lhS "$HOME/Downloads" 2>/dev/null | head -n 15 || true

echo "=== VAR & SYSTEM ==="
du -sh /var/cache/* /var/log/journal /var/log/*.gz /var/log/messages-* /var/crash /var/lib/flatpak /var/lib/snapd /var/lib/libvirt/images /var/tmp /opt/* 2>/dev/null | sort -hr | head -n 25
command -v journalctl >/dev/null 2>&1 && journalctl --disk-usage 2>/dev/null || true
[ -d /var/lib/systemd/coredump ] && du -sh /var/lib/systemd/coredump 2>/dev/null || true
command -v rpm >/dev/null 2>&1 && { echo "--- Kernels (RPM) ---"; rpm -q kernel 2>/dev/null || true; }
command -v dpkg >/dev/null 2>&1 && { echo "--- Residual configs (rc) ---"; dpkg -l 2>/dev/null | awk '/^rc/ {print $2}' | head -n 20 || true; }

echo "=== FLATPAK APPS, RUNTIMES & ORPHAN DATA ==="
if command -v flatpak >/dev/null 2>&1; then
  flatpak list --app --columns=application,runtime,installation 2>/dev/null || true
  echo "--- Runtimes ---"
  flatpak list --runtime --columns=application,branch,installation,size 2>/dev/null || true
  if [ -d "$HOME/.var/app" ]; then
    installed_ids="$(flatpak list --app --columns=application 2>/dev/null || true)"
    echo "--- Potential Orphaned ~/.var/app Data ---"
    for d in "$HOME/.var/app"/*; do
      [ -d "$d" ] || continue
      app_id="$(basename "$d")"
      if ! printf '%s\n' "$installed_ids" | grep -qx "$app_id"; then
        du -sh "$d" 2>/dev/null || true
      fi
    done | sort -hr | head -n 15
  fi
fi

echo "=== SNAP ==="
if command -v snap >/dev/null 2>&1; then
  snap list --all 2>/dev/null || true
  [ -d /var/lib/snapd/cache ] && du -sh /var/lib/snapd/cache 2>/dev/null || true
fi

echo "=== CONTAINERS ==="
command -v podman >/dev/null 2>&1 && podman system df 2>/dev/null || true
command -v docker >/dev/null 2>&1 && docker system df 2>/dev/null || true

echo "=== SNAPSHOTS & LOCAL MODELS ==="
command -v snapper >/dev/null 2>&1 && snapper list 2>/dev/null | head -n 15 || true
command -v timeshift >/dev/null 2>&1 && timeshift --list 2>/dev/null | head -n 15 || true
command -v ollama >/dev/null 2>&1 && ollama list 2>/dev/null || true

echo "=== PROJECT BUILD ARTIFACTS (WITH MANIFEST CHECK) ==="
check_manifest() {
  local dir="$1"
  local base parent
  base="$(basename "$dir")"
  parent="$(dirname "$dir")"
  case "$base" in
    node_modules|.next|.nuxt|.svelte-kit|.turbo|.parcel-cache|dist)
      if [ -f "$parent/package.json" ] && { [ -f "$parent/package-lock.json" ] || [ -f "$parent/pnpm-lock.yaml" ] || [ -f "$parent/yarn.lock" ] || [ -f "$parent/bun.lockb" ] || [ -f "$parent/bun.lock" ]; }; then
        echo "[manifest+lock-ok]"
      elif [ -f "$parent/package.json" ]; then
        echo "[manifest-no-lock]"
      else
        echo "[NO-MANIFEST]"
      fi
      ;;
    .venv|venv)
      if [ -f "$parent/pyproject.toml" ] || [ -f "$parent/uv.lock" ] || [ -f "$parent/requirements.txt" ] || [ -f "$parent/Pipfile.lock" ]; then
        echo "[manifest-ok]"
      else
        echo "[NO-MANIFEST]"
      fi
      ;;
    target)
      if [ -f "$parent/Cargo.toml" ] || [ -f "$parent/pom.xml" ]; then
        echo "[manifest-ok]"
      else
        echo "[NO-MANIFEST]"
      fi
      ;;
    build|.gradle)
      if [ -f "$parent/build.gradle" ] || [ -f "$parent/build.gradle.kts" ]; then
        echo "[manifest-ok]"
      else
        echo "[NO-MANIFEST]"
      fi
      ;;
    vendor|Pods)
      if [ -f "$parent/composer.json" ] || [ -f "$parent/go.mod" ] || [ -f "$parent/Gemfile" ] || [ -f "$parent/Podfile" ]; then
        echo "[manifest-ok]"
      else
        echo "[NO-MANIFEST]"
      fi
      ;;
    *)
      echo "[check-manually]"
      ;;
  esac
}

for root in "$HOME/Documents" "$HOME/Projects" "$HOME/projects" "$HOME/code" "$HOME/dev" "$HOME/workspace" "$HOME/src"; do
  [ -d "$root" ] || continue
  find "$root" -maxdepth 5 \( \
    -name node_modules -o -name .next -o -name .nuxt -o -name .svelte-kit \
    -o -name .turbo -o -name .parcel-cache -o -name .venv -o -name venv \
    -o -name target -o -name dist -o -name build -o -name .gradle \
    -o -name vendor -o -name Pods \
  \) -type d -prune 2>/dev/null
done | sort -u | while IFS= read -r d; do
  [ -n "$d" ] || continue
  sz="$(du -sh "$d" 2>/dev/null | cut -f1)"
  tag="$(check_manifest "$d")"
  printf "%s\t%s\t%s\n" "$sz" "$tag" "$d"
done | sort -hr | head -n 30

echo "=== VM DISK IMAGES & APPIMAGES ==="
find "$HOME" -maxdepth 5 \( -iname '*.vdi' -o -iname '*.vmdk' -o -iname '*.qcow2' -o -iname '*.ova' -o -iname '*.ovf' -o -iname '*.AppImage' -o -iname '*.appimage' \) 2>/dev/null | head -n 25
