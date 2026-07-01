#!/bin/bash
# Builds Droplet in Release configuration, ad-hoc signs it, and zips it into
# dist/Droplet.zip, ready to attach to a GitHub Release.
set -euo pipefail
cd "$(dirname "$0")/.."

XCODE_PATH="${DROPLET_XCODE_PATH:-$HOME/Downloads/Xcode-beta.app}"
if [ -d "$XCODE_PATH/Contents/Developer" ]; then
  export DEVELOPER_DIR="$XCODE_PATH/Contents/Developer"
fi

echo "==> Regenerating Xcode project"
xcodegen generate

BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT

echo "==> Building Release configuration"
xcodebuild \
  -project Canvaz.xcodeproj \
  -scheme Canvaz \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR" \
  clean build

APP_PATH="$BUILD_DIR/Build/Products/Release/Droplet.app"
if [ ! -d "$APP_PATH" ]; then
  echo "error: expected build product not found at $APP_PATH" >&2
  exit 1
fi

echo "==> Ad-hoc signing"
codesign --sign - --force --deep "$APP_PATH"

echo "==> Packaging"
mkdir -p dist
rm -f dist/Droplet.zip
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" dist/Droplet.zip

echo "==> Done: dist/Droplet.zip"
