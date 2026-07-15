#!/usr/bin/env bash
# Build this repo's working tree into a BeamNG mod zip and install it into the
# game's mods folder on the C drive. Run from WSL. See docs/CLAUDE_CONTEXT_2026.md.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USERFOLDER="/mnt/c/Users/collebrusco/AppData/Local/BeamNG/BeamNG.drive/current"
MODS_DIR="$USERFOLDER/mods"
BACKUP_DIR="$USERFOLDER/_old_rls_backup"
ZIP_NAME="rls_career_overhaul_2026.zip"
BUILD_DIR="$REPO_DIR/build"

[ -d "$MODS_DIR" ] || { echo "ERROR: mods dir not found: $MODS_DIR (game not installed / path moved?)"; exit 1; }

echo "==> Building $ZIP_NAME from working tree (includes uncommitted changes)"
mkdir -p "$BUILD_DIR"
rm -f "$BUILD_DIR/$ZIP_NAME"
cd "$REPO_DIR"
zip -r -1 -q "$BUILD_DIR/$ZIP_NAME" . \
  -x ".git/*" -x "./.git/*" \
  -x "build/*" -x "./build/*" \
  -x "docs/*"  -x "./docs/*" \
  -x "install.sh" -x "./install.sh" \
  -x ".gitignore" -x "./.gitignore"

echo "==> Moving other rls_career_overhaul zips out of mods/ (to _old_rls_backup/)"
mkdir -p "$BACKUP_DIR"
shopt -s nullglob nocaseglob
for z in "$MODS_DIR"/rls_career_overhaul*.zip; do
  if [ "$(basename "$z")" != "$ZIP_NAME" ]; then
    echo "    backing up: $(basename "$z")"
    mv -f "$z" "$BACKUP_DIR/"
  fi
done
shopt -u nullglob nocaseglob

echo "==> Installing to $MODS_DIR"
cp -f "$BUILD_DIR/$ZIP_NAME" "$MODS_DIR/"

echo "==> Done: $MODS_DIR/$ZIP_NAME ($(du -h "$BUILD_DIR/$ZIP_NAME" | cut -f1))"
echo "    Launch BeamNG -> Mods Manager -> make sure the mod is enabled."
echo "    If it acts up: deactivate/reactivate the mod, or Clear Cache from the launcher."
