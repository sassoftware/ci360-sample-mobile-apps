# CI 360 Sample Mobile App — Android (Kotlin)

## Overview

This is a native Android sample app (Kotlin, single-Activity) that demonstrates integration
with the SAS Customer Intelligence 360 (CI 360) mobile SDK. It covers the core SDK lifecycle —
initialize, shutdown, new session, detach/re-initialize identity, and device ID reset — along
with runtime configuration of Tenant ID, App ID, and Tag Server. Beyond lifecycle, it exercises
the SDK's visitor-facing capabilities: sending custom, page-view, and product/cart events;
associating a known identity with the current visitor (profile); loading interstitial, inline,
and data-only content spots; JSON/HTML search spots; location and geofence monitoring; push and
in-app message registration and inbox; and equivalent visitor event/content calls made through
CI 360's server-side REST gateway instead of the on-device SDK. A Diagnostics screen surfaces
live SDK values (device ID, session ID, tenant, tag server, etc.) and runtime permission status,
and a Debug Log screen shows a filterable table of recent SDK/app activity.

## SDK Usage Reference

See [`docs/COOKBOOK.md`](docs/COOKBOOK.md) for a capability-by-capability reference of every SDK
call this app makes — the real Kotlin code, an explanation of what it does, and which screen it's
wired to.

## Prerequisites

- **Android Studio**: Ladybug (2024.2.1) or newer, matching Android Gradle Plugin 8.6.1
- **JDK**: 17 (set via Gradle's Kotlin toolchain — `jvmToolchain(17)`)
- **Gradle**: 8.10.2 (via the included wrapper — no local Gradle install needed)
- **Android Gradle Plugin**: 8.6.1
- **Kotlin**: 2.0.21
- **Android SDK**: compileSdk / targetSdk 35, minSdk 24

Obtain the SAS CI 360 native Android SDK through your authorized SAS SDK distribution
and place `SASCollector.jar` at `app/libs/SASCollector.jar` before syncing the project.
The SDK binary is excluded from this public repository.

## Getting Started / Build & Run

1. Clone this repository.
2. Open the `ci360-android-app` folder in Android Studio.
3. Let Android Studio sync the project — it will generate a machine-specific `local.properties`
   (pointing at your local Android SDK) automatically on first sync. This file is intentionally
   gitignored; you don't need to create it by hand.
4. Select a run target (an emulator or a physical device) and run the app.

No API keys or additional credentials are needed to build and launch the app — it starts with
no CI 360 tenant configured.

## Configuring Your Tenant

The app does not ship with a preconfigured tenant. Tenant ID, App ID, and Tag Server are entered
at runtime from **Settings → App Configuration**, and default to blank on first launch. You'll
need your own CI 360 tenant to initialize the SDK and see live data:

1. Open **Settings → App Configuration**.
2. Enter your Tenant ID, App ID, and Tag Server.
3. Tap **Save** — this persists the values on-device and applies them to the SDK immediately.
4. From **Home**, tap **Initialize CI 360** (or use **New Session**) to (re)start collection
   against the saved configuration.

Use **Clear** on the App Configuration screen to remove the saved tenant.

## Screenshots

_Screenshots added separately — see `docs/screenshots/`._
