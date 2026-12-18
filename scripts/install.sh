#!/bin/bash
# Installs MarkMyPointer from a downloaded release zip, after checking it against SHA256SUMS.
#
# Usage (from the folder that holds the zip and SHA256SUMS):
#   ./scripts/install.sh MarkMyPointer-1.0.0-macOS.zip
set -euo pipefail

ZIP="${1:?Usage: install.sh <MarkMyPointer-X.Y.Z-macOS.zip>}"
[ -f "$ZIP" ] || { echo "No such file: $ZIP" >&2; exit 1; }
[ -f SHA256SUMS ] || { echo "SHA256SUMS is missing. Download it from the same release." >&2; exit 1; }

# Only continue when the zip matches the published checksum.
grep " $(basename "$ZIP")\$" SHA256SUMS | shasum -a 256 -c -

TMP="$(mktemp -d)"
ditto -x -k "$ZIP" "$TMP"
xattr -dr com.apple.quarantine "$TMP/MarkMyPointer.app" 2>/dev/null || true
rm -rf "/Applications/MarkMyPointer.app"
mv "$TMP/MarkMyPointer.app" /Applications/
echo "Installed /Applications/MarkMyPointer.app. Open it from Applications."
