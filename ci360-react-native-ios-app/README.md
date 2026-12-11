# CI 360 Sample Mobile App — React Native (iOS)

A React Native sample app demonstrating integration with the SAS Customer Intelligence 360 (CI 360) mobile SDK. This folder is the **iOS-only** build of the shared React Native sample — it ships just the `ios/` native project (no `android/`), as a focused single-platform reference. An Android counterpart of the same React Native codebase lives alongside it in this monorepo as `ci360-react-native-android-app`.

## Overview

The app is a tabbed (Home / Info / Settings) demo of the CI 360 mobile SDK surface, built on top of the vendored `mobile-sdk-react-native` bridge:

- **Home** — SDK lifecycle controls (Initialize, Reset Device ID, Detach Identity, Detach & Re-Initialize, New Session) plus entry points into the feature screens below.
- **Profile** — associates a known identity (type/value pair) with the current visitor via `identify()`, and displays the current Device ID and CI 360 ID.
- **Events** — a hub for three event flows: a custom named event with a free-form JSON attributes payload, a `newPage` page-view event by URI, and a combined product-view / cart-item event screen (cart events are sent through the same generic app-event call, since the vendored bridge has no dedicated cart-event API).
- **Notifications** — registers a device token for mobile messaging (`registerForMobileMessage`); this is a device-token-registration screen only, not a full message inbox.
- **Diagnostics** — surfaces live SDK values (app version, tenant ID, tag server, device ID, CI 360 ID, session ID, load ID) alongside the currently saved tenant configuration.
- **Location & Geofence** — start/stop CI 360 location and geofence monitoring. Runtime location-permission handling is not wired up in this sample; the SDK calls work regardless of permission state.
- **Spot Definitions** — a lightweight probe for registering a spot as viewable/clicked and loading its spot data by ID.
- **Settings / Debug Log** — an in-app, filterable log of SDK and app activity, plus a shortcut to disable the SDK (shutdown) and to the App Configuration screen.
- **App Configuration** (under Settings) — where the tenant is configured at runtime; see below.

## SDK Integration Cookbook

For a feature-by-feature, side-by-side comparison of the native Swift SDK calls against their React Native/TypeScript equivalents (bridge code plus UI usage), see [`docs/COOKBOOK.md`](docs/COOKBOOK.md).

## Prerequisites

- **Node.js** >= 18
- **React Native** 0.76.5 (**React** 18.3.1)
- **Xcode** (current stable, with an iOS Simulator runtime installed)
- **CocoaPods**, installed via Bundler (see `Gemfile`)
- **Ruby** >= 2.6.10, with **Bundler**

The React Native bridge (`mobile-sdk-react-native`) is included as a local dependency
(`file:./mobile-sdk-react-native` in `package.json`), but the native SDK binary is
excluded from this public repository. Before installing dependencies, obtain the
iOS SDK through your authorized SAS SDK distribution and place
`SASCollector.xcframework` at `mobile-sdk-react-native/ios/SASCollector.xcframework`.

## Getting Started / Build & Run

From the app root:

```bash
npm install

cd ios
bundle install
bundle exec pod install
cd ..

npm run ios
```

`npm run ios` builds and launches the app in the iOS Simulator via `react-native run-ios`. Xcode resolves its Node binary dynamically at build time (`ios/.xcode.env` runs `command -v node`), so no machine-specific Node path needs to be configured.

## Configuring Your Tenant

The app does not ship with a preconfigured tenant. Open **Settings → App Configuration** and fill in:

- **Tenant ID**
- **App ID**
- **Tag Server**

All three fields default to blank and are entered at runtime — there is nothing to set at build time. Tapping **Save** persists the values on-device and immediately initializes the CI 360 SDK with them; **Clear** wipes the saved configuration. The Home screen's SDK actions (Initialize, New Session, Detach & Re-Initialize) reuse this saved configuration automatically.

## Screenshots

_Screenshots added separately — see `docs/screenshots/`._
