# CI 360 Sample Mobile App — Flutter (Android)

A real, working sample app demonstrating the SAS Customer Intelligence 360 (CI 360) mobile SDK
integration in Flutter, packaged for the **Android** platform target only. This folder contains
just the `android/` platform project (no `ios/`); a Flutter/iOS counterpart with the same shared
Dart codebase lives alongside it in this monorepo as `ci360-flutter-ios-app`.

## Overview

The app is a single Flutter codebase (`lib/`) with three tabs — Home, Info, and Settings — that
exercise the CI 360 mobile SDK (via the vendored `mobile_sdk_flutter` plugin) end to end:

- **SDK lifecycle control** — Initialize, Reset Device ID, Detach Identity, Detach & Re-Initialize,
  New Session, and Disable SDK, all backed by the SDK's `executeOperation` runtime-host contract.
- **Profile** — associate a known identity (type/value pair) with the current CI 360 visitor and
  view the resulting Device ID / CI 360 ID.
- **Events** — send custom named app events, `newPage` page-view events, and product-view/cart
  events with JSON attributes.
- **Notifications** — register a device token for CI 360 mobile messages, request notification
  permission, and inspect an in-app/push message inbox.
- **Content** — load interstitial, inline, and data-only spots, including registering spot
  viewable/clicked events.
- **Search** — load JSON and HTML search spots, with the HTML result rendered in an embedded
  WebView.
- **Diagnostics** — read live SDK values (App Version, Tenant ID, Tag Server, Device ID, CI 360
  ID, Session ID, Load ID) and current location permission status.
- **Location & Geofence** — start or stop CI 360 location and geofence monitoring.
- **Server-Side APIs / Server-Side Content** — send visitor load events and fetch personalized
  content directly through the CI 360 server-side REST gateway, independent of the on-device SDK.
- **Spot Definitions** — edit the Spot IDs used by Content, Search, and Server-Side Content.
- **Debug Log** — a filterable, timestamped log of SDK and app activity for troubleshooting.

Which of these appear in the Home/Settings screen is controlled by a `modules.json` module list
(all modules are enabled if the file is absent or unreadable).

## SDK Integration Cookbook

For a side-by-side comparison of each SDK capability above against the equivalent Native Android
(Kotlin) call — real code from both apps, feature by feature — see
[`docs/COOKBOOK.md`](docs/COOKBOOK.md).

## Prerequisites

- Flutter / Dart SDK — `environment.sdk: ^3.12.2` (see `pubspec.yaml`); install a matching stable
  Flutter release from [flutter.dev](https://flutter.dev/).
- Android Studio, with the Android SDK and platform tools installed.
- A JDK compatible with your installed Android Gradle Plugin (Android Studio bundles one under
  Settings > Build Tools > Gradle if you don't have a standalone JDK configured).
- An Android emulator (API 24+) or a physical Android device with USB debugging enabled.

The Flutter bridge (`mobile_sdk_flutter`) is included as a local path dependency
(see `pubspec.yaml`), but the native SDK binary is excluded from this public repository.
Before building, obtain the Android SDK through your authorized SAS SDK distribution
and place `SASCollector.jar` at `mobile_sdk_flutter/android/libs/SASCollector.jar`.

## Getting Started / Build & Run

1. Install dependencies:

   ```
   flutter pub get
   ```

2. Confirm a device is available:

   ```
   flutter devices
   ```

3. Run the app:

   ```
   flutter run
   ```

`android/local.properties` is intentionally not committed (it's environment-specific — SDK/Flutter
paths). Flutter and Android Studio regenerate it automatically the first time you build or open
the project, so no manual setup is required there.

## Configuring Your Tenant

The app does not ship with a baked-in tenant. Enter your CI 360 tenant details at runtime from
**Settings > App Configuration**:

- **Tenant ID**
- **App ID**
- **Tag Server**

All three fields default to blank. Tap **Save** to persist the configuration and apply it to the
SDK (this starts a new session); **Clear** removes the stored configuration. The current values
are also visible read-only on the **Info** tab.

## Screenshots

_Screenshots added separately — see `docs/screenshots/`._
