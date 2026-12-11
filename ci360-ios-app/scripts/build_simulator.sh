#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
BUILD="$ROOT/.build/simulator"
APP="$BUILD/CI360Simple.app"
FRAMEWORK="$ROOT/Frameworks/SASCollector.xcframework"

if [[ ! -d "$FRAMEWORK" ]]; then
  echo "SASCollector.xcframework is missing at $FRAMEWORK." >&2
  exit 2
fi

rm -rf "$BUILD"
mkdir -p "$APP/Frameworks"

TARGET="$(uname -m)-apple-ios16.0-simulator"
SWIFTC="$(xcrun --sdk iphonesimulator --find swiftc)"
SIMULATOR_FRAMEWORK="$(find "$FRAMEWORK" -path '*simulator/SASCollector.framework' -type d | head -1)"
if [[ -z "$SIMULATOR_FRAMEWORK" ]]; then
  echo "SASCollector.xcframework has no simulator framework slice." >&2
  exit 2
fi
SIMULATOR_FRAMEWORKS_DIR="$(dirname "$SIMULATOR_FRAMEWORK")"

SWIFT_SOURCES=($(find "$ROOT/Sources" -name '*.swift' -print | sort))

"$SWIFTC" \
  -parse-as-library \
  -target "$TARGET" \
  -sdk "$SDK" \
  -F "$SIMULATOR_FRAMEWORKS_DIR" \
  -import-objc-header "$ROOT/Interop/CI360Native-Bridging-Header.h" \
  -framework SASCollector \
  -framework CoreLocation \
  -framework SwiftUI \
  -framework UIKit \
  -framework WebKit \
  -framework UserNotifications \
  -Xlinker -rpath \
  -Xlinker @executable_path/Frameworks \
  "${SWIFT_SOURCES[@]}" \
  -o "$APP/CI360Simple"

cp "$ROOT/Resources/Info.plist" "$APP/Info.plist"
cp "$ROOT/Resources/material_icons_regular.otf" "$APP/material_icons_regular.otf"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable CI360Simple" "$APP/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.example.ci360simple" "$APP/Info.plist"

cp -R "$SIMULATOR_FRAMEWORK" "$APP/Frameworks/"
codesign --force --sign - "$APP/Frameworks/SASCollector.framework"
codesign --force --sign - "$APP"
echo "$APP"
