import SwiftUI
import Darwin

enum Edition {
    static let title = "Pocket Stats Lab"

    static func diagnostics(_ sample: Snapshot) -> some View {
        NavigationLink("Lab · 查看原始指标") {
            ScrollView {
                Text((try? String(decoding: sample.export(), as: UTF8.self)) ?? "无法读取")
                    .font(.caption.monospaced()).textSelection(.enabled).padding()
            }.navigationTitle("OTLP · 快照")
        }
    }
}

func averageLoads() -> [Double] {
    var load = loadavg()
    var size = MemoryLayout.size(ofValue: load)
    guard sysctlbyname("vm.loadavg", &load, &size, nil, 0) == 0,
          size == MemoryLayout.size(ofValue: load), load.fscale > 0 else { return [] }
    return [load.ldavg.0, load.ldavg.1, load.ldavg.2].map { Double($0) / Double(load.fscale) }
}
