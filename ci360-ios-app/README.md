# CI 360 Sample Mobile App - iOS (Swift)

## Overview

This is a native SwiftUI reference client for the SAS Customer Intelligence 360 (CI 360) `SASCollector` iOS SDK. It exercises the SDK's mobile API surface end to end through a real, buildable app rather than documentation stubs: SDK lifecycle control (initialize, reset device ID, detach/re-initialize identity, start a new session), visitor identification (Profile), custom app events, page-view events, and product-view/cart events, push and in-app messaging registration with a live message inbox, personalized content delivery (interstitial, inline, and data-only spots) and content search (JSON/HTML spots), location and geofence monitoring, a Diagnostics screen that reads back live SDK-reported values, and direct calls to CI 360's server-side REST gateway for visitor events and content. Every action is wired to the real `SASCollector` framework through a thin Swift facade (`Sources/SDK.swift`), with a `Sources/DebugLogScreen.swift` activity log and toast feedback so each call's result is visible immediately.

## SDK Usage Reference

See [`docs/COOKBOOK.md`](docs/COOKBOOK.md) for a per-capability reference showing the real Swift call site for every SDK feature this app exercises (initialize, identity, events, content, search, location, notifications, and the server-side APIs), each paired with an explanation and a note on which screen it's wired to.

## Prerequisites

- **macOS with Xcode installed.** There is no Xcode project in this folder — the build script resolves `swiftc` and the SDKs it needs via `xcrun`, so whichever Xcode/command-line-tools install is active on the machine is what gets used.
- **iOS 16.0 SDK support.** `scripts/build_simulator.sh` compiles against the target triple `<arch>-apple-ios16.0-simulator`, so the active Xcode must provide an iOS 16+ SDK. No other Swift language version is pinned in the script.
- **`SASCollector.xcframework`** (the CI 360 iOS SDK binary), placed at `Frameworks/SASCollector.xcframework` in this app's root. It is not checked into this repo — the build script checks for it and fails immediately if it's missing.
- **An iOS Simulator.** `scripts/run_simulator.sh` creates/boots one automatically (see below). Only a simulator build/run flow is scripted in this folder today; there is no Xcode project for signing and deploying to a physical device.

## Getting Started / Build & Run

This app has no `.xcodeproj` or `.xcworkspace`. It builds by invoking `swiftc` directly on every file under `Sources/` in a single compilation — there is no Xcode build step to open or configure.

1. **Provide the SDK.** Drop your `SASCollector.xcframework` into `Frameworks/SASCollector.xcframework` (relative to this app's root).

2. **Build for the simulator:**

   ```bash
   scripts/build_simulator.sh
   ```

   This script:
   - Resolves the `iphonesimulator` SDK path and `swiftc` via `xcrun`.
   - Locates the simulator slice inside `SASCollector.xcframework`.
   - Compiles every `Sources/*.swift` file in one `swiftc` invocation, using `-parse-as-library`, target `<arch>-apple-ios16.0-simulator`, `-import-objc-header Interop/CI360Native-Bridging-Header.h` (which just imports `<SASCollector/SASCollector.h>` so the SDK's headers are visible to Swift), and linking `SASCollector`, `CoreLocation`, `SwiftUI`, `UIKit`, `WebKit`, and `UserNotifications`.
   - Produces `.build/simulator/CI360Simple.app`, copies in `Resources/Info.plist` and `Resources/material_icons_regular.otf`, patches `CFBundleExecutable`/`CFBundleIdentifier` with `PlistBuddy`, embeds the simulator slice of the SDK framework, and ad-hoc code-signs both the framework and the app bundle.

3. **Run on a simulator:**

   ```bash
   scripts/run_simulator.sh
   ```

   This creates/boots a simulator named `ci360_ios` (default device type iPhone 17 Pro, runtime iOS 26.5 — override with the `CI360_SIMULATOR_NAME`, `CI360_SIMULATOR_DEVICE_TYPE`, and `CI360_SIMULATOR_RUNTIME` environment variables), installs and launches the app built in step 2 (bundle ID `com.example.ci360simple`), and saves a screenshot to `.build/simulator/home.png` (override with `CI360_SIMULATOR_SCREENSHOT`).

## Configuring Your Tenant

The app ships with no tenant configured. On launch, go to **Settings > App Configuration** and enter your own CI 360 tenant's:

- **Tenant ID**
- **App ID**
- **Tag Server**

All three fields default to blank and are persisted locally once saved. After saving, use **Home > Initialize CI 360** to start SDK collection with that configuration. You will need access to your own CI 360 tenant to use this app meaningfully.

## Screenshots

_Screenshots added separately — see `docs/screenshots/`._
