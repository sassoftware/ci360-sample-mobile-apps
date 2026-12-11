#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/.build/simulator/CI360Simple.app"
NAME="${CI360_SIMULATOR_NAME:-ci360_ios}"
DEVICE_TYPE="${CI360_SIMULATOR_DEVICE_TYPE:-com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro}"
RUNTIME="${CI360_SIMULATOR_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-26-5}"
SCREENSHOT="${CI360_SIMULATOR_SCREENSHOT:-$ROOT/.build/simulator/home.png}"
BUNDLE_ID="com.example.ci360simple"

if [[ ! -d "$APP" ]]; then
  echo "Simulator app is missing. Run scripts/build_simulator.sh first." >&2
  exit 2
fi

UDID="$(
  xcrun simctl list devices available -j |
    python3 -c '
import json
import sys

name = sys.argv[1]
devices = json.load(sys.stdin)["devices"]
print(
    next(
        (
            device["udid"]
            for runtime_devices in devices.values()
            for device in runtime_devices
            if device["name"] == name and device.get("isAvailable", False)
        ),
        "",
    )
)
' "$NAME"
)"
if [[ -z "$UDID" ]]; then
  UDID="$(xcrun simctl create "$NAME" "$DEVICE_TYPE" "$RUNTIME")"
fi

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID"
sleep 3
mkdir -p "$(dirname "$SCREENSHOT")"
xcrun simctl io "$UDID" screenshot "$SCREENSHOT"

echo "Simulator: $NAME"
echo "Simulator UDID: $UDID"
echo "Screenshot: $SCREENSHOT"
