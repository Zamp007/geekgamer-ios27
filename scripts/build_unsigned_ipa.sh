#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${1:-Geekgamer-iOS27-PG9116-v2.0.0-unsigned.ipa}"
BUILD_APP="build/ios/iphoneos/Runner.app"
OUT_DIR="dist"

if [ ! -d "$BUILD_APP" ]; then
  echo "ERROR: $BUILD_APP not found! Run 'flutter build ios --release --no-codesign' first."
  exit 1
fi

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/Payload"

echo "==> Copying Runner.app into Payload/..."
cp -R "$BUILD_APP" "$OUT_DIR/Payload/Runner.app"

# Remove any leftover code signatures so GBox / ESign / AltStore / SideStore can sign cleanly
rm -rf "$OUT_DIR/Payload/Runner.app/_CodeSignature"

echo "==> Packaging unsigned IPA: $OUT_DIR/$APP_NAME"
(
  cd "$OUT_DIR"
  zip -qr "$APP_NAME" Payload
  shasum -a 256 "$APP_NAME" > "${APP_NAME}.sha256"
)

rm -rf "$OUT_DIR/Payload"

echo "==> Unsigned IPA ready for GBox:"
ls -lh "$OUT_DIR/$APP_NAME"
cat "$OUT_DIR/${APP_NAME}.sha256"
