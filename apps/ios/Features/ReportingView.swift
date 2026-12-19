import SwiftUI
import UniformTypeIdentifiers

private struct Recipient: View {
    let profile: HomeProfile
    var body: some View {
        Section("接收方") {
            Text(profile.endpoint).textSelection(.enabled)
            LabeledContent("家庭网关", value: profile.gateway)
            Text("证书指纹 · SHA-256").font(.caption)
            Text(profile.fingerprint).font(.caption.monospaced()).textSelection(.enabled)
        }
    }
}

struct ReportingView: View {
    @ObservedObject var reporter: Reporting
    @State private var importing = false
    @State private var pending: HomeProfile?
    @State private var confirming = false
    @State private var removing = false
    @State private var failure: String?

    var body: some View {
        Form {
            Section {
                Button("导入家庭配置 JSON") { importing = true }
                if let profile = reporter.profile {
                    LabeledContent("接收地址", value: "\(profile.address):\(profile.port)")
                    LabeledContent("家庭网关", value: profile.gateway)
                    Toggle("启用上报", isOn: Binding(get: { reporter.enabled }, set: { value in
                        if value { confirming = true } else { reporter.stop() }
                    }))
                }
                Text(reporter.status).font(.footnote)
                if let last = reporter.last { LabeledContent("最近成功", value: last.formatted()) }
            } header: { Text("OpenTelemetry · 仅家庭 Wi-Fi") }
            footer: { Text("可选功能。请向自托管服务器管理员获取专属配置。首次连接时需允许本地网络访问。仅前台上报，离家暂停，返回后自动恢复，不补传。") }
            NavigationLink("隐私政策与数据使用") { PrivacyView() }
            Button("删除本机配置和令牌", role: .destructive) { removing = true }
        }
        .navigationTitle("数据上报")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do { pending = try reporter.preview(result.get()) }
            catch CocoaError.userCancelled { return }
            catch { failure = "请检查文件格式、家庭地址、令牌及证书。文件不得超过 64 KiB。" }
        }
        .sheet(isPresented: Binding(get: { pending != nil || confirming }, set: { if !$0 { dismissReview() } })) {
            if let profile = pending ?? reporter.profile {
                NavigationStack {
                    Form {
                        Recipient(profile: profile)
                        if pending != nil {
                            Text("请通过可信渠道核对证书指纹。保存将替换原配置并关闭上报。令牌存入本机钥匙串，请妥善删除原始明文文件。")
                            Button("信任并保存配置") {
                                do { try reporter.install(profile) }
                                catch { failure = "无法保存配置。上报已停止。" }
                                dismissReview()
                            }
                        } else {
                            Text("允许向此服务器发送当前时间、CPU 与逐核负载、核心数、内存及换页、网络速率、电池和系统热状态。使用设备令牌认证，管理员可以关联设备和保存历史。")
                            Text("连接家庭 Wi-Fi 时每 120 秒发送一次，仅在前台运行。关闭开关可撤回授权。磁盘读数不会发送。")
                            NavigationLink("隐私政策") { PrivacyView() }
                            Button("同意并启用") { reporter.authorize(); dismissReview() }
                        }
                    }
                    .navigationTitle(pending == nil ? "授权上报" : "核对配置")
                    .toolbar { Button("取消") { dismissReview() } }
                }
            }
        }
        .confirmationDialog("删除本机配置？", isPresented: $removing, titleVisibility: .visible) {
            Button("停止并删除", role: .destructive) {
                do { try reporter.forget() }
                catch { failure = "上报已停止，但钥匙串删除失败，请解锁后重试。" }
            }
        } message: {
            Text("不删除原始文件和服务器历史。请联系管理员撤销令牌、删除历史数据。")
        }
        .alert("操作未完成", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("好") { failure = nil }
        } message: { Text(failure ?? "") }
    }

    private func dismissReview() {
        pending = nil
        confirming = false
    }
}
