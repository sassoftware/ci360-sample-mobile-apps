# CI 360 Sample Mobile App — React Native (Android)

A sample Android app built with React Native that demonstrates integrating the SAS Customer
Intelligence 360 (CI 360) mobile SDK. This folder contains only the `android/` platform project;
an iOS counterpart lives alongside it in this monorepo as the sibling `ci360-react-native-ios-app`
folder, built from the same shared React Native source.

## Overview

The app is a tabbed sample (Home / Info / Settings) that exercises the CI 360 SDK end to end:

- **Home** — SDK control actions: Initialize CI 360, Reset Device ID, Detach Identity,
  Detach & Re-Initialize, and New Session (restart collection without changing identity), plus
  entry points into the feature screens below.
- **Profile** — associate a known identity with the current visitor via `identify(type, value)`,
  and view the current Device ID / CI 360 ID.
- **Events** — a hub for sending a Custom Event with JSON attributes, tracking a page view via
  `newPage(uri)`, and sending a product view or cart event (the vendored bridge exposes only the
  generic `addAppEvent` API, so cart events are sent through that path).
- **Notifications** — register a device token for push/in-app messaging
  (`registerForMobileMessage`); this is a partial port covering device-token registration only,
  not a full message inbox.
- **Location & Geofence** — start or stop CI 360 location monitoring.
- **Spot Definitions** — a minimal probe screen for `registerSpotViewable`,
  `registerSpotClicked`, and `loadSpotData` against a single Spot ID.
- **Diagnostics** — live SDK values (app version, tenant ID, tag server, device ID, CI 360 ID,
  session ID, load ID), the currently saved runtime config, and permission status.
- **Info** — static app/tenant/device summary, including the vendored SDK version.
- **Settings** — App Configuration (tenant setup) and a Debug Log of recent SDK/app activity,
  with an optional Disable SDK action.
- **Debug Log** — a filterable, level-colored table (success/warning/error/info/debug) of SDK and
  app events captured during the session.

## SDK Integration Cookbook

For a side-by-side comparison of the Native Android (Kotlin) and React Native (TypeScript) code
for each CI 360 SDK capability in this app, see [`docs/COOKBOOK.md`](docs/COOKBOOK.md).

## Prerequisites

- Node.js >= 18
- React Native 0.76.5 / React 18.3.1 (installed via `npm install`; the React Native
  bridge is included locally as the `mobile-sdk-react-native` dependency)
- Android Studio, with:
  - Android SDK Platform 35 (compileSdk), minimum SDK 24, target SDK 34
  - NDK 26.1.10909125
  - JDK 17 (required by Gradle 8.10.2, used by this project)

The bridge's `android/build.gradle` resolves the native CI 360 Android SDK
(`com.sas.mkt:mobile-sdk-android:1.89.1`) from `https://sdk.ci360.sas.com/android`.
Network access to that Maven repository is required; the SDK binary is not
included in this public repository.

## Getting Started / Build & Run

```
npm install
npm run android
```

This installs dependencies (including the vendored `mobile-sdk-react-native` package) and builds
and launches the app on a connected device or emulator.

`android/local.properties` is intentionally not committed — Android Studio or the React Native
CLI generates it automatically (it points Gradle at your local Android SDK install).

## Configuring Your Tenant

The app does not ship with a pre-configured tenant. Enter your CI 360 connection details at
runtime from **Settings → App Configuration**:

- **Tenant ID**
- **App ID**
- **Tag Server**

All three fields default to blank and are persisted on-device once saved. Saving applies the
values immediately by initializing the CI 360 SDK; use **Clear** to reset them.

## Screenshots

_Screenshots added separately — see `docs/screenshots/`._
