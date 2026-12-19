# 架构

同一主干。Apple 的 App 管理窗口，Features 负责 SwiftUI，Collectors 提供系统读数，Core 负责快照和家庭传输。Xcode Target 只引用各自的 Variants 目录。Lab 独有平均负载和原始快照。iPad 首次请求横屏，允许系统选择四个方向。宽度达到 760 点时双列。

Android 使用 Kotlin 和 Compose，main 提供单一前台采样循环和自适应网格。store 与 lab 源集分别实现诊断扩展，Lab 额外展示 Android API 等级。独立应用标识隔离数据。没有常驻服务或额外权限。

跨端共享 specs 的语义，保留已部署 Apple 网关识别的 ios.*。both 代表同平台两个版本，缺失值不补零。Android 电量百分数归一化需除以 100。可用内存估算和应用可见的 CPU 核心数依赖平台，不能直接等同。
