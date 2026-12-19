import Foundation
import Darwin

struct Load {
    let system: Double
    let user: Double
    var total: Double { system + user }
}

struct Processor {
    private var previous: [UInt32]?

    mutating func read() -> Load? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / 4)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let status = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }
        let ticks = info.cpu_ticks
        let current = [ticks.0, ticks.1, ticks.2, ticks.3]
        defer { previous = current }
        guard let previous else { return nil }
        let delta = zip(current, previous).map { Double($0 &- $1) }
        let sum = delta.reduce(0, +)
        guard sum > 0 else { return nil }
        return Load(system: delta[1] / sum, user: (delta[0] + delta[3]) / sum)
    }
}

struct Snapshot: Identifiable {
    let id = Date()
    let cpu: Load?
    let battery: Double?
    let charging: Bool?
    var cores: [Double?] = []
    var traffic: Traffic?
    var full: Bool?
    let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    let activeCores = ProcessInfo.processInfo.activeProcessorCount
    let coreCount = ProcessInfo.processInfo.processorCount
    #if LAB
    let loads = averageLoads()
    #else
    let loads: [Double] = []
    #endif
    let ram = MemoryPages.read()
    let thermal = ProcessInfo.processInfo.thermalState
    let memory = ProcessInfo.processInfo.physicalMemory
    let disk = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
    var capacity: Double? { (disk?[.systemSize] as? NSNumber)?.doubleValue }
    var free: Double? { (disk?[.systemFreeSize] as? NSNumber)?.doubleValue }
    var diskRatio: Double? {
        guard let capacity, capacity > 0, let free else { return nil }
        return 1 - free / capacity
    }

    func export() throws -> Data {
        var readings: [(String, Double?)] = [
            ("cpu.system.ratio", cpu?.system), ("cpu.user.ratio", cpu?.user),
            ("battery.ratio", battery), ("battery.charging", charging.map { $0 ? 1 : 0 }),
            ("cpu.cores", Double(coreCount)), ("cpu.active", Double(activeCores)),
            ("network.download", traffic?.down), ("network.upload", traffic?.up),
            ("battery.full", full.map { $0 ? 1 : 0 }), ("battery.low_power", lowPower ? 1 : 0),
            ("thermal.state", Double(thermal.rawValue)),
            ("memory.physical.bytes", Double(memory))
        ]
        if let ram {
            readings += [
                ("memory.used.bytes", ram.used), ("memory.app.bytes", ram.app),
                ("memory.wired.bytes", ram.wired), ("memory.compressed.bytes", ram.compressed),
                ("memory.active.bytes", ram.active), ("memory.inactive.bytes", ram.inactive),
                ("memory.cache.bytes", ram.cache), ("memory.swapins", Double(ram.swapIn)),
                ("memory.swapouts", Double(ram.swapOut))
            ]
        }
        for (index, ratio) in cores.enumerated() { readings.append(("cpu.core.\(index)", ratio)) }
        for (period, load) in zip([1, 5, 15], loads) { readings.append(("cpu.load.\(period)m", load)) }
        let metrics = readings.compactMap { name, value -> [String: Any]? in
            guard let value else { return nil }
            let point: [String: Any] = ["timeUnixNano": String(Int64(id.timeIntervalSince1970 * 1e9)), "asDouble": value]
            return ["name": "ios." + name, "gauge": ["dataPoints": [point]]]
        }
        let resource = ["attributes": [["key": "service.name", "value": ["stringValue": "PocketStats"]]]]
        let group: [String: Any] = ["resource": resource, "scopeMetrics": [["metrics": metrics]]]
        return try JSONSerialization.data(withJSONObject: ["resourceMetrics": [group]], options: .prettyPrinted)
    }
}
