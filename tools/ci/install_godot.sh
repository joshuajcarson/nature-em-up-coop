#!/usr/bin/env bash
# Install the official Godot editor on a Linux CI runner, checksum-verified, as `godot` on PATH.
# With --templates, also install the Windows + Linux export templates (skipped if already cached).
#   GODOT_VERSION=4.5.1 tools/ci/install_godot.sh [--templates]
set -euo pipefail
V="${GODOT_VERSION:?set GODOT_VERSION, e.g. 4.5.1}"
base="https://github.com/godotengine/godot/releases/download/${V}-stable"
tmp=$(mktemp -d)
cd "$tmp"
curl -fsSLO --retry 3 --retry-all-errors "$base/SHA512-SUMS.txt"
fetch() { curl -fsSLO --retry 3 --retry-all-errors "$base/$1" && grep " $1\$" SHA512-SUMS.txt | sha512sum -c --quiet -; }

fetch "Godot_v${V}-stable_linux.x86_64.zip"
unzip -q "Godot_v${V}-stable_linux.x86_64.zip"
mkdir -p "$HOME/.local/bin"
mv "Godot_v${V}-stable_linux.x86_64" "$HOME/.local/bin/godot"
[ -n "${GITHUB_PATH:-}" ] && echo "$HOME/.local/bin" >> "$GITHUB_PATH"

if [ "${1:-}" = "--templates" ]; then
  dest="$HOME/.local/share/godot/export_templates/${V}.stable"
  if [ ! -f "$dest/linux_release.x86_64" ]; then
    fetch "Godot_v${V}-stable_export_templates.tpz"  # ~1.3 GB; only two templates are kept (and cached)
    mkdir -p "$dest"
    unzip -q -j "Godot_v${V}-stable_export_templates.tpz" \
      templates/version.txt templates/linux_release.x86_64 templates/windows_release_x86_64.exe -d "$dest"
  fi
fi
rm -rf "$tmp"
