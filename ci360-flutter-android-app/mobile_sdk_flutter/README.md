# CI 360 Flutter SDK Bridge

This package exposes the SAS Customer Intelligence 360 native mobile SDK to
Flutter through typed Dart APIs, method channels, and native platform views.

Import the public API:

```dart
import 'package:mobile_sdk_flutter/sas_collector_sdk.dart';
```

## API Areas

| Area | Dart API |
| --- | --- |
| Configuration | `setTenant`, `setTenantId`, `setTagServer` |
| Lifecycle | `setApplicationVersion`, `shutdown`, `isEnabled` |
| Identity | `identity`, `detachIdentity` |
| Navigation and events | `newPage`, `addAppEvent` |
| Messaging | `registerForMobileMessages`, messaging delegate setup |
| Diagnostics | Device, tenant, CI 360, session, load, app, and SDK getters |
| Location | Start and disable location monitoring |
| Spot data | Load data and register viewable or clicked content |
| Spot views | Inline and interstitial native platform views |

The bridge keeps CI 360 method names aligned with the native SDK. Platform
implementations live in `android/` and `ios/`; the reference application
that exercises this package is in the parent project.

Native SDK binaries and mobile-messaging configuration are supplied by the
integrating application. Do not commit tenant credentials, bearer tokens, or
customer-specific Firebase/APNs files to this package.
