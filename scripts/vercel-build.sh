#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="4.7.2"
GODOT_BIN="Godot_v${GODOT_VERSION}-stable_linux.x86_64"
GODOT_ZIP="${GODOT_BIN}.zip"
TEMPLATE_ARCHIVE="Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

echo "==> Downloading Godot ${GODOT_VERSION}"
curl -fL --retry 3 "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${GODOT_ZIP}" -o "/tmp/${GODOT_ZIP}"
unzip -oq "/tmp/${GODOT_ZIP}" -d /tmp
chmod +x "/tmp/${GODOT_BIN}"

echo "==> Installing Godot Web export templates"
curl -fL --retry 3 "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${TEMPLATE_ARCHIVE}" -o "/tmp/${TEMPLATE_ARCHIVE}"
mkdir -p /tmp/godot-export-templates "${TEMPLATE_DIR}"
unzip -oq "/tmp/${TEMPLATE_ARCHIVE}" -d /tmp/godot-export-templates
cp -R /tmp/godot-export-templates/templates/. "${TEMPLATE_DIR}/"

echo "==> Importing project resources"
"/tmp/${GODOT_BIN}" --headless --editor --path . --quit

echo "==> Exporting Terres Infinies 3D for Web"
mkdir -p build/web
"/tmp/${GODOT_BIN}" --headless --path . --export-release "Web" build/web/index.html

echo "==> Checking Web export"
test -s build/web/index.html
test -s build/web/index.wasm
test -s build/web/index.pck
echo "Web export completed successfully."
