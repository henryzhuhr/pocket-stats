# Apple 发布门禁

仅发布 PocketStats。以下须由发布负责人逐项确认。构建成功不等于通过审核。

- [ ] 用符合[当前 SDK 要求](https://developer.apple.com/support/upcoming-requirements/)的 Xcode 签名归档，在 Organizer 验证并检查隐私报告。检查无 Lab 标记、私有符号、未声明 SDK 或后台模式。
- [ ] 按 [API 审计](api-audit.md) 真机测试。iPhone、iPad 检查冷启动、横竖屏、分屏、动态字体、VoiceOver、权限拒绝、断网、网关改变、错误证书、返回家庭网络、后台暂停、替换和删除配置。
- [ ] 在公开分支发布并匿名访问 docs/privacy.md 和 docs/support.md，填入 App Store Connect。核对应用内政策、维护者联系方式和支持渠道。
- [ ] 根据[隐私标签定义](https://developer.apple.com/app-store/app-privacy-details/)核实维护者及合作方是否可访问用户上报。自托管不自动等于无收集。仅系统 TLS 和 CryptoKit，复核[出口合规](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/)和目标地区资质。
- [ ] 提供真实截图、年龄分级、审核说明、TestFlight 结果。复核[审核指南](https://developer.apple.com/app-store/review/guidelines/) 2.1、2.5、4.2、5.1。不要承诺后台常驻或精确温度。
- [ ] 为可选上报提供可复现的审核局域网服务器、专用临时配置及指纹。不得交付生产令牌。确保审核员可用后提交。

## Review Notes draft

No login is required. Open the dashboard and wait several seconds for live samples. The antenna button opens optional home telemetry. Import the dedicated review profile on the matching Wi-Fi, verify the fingerprint, save, enable and grant Local Network access. Leaving Wi-Fi or backgrounding pauses reporting. Disable and delete credentials in the same screen. The share button exports a local JSON snapshot without disk statistics or credentials.
