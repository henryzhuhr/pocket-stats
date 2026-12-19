import SwiftUI
import Charts
import UniformTypeIdentifiers

struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let content = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = content
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct Dashboard: View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var reporter = Reporting()
    @State private var samples: [Snapshot] = []
    @State private var file: ExportFile?
    @State private var confirmExport = false
    @State private var exporting = false
    @State private var failed = false
    private let blue = Color(red: 0.26, green: 0.64, blue: 1)

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 16) {
                        if let sample = samples.last {
                            HStack {
                                Label("本机采样", systemImage: "waveform.path.ecg").foregroundStyle(.mint)
                                Spacer()
                                Text(sample.id, style: .time)
                            }.font(.subheadline)
                            if geometry.size.width >= 760 {
                                HStack(alignment: .top, spacing: 16) {
                                    VStack(spacing: 16) {
                                        processor(sample)
                                        networkPanel(sample)
                                    }.frame(maxWidth: .infinity)
                                    VStack(spacing: 16) {
                                        memoryPanel(sample)
                                        details(sample)
                                    }.frame(maxWidth: .infinity)
                                }
                            } else {
                                processor(sample)
                                memoryPanel(sample)
                                networkPanel(sample)
                                details(sample)
                            }
                            #if targetEnvironment(simulator)
                            Text("模拟器环境 · 读数可能来自 Mac，电池可能不可用")
                            #endif
                            Text(reporter.enabled ? reporter.status : "前台每 2 秒采样 · 仅本地运行")
                            NavigationLink("隐私政策与数据使用") { PrivacyView() }
                            Edition.diagnostics(sample)
                        }
                    }.font(.footnote).foregroundStyle(.secondary).padding().frame(maxWidth: 1120).frame(maxWidth: .infinity)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(Edition.title)
            .toolbar {
                NavigationLink { ReportingView(reporter: reporter) } label: { Label("数据上报", systemImage: "antenna.radiowaves.left.and.right") }
                Button { confirmExport = true } label: { Label("导出 OTLP 快照", systemImage: "square.and.arrow.up") }
                .disabled(samples.isEmpty)
            }
            .confirmationDialog("导出当前读数？", isPresented: $confirmExport, titleVisibility: .visible) {
                Button("保存 JSON") {
                    guard let latest = samples.last else { return }
                    do {
                        file = ExportFile(try latest.export())
                        exporting = true
                    } catch { failed = true }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("明文文件包含采样时间、CPU、内存、网络速率、电池和热状态，不含磁盘、地址或令牌。保存到云盘可能触发同步。")
            }
            .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "ios-metrics") {
                if case .failure = $0 { failed = true }
            }
            .alert("无法导出快照", isPresented: $failed) { Button("好") {} }
        }
        .onChange(of: phase, initial: true) { _, value in reporter.setForeground(value == .active) }
        .task(id: phase) {
            guard phase == .active else { return }
            let device = UIDevice.current
            device.isBatteryMonitoringEnabled = true
            defer { device.isBatteryMonitoringEnabled = false }
            var processor = Processor()
            var cores = CoreReader()
            var network = TrafficReader()
            samples.removeAll()
            while !Task.isCancelled {
                let level = device.batteryLevel
                let state = device.batteryState
                let sample = Snapshot(cpu: processor.read(), battery: level < 0 ? nil : Double(level),
                                      charging: state == .unknown ? nil : state == .charging,
                                      cores: cores.read(), traffic: network.read(),
                                      full: state == .unknown ? nil : state == .full)
                samples.append(sample)
                if samples.count >= 2 { reporter.submit(sample) }
                if samples.count > 60 { samples.removeFirst() }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func percent(_ ratio: Double?) -> String {
        ratio?.formatted(.percent.precision(.fractionLength(0))) ?? "—"
    }

    func processor(_ s: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("处理器", systemImage: "cpu").font(.headline).foregroundStyle(.primary)
            HStack(spacing: 24) {
                ZStack {
                    Circle().stroke(.quaternary, lineWidth: 14)
                    if let load = s.cpu {
                        Circle().trim(from: 0, to: load.total).stroke(blue, lineWidth: 14).rotationEffect(.degrees(-90))
                        Circle().trim(from: 0, to: load.system).stroke(.red, lineWidth: 14).rotationEffect(.degrees(-90))
                    }
                    Text(percent(s.cpu?.total)).font(.title.bold()).foregroundStyle(.primary).minimumScaleFactor(0.5)
                }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 160).padding(8)
                VStack(spacing: 12) {
                    ForEach(["系统", "用户", "空闲"], id: \.self) { name in
                        let value = s.cpu.map { name == "系统" ? $0.system : name == "用户" ? $0.user : 1 - $0.total }
                        HStack {
                            Circle().fill(name == "系统" ? Color.red : name == "用户" ? blue : .gray).frame(width: 8, height: 8)
                            Text(name)
                            Spacer()
                            Text(percent(value)).bold().foregroundStyle(.primary)
                        }
                    }
                }.frame(minWidth: 110)
            }
            Text("CPU 负载 · 最近 \(Int(s.id.timeIntervalSince(samples.first?.id ?? s.id))) 秒")
            Chart(samples) { item in
                if let cpu = item.cpu {
                    AreaMark(x: .value("时间", item.id), y: .value("负载", cpu.total))
                        .foregroundStyle(LinearGradient(colors: [blue.opacity(0.5), blue.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("时间", item.id), y: .value("负载", cpu.total)).foregroundStyle(blue)
                }
            }.chartXScale(domain: min(samples.first?.id ?? s.id, s.id.addingTimeInterval(-6))...s.id)
                .chartYScale(domain: 0...1).chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 84)
            if !s.cores.isEmpty {
                Text("各核心使用率")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 58))], spacing: 12) {
                    ForEach(s.cores.indices, id: \.self) { i in
                        VStack(spacing: 4) {
                            ProgressView(value: s.cores[i] ?? 0).tint(.cyan)
                            Text("#\(i + 1)  " + percent(s.cores[i])).font(.caption2.monospacedDigit())
                        }
                    }
                }
            }
            if s.loads.count == 3 {
                Divider()
                Text("平均负载")
                HStack {
                    ForEach(0..<3, id: \.self) { i in
                        VStack {
                            Text("\([1, 5, 15][i]) 分钟")
                            Text(s.loads[i], format: .number.precision(.fractionLength(2)))
                                .font(.headline.monospacedDigit()).foregroundStyle(.primary)
                        }.frame(maxWidth: .infinity)
                    }
                }
            }
            LabeledContent("活跃核心 / 总核心", value: "\(s.activeCores) / \(s.coreCount)")
        }.padding(20).background(.background, in: RoundedRectangle(cornerRadius: 22))
    }

    func bytes(_ n: Double) -> String { Int64(n).formatted(.byteCount(style: .memory)) }

    func memoryPanel(_ s: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("内存", systemImage: "memorychip").font(.headline)
            LabeledContent("物理内存", value: bytes(Double(s.memory)))
            if let ram = s.ram {
                let total = Double(s.memory)
                LabeledContent("已用（估算）", value: bytes(ram.used) + " · " + percent(ram.used / total))
                GeometryReader { proxy in
                    HStack(spacing: 0) {
                        blue.frame(width: proxy.size.width * ram.app / total)
                        Color.orange.frame(width: proxy.size.width * ram.wired / total)
                        Color.pink.frame(width: proxy.size.width * ram.compressed / total)
                        Color.gray.opacity(0.2)
                    }.clipShape(Capsule())
                }.frame(height: 10)
                LabeledContent("App 内存", value: bytes(ram.app)).foregroundStyle(blue)
                LabeledContent("固定内存", value: bytes(ram.wired)).foregroundStyle(.orange)
                LabeledContent("压缩内存", value: bytes(ram.compressed)).foregroundStyle(.pink)
                LabeledContent("可用", value: bytes(total - ram.used))
                DisclosureGroup("更多读数") {
                    LabeledContent("活跃", value: bytes(ram.active))
                    LabeledContent("非活跃", value: bytes(ram.inactive))
                    LabeledContent("缓存", value: bytes(ram.cache))
                    LabeledContent("换入 / 换出（页）", value: "\(ram.swapIn) / \(ram.swapOut)")
                }
            } else { Text("系统暂未提供内存分项").foregroundStyle(.secondary) }
        }.font(.subheadline).foregroundStyle(.primary).padding(20).background(.background, in: RoundedRectangle(cornerRadius: 22))
    }

    func networkPanel(_ s: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("网络", systemImage: "network").font(.headline)
            LabeledContent("↓ 下载", value: s.traffic.map { bytes($0.down) + "/s" } ?? "—").foregroundStyle(blue)
            LabeledContent("↑ 上传", value: s.traffic.map { bytes($0.up) + "/s" } ?? "—").foregroundStyle(.purple)
            Text("Wi-Fi 与蜂窝接口合计").font(.caption).foregroundStyle(.secondary)
        }.font(.subheadline).foregroundStyle(.primary).padding(20).background(.background, in: RoundedRectangle(cornerRadius: 22))
    }

    func details(_ s: Snapshot) -> some View {
        VStack(spacing: 15) {
            Label("电池与热状态", systemImage: "battery.75percent").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            LabeledContent("低电量模式", value: s.lowPower ? "开启" : "关闭")
            LabeledContent("电池电量", value: percent(s.battery))
            LabeledContent("充电状态", value: s.full == true ? "已充满" : s.charging.map { $0 ? "充电中" : "未充电" } ?? "不可用")
            LabeledContent("热状态", value: [.nominal:"正常", .fair:"轻微发热", .serious:"较热", .critical:"严重发热"][s.thermal] ?? "未知")
            Divider()
            Label("磁盘 · 仅本机", systemImage: "internaldrive").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            LabeledContent("磁盘已用", value: percent(s.diskRatio))
            if let ratio = s.diskRatio { ProgressView(value: ratio).tint(.orange) }
            LabeledContent("可用空间", value: s.free.map { Int64($0).formatted(.byteCount(style: .file)) } ?? "—")
            LabeledContent("总容量", value: s.capacity.map { Int64($0).formatted(.byteCount(style: .file)) } ?? "—")
        }.font(.subheadline).foregroundStyle(.primary).padding(20).background(.background, in: RoundedRectangle(cornerRadius: 22))
    }
}
