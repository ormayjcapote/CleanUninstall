#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_PATH="$ROOT_DIR/dist/CleanUninstall.app"
if [ ! -d "$APP_PATH" ]; then
    echo "No se encontró CleanUninstall.app; compilando primero..."
    "$ROOT_DIR/scripts/build_app.sh"
fi

DMG_NAME="CleanUninstall-1.0.0.dmg"
DMG_PATH="$ROOT_DIR/dist/$DMG_NAME"
STAGING_DIR="$(mktemp -d /tmp/cleanuninstall-dmg-XXXXXX)"
trap 'rm -rf "$STAGING_DIR"' EXIT

cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

rm -f "$DMG_PATH"

echo "Creando imagen .dmg en $DMG_PATH..."
hdiutil create \
    -volname "CleanUninstall" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

echo "Instalador creado en: $DMG_PATH"
