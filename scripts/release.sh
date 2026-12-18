#!/bin/bash
# Signs, notarises and packages MarkMyPointer for public download.
#
# One-time setup (needs a paid Apple Developer Program membership):
#   1. Create a "Developer ID Application" certificate and install it in your keychain.
#   2. Store notary credentials under a profile name:
#        xcrun notarytool store-credentials markmypointer-notary --apple-id <your-apple-id> --team-id <TEAM_ID>
#      (it asks for an app-specific password; it is kept in your keychain, not in this repository)
#
# Usage:
#   DEVELOPER_ID="Developer ID Application: Synbus Solutions (TEAMID)" ./scripts/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

: "${DEVELOPER_ID:?Set DEVELOPER_ID to your Developer ID Application identity}"
NOTARY_PROFILE="${NOTARY_PROFILE:-markmypointer-notary}"
VERSION="$(sed -n 's/^VERSION="\(.*\)"$/\1/p' scripts/bundle.sh)"

APP="build/MarkMyPointer.app"
ZIP="build/release/MarkMyPointer-${VERSION}-macOS.zip"

./scripts/bundle.sh >/dev/null
# Replace the ad-hoc signature with a Developer ID signature and the hardened runtime.
codesign --force --deep --timestamp --options runtime \
  --entitlements Resources/Entitlements/MarkMyPointer.entitlements \
  --sign "$DEVELOPER_ID" "$APP"
codesign --verify --strict --verbose=2 "$APP"

mkdir -p build/release
rm -f "$ZIP"
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$APP" "$ZIP"

# Notarise the archive, then staple the ticket to the app so it opens offline.
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP"
xattr -cr "$APP"
rm -f "$ZIP"
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$APP" "$ZIP"

spctl --assess --type execute --verbose=4 "$APP"
(cd build/release && shasum -a 256 "$(basename "$ZIP")" > SHA256SUMS)
echo "Release ready: $ZIP"
