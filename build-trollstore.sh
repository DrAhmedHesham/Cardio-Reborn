#!/bin/bash
#
# Builds Cardio and packages it as a TrollStore-ready .tipa (and .ipa).
#
# The app writes to protected paths like /var/mobile/Library/Passes/Cards,
# so its binary is fake-signed with ldid using card-test/card-test.entitlements
# (sandbox escape). TrollStore preserves those entitlements on install.
#
# Requirements: Xcode command line tools and ldid (brew install ldid).
# Usage: ./build-trollstore.sh
#
set -euo pipefail

PROJECT="Cardio.xcodeproj"
SCHEME="Cardio"
ENTITLEMENTS="card-test/card-test.entitlements"
OUT_NAME="Cardio-Reborn"

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

BUILD_DIR="$ROOT/build"
DERIVED="$BUILD_DIR/DerivedData"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "==> Building $SCHEME (unsigned, generic iOS device)…"
xcodebuild build \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  >/dev/null

APP="$(/usr/bin/find "$DERIVED/Build/Products" -maxdepth 2 -name '*.app' -type d | head -1)"
if [ -z "$APP" ]; then echo "ERROR: built .app not found" >&2; exit 1; fi
echo "==> Built: $APP"

APP_NAME="$(basename "$APP")"
BIN_NAME="${APP_NAME%.app}"

echo "==> Fake-signing binary + any embedded frameworks with entitlements…"
ldid -S"$ENTITLEMENTS" "$APP/$BIN_NAME"
if [ -d "$APP/Frameworks" ]; then
  for fw in "$APP/Frameworks"/*.framework; do
    [ -d "$fw" ] || continue
    fwbin="$fw/$(basename "${fw%.framework}")"
    [ -f "$fwbin" ] && ldid -S "$fwbin"
  done
  for dylib in "$APP/Frameworks"/*.dylib; do
    [ -f "$dylib" ] && ldid -S "$dylib"
  done
fi

echo "==> Packaging Payload…"
PAYLOAD="$BUILD_DIR/Payload"
rm -rf "$PAYLOAD"
mkdir -p "$PAYLOAD"
cp -R "$APP" "$PAYLOAD/"

cd "$BUILD_DIR"
rm -f "$OUT_NAME.ipa" "$OUT_NAME.tipa"
/usr/bin/zip -qry "$OUT_NAME.ipa" Payload
cp "$OUT_NAME.ipa" "$OUT_NAME.tipa"
cd "$ROOT"

echo ""
echo "Done:"
echo "  $BUILD_DIR/$OUT_NAME.ipa"
echo "  $BUILD_DIR/$OUT_NAME.tipa   (AirDrop this to your device; TrollStore opens it directly)"
