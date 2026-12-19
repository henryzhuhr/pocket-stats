<p align="center">
  <img src="apps/ios/Variants/Store/Assets.xcassets/AppIcon.appiconset/Icon.png" width="92" alt="Pocket Stats">
</p>

# Pocket Stats

[![iOS and iPadOS 17+](https://img.shields.io/badge/iOS%20%26%20iPadOS-17%2B-147EFB?logo=apple&logoColor=white)](apps/ios/)
[![Android API 26+](https://img.shields.io/badge/Android-API%2026%2B-18794E?logo=android&logoColor=white)](apps/android/)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-F05138?logo=swift&logoColor=white)](apps/ios/Features/)
[![Jetpack Compose](https://img.shields.io/badge/Jetpack%20Compose-425CC7?logo=jetpackcompose&logoColor=white)](apps/android/app/src/main/)
[![MIT License](https://img.shields.io/badge/License-MIT-64748B)](LICENSE)

**See what your phone or tablet is doing, right on the device.** Pocket Stats runs without an account or server. Open it to check memory, battery and storage, or follow CPU activity on iPhone and iPad.

[简体中文](README.zh-CN.md) · [Build guide](docs/development.md) · [Metric catalog](specs/metrics/catalog.csv) · [Privacy](docs/privacy.md)

## What can I see?

| Feature | iPhone & iPad | Android phones & tablets |
| --- | --- | --- |
| CPU | Live usage, per-core activity and a short history | Available core count |
| Memory | Total, estimated usage and breakdown | Total and available |
| Power | Battery level, charging, Low Power Mode and thermal state | Battery level |
| Storage | Used, available and total | Available |
| Network | Combined Wi-Fi and cellular rates | Unavailable |
| Export and reporting | JSON snapshot and optional home reporting | Local only |

Both apps sample every two seconds while active. Available readings depend on the device. The iOS dashboard keeps the latest 60 samples in memory and starts a new timeline when you return.

## Run from source

Pocket Stats is in development. **Store** is the standard build. **Lab** installs alongside it and adds diagnostics without elevated privileges. Android is an early offline prototype.

### iPhone and iPad

1. Open [PocketStats.xcodeproj](apps/ios/PocketStats.xcodeproj) in Xcode 26 or later.
2. Choose `PocketStats` or `PocketStatsLab`, select an iOS 17+ simulator and run. For a physical device, set your signing team and a unique bundle ID first.

Simulator readings can reflect the host Mac. Use a physical device to check battery and network behavior.

### Android

Open [apps/android](apps/android/) in Android Studio with JDK 17, SDK 35 and Build Tools 35.0.0. Choose `storeDebug` or `labDebug` and run on API 26 or later. To build both debug APKs from the repository root, run

```sh
cd apps/android
./gradlew assembleStoreDebug assembleLabDebug
```

## Optional home reporting

On iOS, open the antenna menu, import a trusted profile, verify the certificate fingerprint and grant permission separately. Reporting is off by default. It pauses outside the configured Wi-Fi or in the background. Disk readings stay on the device.

The [setup guide](specs/reporting/otlp.md) covers [OpenTelemetry](https://opentelemetry.io/) over HTTPS. You can use [infra-monitor](https://github.com/henryzhuhr/infra-monitor) for device registration and Grafana dashboards.

## Support and contributions

Read the [troubleshooting notes](docs/support.md) or [open an issue](https://github.com/henryzhuhr/pocket-stats/issues) with the platform, build variant and steps to reproduce. Keep credentials, profiles and personal readings out of public reports. For code changes, see the [architecture](docs/architecture.md) and [build checks](docs/development.md).

## Source reference

The iOS CPU usage ring, per-core view and memory usage estimates draw on [Stats](https://github.com/exelban/stats) for macOS. Stats is licensed under the [MIT License](notices/Stats.txt), copyright (c) 2019 Serhiy Mytrovtsiy.

## License

[MIT](LICENSE)

[Branching and versioning](docs/releases.md) · [Changelog](CHANGELOG.md)
