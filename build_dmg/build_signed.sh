#!/bin/bash
# Build ArchiveQuickLook (Release), sign it with your Apple Development identity,
# verify the signature and optionally install it to /Applications and register
# the Quick Look extension.
#
# Usage:
#   build_dmg/build_signed.sh            # build + verify, output in build_dmg/build/
#   build_dmg/build_signed.sh --install  # also copy to /Applications and register
#
# Override the signing team without editing the project:
#   DEVELOPMENT_TEAM=XXXXXXXXXX build_dmg/build_signed.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build_dmg/build"
APP_NAME="ArchiveQuickLook.app"
INSTALL=0
[[ "${1:-}" == "--install" ]] && INSTALL=1

# xcodebuild needs full Xcode, not the Command Line Tools.
if ! xcodebuild -version >/dev/null 2>&1; then
  if [[ -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
  else
    echo "error: Xcode is required (xcodebuild not usable)" >&2
    exit 1
  fi
fi

EXTRA=()
[[ -n "${DEVELOPMENT_TEAM:-}" ]] && EXTRA+=("DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM")

mkdir -p "$OUT"
xcodebuild \
  -project "$ROOT/ArchiveQuickLook.xcodeproj" \
  -scheme ArchiveQuickLook \
  -configuration Release \
  -derivedDataPath "$OUT/DerivedData" \
  -destination "generic/platform=macOS" \
  -allowProvisioningUpdates \
  ${EXTRA[@]+"${EXTRA[@]}"} \
  build > "$OUT/xcodebuild.log" 2>&1 || {
    grep -E "error:" "$OUT/xcodebuild.log" >&2
    echo "error: xcodebuild failed, full log: $OUT/xcodebuild.log" >&2
    exit 1
  }
grep -E "^\*\*" "$OUT/xcodebuild.log" || true

BUILT="$OUT/DerivedData/Build/Products/Release/$APP_NAME"

rm -rf "${OUT:?}/$APP_NAME"
ditto "$BUILT" "$OUT/$APP_NAME"

echo "== Signature =="
codesign --verify --deep --strict --verbose=2 "$OUT/$APP_NAME"
codesign -dvv "$OUT/$APP_NAME/Contents/PlugIns/ArchivePreview.appex" 2>&1 \
  | grep -E "^(Identifier|Authority|TeamIdentifier)="
echo "LSMinimumSystemVersion: $(defaults read "$OUT/$APP_NAME/Contents/Info.plist" LSMinimumSystemVersion)"
echo "Architectures: $(lipo -archs "$OUT/$APP_NAME/Contents/MacOS/ArchiveQuickLook")"

if [[ $INSTALL -eq 1 ]]; then
  DEST="/Applications/$APP_NAME"
  echo "== Installing to $DEST =="
  rm -rf "$DEST"
  ditto "$OUT/$APP_NAME" "$DEST"
  # Locally built apps are not quarantined, but clear it in case the folder came from a download.
  xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted "$DEST"
  pluginkit -a "$DEST/Contents/PlugIns/ArchivePreview.appex"
  pluginkit -e use -i com.filipdudek.ArchiveQuickLook.ArchivePreview || true
  qlmanage -r >/dev/null 2>&1 || true
  qlmanage -r cache >/dev/null 2>&1 || true
  echo "== Registered Quick Look extension =="
  pluginkit -mAv -i com.filipdudek.ArchiveQuickLook.ArchivePreview
fi
