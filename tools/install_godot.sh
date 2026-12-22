#!/usr/bin/env bash
# Installe Godot (Linux) pour la CI, avec vérification des sommes SHA-512.
# Usage : GODOT_VERSION=4.7.2-stable tools/install_godot.sh [--with-windows-template]
set -euo pipefail

base="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fetch() {
  curl -fsSL --retry 3 -o "$work/$1" "$base/$1"
  (cd "$work" && grep -F "  $1" SHA512-SUMS.txt | sha512sum -c -)
}

curl -fsSL --retry 3 -o "$work/SHA512-SUMS.txt" "$base/SHA512-SUMS.txt"

binary="Godot_v${GODOT_VERSION}_linux.x86_64"
fetch "$binary.zip"
unzip -q "$work/$binary.zip" -d "$work"
sudo install -m 755 "$work/$binary" /usr/local/bin/godot
godot --headless --version

if [[ "${1:-}" == "--with-windows-template" ]]; then
  dest="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
  if [[ ! -f "$dest/windows_release_x86_64.exe" ]]; then
    archive="Godot_v${GODOT_VERSION}_export_templates.tpz"
    fetch "$archive"
    mkdir -p "$dest"
    # Les deux modèles 64 bits suffisent : l'archive complète dépasse 1 Go.
    unzip -q -j "$work/$archive" \
      'templates/windows_*_x86_64*.exe' templates/version.txt -d "$dest"
  fi
fi
