#!/bin/bash
# Builds the release binary and wraps it into the app bundle.
# Product details (name, version, bundle id, company) are set once here.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="MarkMyPointer"
EXECUTABLE="MarkMyPointer"
BUNDLE_ID="com.synbussolutions.markmypointer"
VERSION="1.0.0"
BUILD="20261218.01"
COMPANY="Synbus Solutions"
MIN_MACOS="13.0"
COPYRIGHT="© $(date +%Y) ${COMPANY}. All rights reserved."

swift build -c release
APP="build/${APP_NAME}.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/${EXECUTABLE}" "$APP/Contents/MacOS/${EXECUTABLE}"
cp Resources/Images/*.png "$APP/Contents/Resources/"
mkdir -p "$APP/Contents/Resources/Fonts"
cp Resources/Fonts/*.ttf Resources/Fonts/OFL-*.txt "$APP/Contents/Resources/Fonts/"
cp Resources/Icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>${EXECUTABLE}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${BUILD}</string>
  <key>LSMinimumSystemVersion</key><string>${MIN_MACOS}</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>${COPYRIGHT}</string>
  <key>CFBundleURLTypes</key><array><dict><key>CFBundleURLName</key><string>${BUNDLE_ID}</string><key>CFBundleURLSchemes</key><array><string>markmypointer</string></array></dict></array>
  <key>ATSApplicationFontsPath</key><string>Fonts</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
# Ad-hoc signature with the hardened runtime and the App Sandbox. MarkMyPointer asks for no other entitlements.
codesign --force --options runtime --entitlements Resources/Entitlements/MarkMyPointer.entitlements --sign - "$APP"
echo "Built $APP ($VERSION, build $BUILD)"
