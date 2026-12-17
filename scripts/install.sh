#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT_DIR}"

USER_INSTALL="${ITYPE_USER_INSTALL:-0}"
for arg in "$@"; do
  case "$arg" in
    --user) USER_INSTALL=1 ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--user]" >&2
      exit 1
      ;;
  esac
done

echo "==> Generating Xcode project..."
xcodegen generate

echo "==> Building iTypeSettings.app Helper (Release)..."
xcodebuild \
  -project iType.xcodeproj \
  -scheme iTypeSettings \
  -configuration Release \
  -derivedDataPath build/DerivedData \
  build

echo "==> Building iType.app (Release)..."
xcodebuild \
  -project iType.xcodeproj \
  -scheme iType \
  -configuration Release \
  -derivedDataPath build/DerivedData \
  build

HELPER_SRC="build/DerivedData/Build/Products/Release/iTypeSettings.app"
APP_SRC="build/DerivedData/Build/Products/Release/iType.app"
USER_DST="${HOME}/Library/Input Methods/iType.app"
SYSTEM_DST="/Library/Input Methods/iType.app"
if [ "${USER_INSTALL}" = "1" ]; then
  APP_DST="${USER_DST}"
else
  APP_DST="${SYSTEM_DST}"
fi
LSREG="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

# Discover signing identity (explicit ITYPE_SIGN_IDENTITY -> local cert -> Developer ID -> Apple Development -> ad-hoc)
SIGN_IDENTITY="-"
if [ -n "${ITYPE_SIGN_IDENTITY:-}" ]; then
  SIGN_IDENTITY="${ITYPE_SIGN_IDENTITY}"
else
  VALID_IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null || true)"
  if echo "${VALID_IDENTITIES}" | grep -Fq '"iType Local Sign"'; then
    SIGN_IDENTITY="iType Local Sign"
  elif DEV_ID="$(echo "${VALID_IDENTITIES}" | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n 1)" && [ -n "${DEV_ID}" ]; then
    SIGN_IDENTITY="${DEV_ID}"
  elif APPLE_DEV="$(echo "${VALID_IDENTITIES}" | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -n 1)" && [ -n "${APPLE_DEV}" ]; then
    SIGN_IDENTITY="${APPLE_DEV}"
  fi
fi
echo "==> Signing iType.app inside-out with identity: ${SIGN_IDENTITY}"

STAGE_DIR="$(mktemp -d /tmp/itype-stage.XXXXXX)"
chmod 755 "${STAGE_DIR}"
trap 'rm -rf "${STAGE_DIR}"' EXIT
cp -R "${APP_SRC}" "${STAGE_DIR}/iType.app"
mkdir -p "${STAGE_DIR}/iType.app/Contents/Helpers"
rm -rf "${STAGE_DIR}/iType.app/Contents/Helpers/iTypeSettings.app"
ditto "${HELPER_SRC}" "${STAGE_DIR}/iType.app/Contents/Helpers/iTypeSettings.app"
chmod -R a+rX "${STAGE_DIR}/iType.app"

