#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

xcodegen generate

xcodebuild \
  -project AODashboard.xcodeproj \
  -scheme AODashboard \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build

APP="build/DerivedData/Build/Products/Release-iphoneos/AODashboard.app"
BIN="$APP/AODashboard"

echo "===== binary build command ====="
vtool -show-build "$BIN"
echo "===== architecture ====="
lipo -info "$BIN"
echo "===== device family ====="
plutil -extract UIDeviceFamily json -o - "$APP/Info.plist"
echo "===== bundle identifier ====="
plutil -extract CFBundleIdentifier raw "$APP/Info.plist"

rm -rf build/Payload
mkdir -p build/Payload
cp -R "$APP" build/Payload/
(
  cd build
  rm -f AODashboard-unsigned.ipa
  zip -r AODashboard-unsigned.ipa Payload
)

echo "===== ipa ====="
ls -l build/AODashboard-unsigned.ipa
