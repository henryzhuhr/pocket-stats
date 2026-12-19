# 开发与验证

用 Xcode 26 或更高版本打开 apps/ios/PocketStats.xcodeproj，选择 PocketStats 或 PocketStatsLab。最低 iOS 17。真机在 Signing & Capabilities 设置团队和自己的唯一 Bundle ID。Lab 使用开发签名，设备需开启开发者模式。模拟器可能返回宿主机读数。仓库根目录执行 scripts/ios.sh 可测试协议并检查两端构建产物，默认检查项目原始 Bundle ID。

Android Studio 打开 apps/android，使用 JDK 17、Android SDK 35 和 Build Tools 35.0.0。设置 ANDROID_HOME 后执行下列命令。Release 未签名，调试包可安装。

    cd apps/android
    ./gradlew assembleStoreDebug assembleLabDebug assembleStoreRelease assembleLabRelease

更新 docs/privacy.md 后同步到 apps/ios/Resources/privacy.md。运行 python3 scripts/check.py。禁止提交令牌、签名文件、家庭配置、真实设备列表或运行数据。
