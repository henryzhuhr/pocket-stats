# API 审计

- UserDefaults 仅保存应用授权绑定，CA92.1。文件系统容量使用 85F4.1，仅本机显示。按 [Apple 清单](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)复核每次依赖变化。
- UIDevice 电池与 ProcessInfo 热状态、低电量、核心、物理内存仅用于读数。禁止组合成设备指纹。
- Mach host_statistics、host_statistics64、host_processor_info 读取 CPU 和 VM 计数。getifaddrs 读取 en0 与蜂窝字节差，不发送接口名。发布前核对当前 SDK 文档、允许用途和真机返回，不能确认的采集项移至 Lab。sysctlbyname 平均负载仅供 Lab。
- Network.framework 前台 Wi-Fi，Security 校验 TLS 和设备本地钥匙串。没有广告、分析 SDK、运行时 AI 或账号。遇到功能变化重新审计。