# Sign strictly inside-out so every Mach-O binary carries the exact same Team ID / Authority
if [ -d "${STAGE_DIR}/iType.app/Contents/Frameworks/rime-plugins" ]; then
  for dylib in "${STAGE_DIR}/iType.app/Contents/Frameworks/rime-plugins"/*.dylib; do
    [ -f "${dylib}" ] || continue
    codesign --force --sign "${SIGN_IDENTITY}" "${dylib}"
  done
fi
if [ -f "${STAGE_DIR}/iType.app/Contents/Frameworks/librime.1.dylib" ]; then
  codesign --force --sign "${SIGN_IDENTITY}" "${STAGE_DIR}/iType.app/Contents/Frameworks/librime.1.dylib"
fi
codesign --force --deep --sign "${SIGN_IDENTITY}" "${STAGE_DIR}/iType.app/Contents/Helpers/iTypeSettings.app"
codesign --force --sign "${SIGN_IDENTITY}" "${STAGE_DIR}/iType.app"
codesign --verify --deep --strict "${STAGE_DIR}/iType.app"

# Remove Xcode build directory copies from LaunchServices
"${LSREG}" -u "${ROOT_DIR}/build/DerivedData/Build/Products/Debug/iType.app" 2>/dev/null || true
"${LSREG}" -u "${ROOT_DIR}/build/DerivedData/Build/Products/Release/iType.app" 2>/dev/null || true

# Check if iType is already registered in macOS TIS (distinguishes first install vs hot update)
ALREADY_REGISTERED="$(swift -e '
import Carbon
let list = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
var found = false
for s in list {
    if let p = TISGetInputSourceProperty(s, kTISPropertyInputSourceID) {
        let id = Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
        if id == "com.iType.app.inputmethod.iType.pinyin" { found = true; break }
    }
}
print(found ? "yes" : "no")
')"

echo "==> Deploying to ${APP_DST}..."
killall -TERM iType iTypeSettings 2>/dev/null || true
if [ "${USER_INSTALL}" = "1" ]; then
  mkdir -p "${HOME}/Library/Input Methods"
  if [ -d "${APP_DST}" ]; then
    rsync -a --delete "${STAGE_DIR}/iType.app/" "${APP_DST}/"
  else
    cp -R "${STAGE_DIR}/iType.app" "${APP_DST}"
  fi
  chmod -R a+rX "${APP_DST}"
else
  rm -rf "${USER_DST}"
  if [ -d "${APP_DST}" ] && [ -w "${APP_DST}" ]; then
    rsync -a --delete "${STAGE_DIR}/iType.app/" "${APP_DST}/"
    chmod -R a+rX "${APP_DST}"
  elif [ -t 0 ]; then
    sudo rm -rf "${APP_DST}"
    sudo cp -R "${STAGE_DIR}/iType.app" "${APP_DST}"
    sudo chown -R "$(id -un):staff" "${APP_DST}"
    sudo chmod -R a+rX "${APP_DST}"
    sudo xattr -dr com.apple.quarantine "${APP_DST}" 2>/dev/null || true
  else
    CURRENT_USER="$(id -un)"
    STAGE_APP="${STAGE_DIR}/iType.app" \
    TARGET_APP="${APP_DST}" \
    OWNER_USER="${CURRENT_USER}" \
    /usr/bin/osascript -e '
      set stageApp to system attribute "STAGE_APP"
      set targetApp to system attribute "TARGET_APP"
      set ownerUser to system attribute "OWNER_USER"
      set cmd to "rm -rf " & quoted form of targetApp & " && cp -R " & quoted form of stageApp & " " & quoted form of targetApp & " && chown -R " & quoted form of (ownerUser & ":staff") & " " & quoted form of targetApp & " && chmod -R a+rX " & quoted form of targetApp & " && (xattr -dr com.apple.quarantine " & quoted form of targetApp & " 2>/dev/null || true)"
      do shell script cmd with administrator privileges
    '
  fi
fi

"${LSREG}" -f -R "${APP_DST}"
touch "${APP_DST}"

if [ "${ALREADY_REGISTERED}" = "no" ]; then
  echo "==> First-time iType install detected: registering iType in macOS TIS..."
  swift -e '
  import AppKit
  import Carbon
  import Foundation
  let appPath = CommandLine.arguments[1]
  NSPasteboard(name: NSPasteboard.Name("AppleIntlFileCacheModificationDatePasteboard")).clearContents()
  _ = TISCreateInputSourceList(nil, true)
  _ = TISRegisterInputSource(URL(fileURLWithPath: appPath) as CFURL)
  var all = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
  if !all.contains(where: {
      guard let p = TISGetInputSourceProperty($0, kTISPropertyInputSourceID) else { return false }
      return (Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String) == "com.iType.app.inputmethod.iType.pinyin"
  }) {
      _ = TISRegisterInputSource(URL(fileURLWithPath: appPath) as CFURL)
      all = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
  }
  var foundPinyin = false
  for s in all {
      if let p = TISGetInputSourceProperty(s, kTISPropertyInputSourceID) {
          let id = Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
          if id == "com.iType.app.inputmethod.iType" || id == "com.iType.app.inputmethod.iType.pinyin" {
              _ = TISEnableInputSource(s)
              if id == "com.iType.app.inputmethod.iType.pinyin" { foundPinyin = true }
          }
      }
  }
  print("Registered iType in TIS: \(foundPinyin)")
  ' "${APP_DST}"
  killall KeyboardSettings 2>/dev/null || true
else
  echo "==> Hot-updating live iType (preserving active TIS/IMK references across running apps)..."
  swift -e '
  import Carbon
  import Foundation
  let appPath = CommandLine.arguments[1]
  _ = TISRegisterInputSource(URL(fileURLWithPath: appPath) as CFURL)
  ' "${APP_DST}"
fi

killall -TERM iType 2>/dev/null || true
rm -rf "${HOME}/Library/Saved Application State/com.iType.app.savedState" "${HOME}/Library/Saved Application State/com.iType.app.inputmethod.iType.savedState" 2>/dev/null || true
sleep 0.2

echo "==> Running Rime smoke test..."
"${APP_DST}/Contents/MacOS/iType" --smoke-test

# Launch iType silently in the background only if not already running so IMKServer
# registers its Mach port before we refresh the active input source.
pgrep -x iType >/dev/null || open -g "${APP_DST}"
sleep 0.5

# Verify TIS metadata (never nil inputSourceType) and refresh active IMK connection only if iType is already selected.
swift -e '
import Carbon
import Foundation

func sourceID(_ src: TISInputSource) -> String? {
    guard let p = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) else { return nil }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}

let all = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
var foundValidType = false
for s in all {
    if let id = sourceID(s), id == "com.iType.app.inputmethod.iType" || id == "com.iType.app.inputmethod.iType.pinyin" {
        _ = TISEnableInputSource(s)
        if id == "com.iType.app.inputmethod.iType.pinyin",
           let typePtr = TISGetInputSourceProperty(s, kTISPropertyInputSourceType) {
            let typeVal = Unmanaged<CFString>.fromOpaque(typePtr).takeUnretainedValue() as String
            foundValidType = !typeVal.isEmpty
        }
    }
}
guard foundValidType else {
    fputs("ERROR: kTISPropertyInputSourceType missing on iType input mode!\n", stderr)
    exit(1)
}

let initialActive = TISCopyCurrentKeyboardInputSource().map { sourceID($0.takeRetainedValue()) ?? "" } ?? ""
let enabled = TISCreateInputSourceList([kTISPropertyInputSourceIsEnabled: true] as CFDictionary, false).takeRetainedValue() as! [TISInputSource]
let fallback = enabled.first { id in
    guard let s = sourceID(id) else { return false }
    return s == "com.apple.keylayout.ABC" || s == "com.apple.keylayout.US"
}
let iTypeSource = enabled.first { sourceID($0) == "com.iType.app.inputmethod.iType.pinyin" }
if initialActive.hasPrefix("com.iType.app.inputmethod.iType"), let fallback, let iTypeSource {
    _ = TISSelectInputSource(fallback)
    RunLoop.main.run(until: Date().addingTimeInterval(0.15))
    for _ in 0..<5 {
        _ = TISSelectInputSource(iTypeSource)
        RunLoop.main.run(until: Date().addingTimeInterval(0.18))
        let active = sourceID(TISCopyCurrentKeyboardInputSource().takeRetainedValue()) ?? ""
        if active == "com.iType.app.inputmethod.iType.pinyin" {
            break
        }
    }
    let active = sourceID(TISCopyCurrentKeyboardInputSource().takeRetainedValue()) ?? "unknown"
    print("Refreshed active IMK connection: \(active)")
} else {
    print("Verified iType TIS source cleanly (active input source preserved: \(initialActive))")
}
'

mkdir -p "${HOME}/Applications"
ALIAS_PATH="${HOME}/Applications/iType"
rm -rf "${ALIAS_PATH}" "${ALIAS_PATH}.app"
swift -e '
import Foundation
let target = URL(fileURLWithPath: CommandLine.arguments[1])
let alias = URL(fileURLWithPath: CommandLine.arguments[2])
let bookmark = try target.bookmarkData(
    options: [.suitableForBookmarkFile],
    includingResourceValuesForKeys: nil,
    relativeTo: nil
)
try URL.writeBookmarkData(bookmark, to: alias)
' "${APP_DST}" "${ALIAS_PATH}"
echo "==> Created Finder alias: ${ALIAS_PATH} -> ${APP_DST}"

rm -f "${HOME}/Library/Caches/com.apple.tiswitcher.cache" 2>/dev/null || true
killall TextInputMenuAgent TextInputSwitcher KeyboardSettingsExtension InternationalSettingsExtension 2>/dev/null || true
killall -9 CursorUIViewService 2>/dev/null || true

echo "==> Done! Updated cleanly across all apps."
