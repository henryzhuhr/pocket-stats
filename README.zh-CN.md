<p align="center">
  <img src="apps/ios/Variants/Store/Assets.xcassets/AppIcon.appiconset/Icon.png" width="92" alt="Pocket Stats">
</p>

# Pocket Stats

[![iOS and iPadOS 17+](https://img.shields.io/badge/iOS%20%26%20iPadOS-17%2B-147EFB?logo=apple&logoColor=white)](apps/ios/)
[![Android API 26+](https://img.shields.io/badge/Android-API%2026%2B-18794E?logo=android&logoColor=white)](apps/android/)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-F05138?logo=swift&logoColor=white)](apps/ios/Features/)
[![Jetpack Compose](https://img.shields.io/badge/Jetpack%20Compose-425CC7?logo=jetpackcompose&logoColor=white)](apps/android/app/src/main/)
[![MIT License](https://img.shields.io/badge/License-MIT-64748B)](LICENSE)

**在手机和平板上直接查看设备状态。** 打开 Pocket Stats 就能查看内存、电量和可用空间，无需注册或部署服务器。在 iPhone 和 iPad 上，还能观察 CPU 占用随时间的变化。

[English](README.md) · [构建指南](docs/development.md) · [指标目录](specs/metrics/catalog.csv) · [隐私政策](docs/privacy.md)

## 能看到哪些数据？

| 功能 | iPhone 与 iPad | Android 手机与平板 |
| --- | --- | --- |
| CPU | 实时占用、各核心使用率和近期趋势 | 可用核心数 |
| 内存 | 总量、估算用量和内存分项 | 总量和可用内存 |
| 电池与热状态 | 电量、充电状态、低电量模式和系统热状态 | 电量 |
| 存储 | 已用、可用和总容量 | 可用空间 |
| 网络 | Wi-Fi 与蜂窝网络合计上下行速率 | 暂不支持 |
| 导出与上报 | JSON 快照和可选的家庭上报 | 仅本机查看 |

两个平台都在前台每 2 秒采样一次，具体读数取决于设备。iOS 版在内存中保留最近 60 个样本，重新回到前台时开始一段新曲线。

## 从源码运行

项目仍在开发中。**Store** 是标准构建，**Lab** 提供额外诊断功能，可与标准版同时安装。两个版本遵守相同的系统权限限制。Android 目前是离线原型。

### iPhone 与 iPad

1. 使用 Xcode 26 或更高版本打开 [PocketStats.xcodeproj](apps/ios/PocketStats.xcodeproj)。
2. 选择 `PocketStats` 或 `PocketStatsLab`，在 iOS 17 或更高版本的模拟器上运行。安装到真机前，请设置开发团队和唯一的 Bundle ID。

模拟器可能显示宿主 Mac 的读数。验证电池和网络行为时请使用真机。

### Android

在 Android Studio 中打开 [apps/android](apps/android/)，准备 JDK 17、SDK 35 和 Build Tools 35.0.0。选择 `storeDebug` 或 `labDebug`，在 API 26 或更高版本的设备上运行。也可以从仓库根目录执行以下命令构建两个调试包。

```sh
cd apps/android
./gradlew assembleStoreDebug assembleLabDebug
```

## 可选的家庭上报

iOS 版默认关闭上报。点击右上角天线图标，导入可信配置，核对证书指纹，再单独授权发送。离开指定 Wi-Fi 或进入后台时自动暂停。磁盘读数仅在本机显示。

[接入指南](specs/reporting/otlp.md) 介绍如何通过 HTTPS 发送 [OpenTelemetry](https://opentelemetry.io/) 指标。需要设备注册和 Grafana 看板时，可搭配 [infra-monitor](https://github.com/henryzhuhr/infra-monitor) 使用。

## 反馈与贡献

遇到问题可先查阅[排查指南](docs/support.md)，或[提交 Issue](https://github.com/henryzhuhr/pocket-stats/issues)，注明平台、构建版本和复现步骤。请勿公开凭据、配置文件或个人设备读数。参与开发前可以阅读[架构说明](docs/architecture.md)和[构建检查](docs/development.md)。

## 参考来源

iOS 版的 CPU 占用圆环、逐核视图和内存用量估算参考了 macOS 项目 [Stats](https://github.com/exelban/stats)。该项目采用 [MIT 许可证](notices/Stats.txt)，原版权声明为 Copyright (c) 2019 Serhiy Mytrovtsiy。

## 许可证

[MIT](LICENSE)

[分支与版本管理](docs/releases.md) · [更新日志](CHANGELOG.md)
