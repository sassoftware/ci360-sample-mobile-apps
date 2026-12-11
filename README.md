# SAS Customer Intelligence 360 - Sample Mobile Apps

## Overview
SAS CI360 Sample Mobile Apps are working examples of how to integrate the SAS Customer Intelligence 360 mobile SDK across native and hybrid frameworks. Each app in this repository is a real, buildable sample — not just documentation — covering the SDK's core lifecycle (initialize, session management, device identity), event sending, profile/identity association, and server-side event/content calls. These apps can also be used for local debugging and troubleshooting against a live CI360 tenant.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [List of Sample Mobile Apps](#list-of-sample-mobile-apps)
3. [Getting Started](#getting-started)
4. [Repository Structure](#repository-structure)
5. [License](#license)

## <a name="prerequisites"></a>Prerequisites
Prerequisites vary by platform/framework and are listed in detail in each app's own README. In general, you will need:

- A CI360 tenant account (Tenant ID, App ID, and Tag Server) to associate with the SDK.
- The latest Android Studio, for Android-related work.
- The latest Xcode, for iOS-related work.
- Node.js, for the React Native apps.
- The Flutter SDK, for the Flutter apps.

## <a name="list-of-sample-mobile-apps"></a>List of Sample Mobile Apps
| App | Platform | Framework |
|---|---|---|
| [ci360-android-app](./ci360-android-app/) | Android | Native (Kotlin) |
| [ci360-ios-app](./ci360-ios-app/) | iOS | Native (Swift) |
| [ci360-flutter-android-app](./ci360-flutter-android-app/) | Android | Flutter |
| [ci360-flutter-ios-app](./ci360-flutter-ios-app/) | iOS | Flutter |
| [ci360-react-native-android-app](./ci360-react-native-android-app/) | Android | React Native |
| [ci360-react-native-ios-app](./ci360-react-native-ios-app/) | iOS | React Native |

Note: the native apps are a scope addition beyond the original hybrid-framework-only sample set — they're included here so all six platform/framework combinations are maintained together in one place.

## <a name="getting-started"></a>Getting Started
Pick the app matching your platform and framework from the table above, then follow that app's own README for prerequisites and build steps. Each app is self-contained — you don't need anything from a sibling folder to build and run it.

Native SDK binaries are not included in this public repository. Follow the selected
app's prerequisites to supply the SDK locally or resolve it through Maven.

Once running, open the app's Settings/Config screen and enter your own CI360 Tenant ID, App ID, and Tag Server — these are never pre-filled with a real tenant's credentials.

## <a name="repository-structure"></a>Repository Structure
The Flutter and React Native apps are each split into a separate folder per platform (`-android-app` / `-ios-app`) so every folder here is a minimal, single-platform, ready-to-clone sample, even though Flutter and React Native both support building for either platform from one codebase.

## <a name="license"></a>License
This project is licensed under the [Apache 2.0 License](./LICENSE.txt).

## Contributing
See [CONTRIBUTING.md](./CONTRIBUTING.md) and the
[Contributor Agreement](./ContributorAgreement.txt) for review and sign-off requirements.

## Additional Resources
For more information, see [Integrate SAS Customer Intelligence 360 Mobile SDKs with a Hybrid App](https://go.documentation.sas.com/doc/en/cintcdc/production.a/cintmobdg/n15inj97vlw7s9n14bi52qthcqcd.htm).
