#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Sources/iType/Info.plist)"
DERIVED_DATA="$ROOT_DIR/build/DerivedData"
OUT_DIR="$ROOT_DIR/build/release"
mkdir -p "$OUT_DIR"

echo "==> Generating Xcode project..."
xcodegen generate

echo "==> Building iTypeSettings.app Helper (Release)..."
xcodebuild \
  -project iType.xcodeproj \
  -scheme iTypeSettings \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  build

echo "==> Building iType.app (Release)..."
xcodebuild \
  -project iType.xcodeproj \
  -scheme iType \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  build

echo "==> Building iTypeInstaller.app (Release)..."
xcodebuild \
  -project iType.xcodeproj \
  -scheme iTypeInstaller \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  build

BUILT_HELPER="$DERIVED_DATA/Build/Products/Release/iTypeSettings.app"
BUILT_IME="$DERIVED_DATA/Build/Products/Release/iType.app"
BUILT_INSTALLER="$DERIVED_DATA/Build/Products/Release/iTypeInstaller.app"

echo "==> Embedding iTypeSettings.app inside iType.app/Contents/Helpers/..."
mkdir -p "$BUILT_IME/Contents/Helpers"
rm -rf "$BUILT_IME/Contents/Helpers/iTypeSettings.app"
ditto "$BUILT_HELPER" "$BUILT_IME/Contents/Helpers/iTypeSettings.app"

SIGN_ID="${ITYPE_SIGN_IDENTITY:-iType Local Sign}"
if security find-identity -v -p codesigning 2>/dev/null | grep -Fq "\"$SIGN_ID\""; then
  codesign --force --deep --sign "$SIGN_ID" "$BUILT_IME/Contents/Helpers/iTypeSettings.app"
  codesign --force --deep --sign "$SIGN_ID" "$BUILT_IME"
else
  codesign --force --deep --sign - "$BUILT_IME/Contents/Helpers/iTypeSettings.app"
  codesign --force --deep --sign - "$BUILT_IME"
fi

STAGE_DIR="$(mktemp -d /tmp/itype-installer-stage.XXXXXX)"
trap 'rm -rf "$STAGE_DIR"' EXIT

STAGED_INSTALLER="$STAGE_DIR/iTypeInstaller.app"
ditto "$BUILT_INSTALLER" "$STAGED_INSTALLER"
ditto "$BUILT_IME" "$STAGED_INSTALLER/Contents/Resources/iType.app"

if security find-identity -v -p codesigning 2>/dev/null | grep -Fq "\"$SIGN_ID\""; then
  echo "==> Signing embedded iType.app and iTypeInstaller.app with: $SIGN_ID"
  codesign --force --deep --sign "$SIGN_ID" "$STAGED_INSTALLER/Contents/Resources/iType.app"
  codesign --force --sign "$SIGN_ID" "$STAGED_INSTALLER"
else
  echo "==> Ad-hoc signing iTypeInstaller.app"
  codesign --force --deep --sign - "$STAGED_INSTALLER/Contents/Resources/iType.app"
  codesign --force --sign - "$STAGED_INSTALLER"
fi

ZIP_PATH="$OUT_DIR/iTypeInstaller-v${VERSION}.zip"
rm -f "$ZIP_PATH"
echo "==> Packaging $ZIP_PATH..."
ditto -c -k --sequesterRsrc --keepParent "$STAGED_INSTALLER" "$ZIP_PATH"

echo "==> Done! Local test archive ready:"
ls -lh "$ZIP_PATH"
