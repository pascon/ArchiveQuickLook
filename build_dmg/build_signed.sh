#!/bin/bash
# Build ArchiveQuickLook (Release, arm64), sign it with your Apple Development
# identity, verify the signature and optionally install it and register the
# Quick Look extension.
#
# Usage:
#   build_dmg/build_signed.sh            # build + verify (build_dmg/build/DerivedData/...)
#   build_dmg/build_signed.sh --install  # install to ~/Applications and register the extension
#
# Why ~/Applications and `xcodebuild install`:
#   An Apple Development signature is not notarized, so Gatekeeper rejects the app.
#   Xcode registers a local execution-policy exception for the exact path it writes the
#   product to. A copy (ditto/cp/mv/Finder) made elsewhere does NOT inherit it, and the
#   extension then hangs at launch (Quick Look spins forever). Installing with
#   `xcodebuild install` writes the final bundle at its final path, so the exception
#   applies. /Applications can't be used as DSTROOT target because Xcode itself lives there
#   (build graph cycle), hence ~/Applications.
#
# Override the signing team without editing the project:
#   DEVELOPMENT_TEAM=XXXXXXXXXX build_dmg/build_signed.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build_dmg/build"
DERIVED="$OUT/DerivedData"
APP_NAME="ArchiveQuickLook.app"
EXT_ID="com.filipdudek.ArchiveQuickLook.ArchivePreview"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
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

ARGS=(
  -project "$ROOT/ArchiveQuickLook.xcodeproj"
  -scheme ArchiveQuickLook
  -configuration Release
  -derivedDataPath "$DERIVED"
  -destination "generic/platform=macOS"
  -allowProvisioningUpdates
)
[[ -n "${DEVELOPMENT_TEAM:-}" ]] && ARGS+=("DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM")

if [[ $INSTALL -eq 1 ]]; then
  APP="$HOME/Applications/$APP_NAME"
  mkdir -p "$HOME/Applications"
  # Unregister and remove an older install first.
  [[ -d "$APP" ]] && { pluginkit -r "$APP/Contents/PlugIns/ArchivePreview.appex" 2>/dev/null || true; "$LSREGISTER" -u "$APP" 2>/dev/null || true; rm -rf "$APP"; }
  ARGS+=("DSTROOT=$HOME" install)
else
  APP="$DERIVED/Build/Products/Release/$APP_NAME"
  ARGS+=(build)
fi

mkdir -p "$OUT"
xcodebuild "${ARGS[@]}" > "$OUT/xcodebuild.log" 2>&1 || {
  grep -E "error:" "$OUT/xcodebuild.log" >&2
  echo "error: xcodebuild failed, full log: $OUT/xcodebuild.log" >&2
  exit 1
}
grep -E "^\*\*" "$OUT/xcodebuild.log" || true
[[ -d "$APP" ]] || { echo "error: $APP missing after build" >&2; exit 1; }

echo "== Signature =="
codesign --verify --deep --strict "$APP"
codesign -dvv "$APP/Contents/PlugIns/ArchivePreview.appex" 2>&1 \
  | grep -E "^(Identifier|Authority|TeamIdentifier)="
echo "LSMinimumSystemVersion: $(defaults read "$APP/Contents/Info.plist" LSMinimumSystemVersion)"
echo "Architectures: $(lipo -archs "$APP/Contents/MacOS/ArchiveQuickLook")"

if [[ $INSTALL -eq 1 ]]; then
  # Keep exactly one registered copy of the extension: drop the DerivedData one.
  BUILT="$DERIVED/Build/Products/Release/$APP_NAME"
  pluginkit -r "$BUILT/Contents/PlugIns/ArchivePreview.appex" 2>/dev/null || true
  "$LSREGISTER" -u "$BUILT" 2>/dev/null || true
  # Remove a stale copy left in /Applications by an older version of this script
  # (it has no Gatekeeper exception and would hang).
  if [[ -d "/Applications/$APP_NAME" ]] && codesign -dv "/Applications/$APP_NAME" 2>&1 | grep -q "Identifier=com.filipdudek.ArchiveQuickLook$"; then
    pluginkit -r "/Applications/$APP_NAME/Contents/PlugIns/ArchivePreview.appex" 2>/dev/null || true
    "$LSREGISTER" -u "/Applications/$APP_NAME" 2>/dev/null || true
    rm -rf "/Applications/$APP_NAME"
  fi
  "$LSREGISTER" -f -R -trusted "$APP"
  pluginkit -a "$APP/Contents/PlugIns/ArchivePreview.appex"
  pluginkit -e use -i "$EXT_ID" || true
  qlmanage -r >/dev/null 2>&1 || true
  qlmanage -r cache >/dev/null 2>&1 || true
  echo "== Registered Quick Look extension =="
  pluginkit -mAv -i "$EXT_ID"
fi
