import Foundation
import Darwin

struct MemoryPages {
    let active, inactive, wired, compressed, speculative, purgeable, external: Double
    let swapIn, swapOut: UInt64
    var cache: Double { purgeable + external }
    var app: Double { active + inactive + speculative - cache }
    var used: Double { app + wired + compressed }

    static func read() -> Self? {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var vm = vm_statistics64()
        let capacity = UInt32(MemoryLayout.size(ofValue: vm) / MemoryLayout<integer_t>.stride)
        var count = capacity
        let result = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(capacity)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS, Int(count) * 4 >= MemoryLayout<vm_statistics64>.offset(of: \.swapped_count)! else { return nil }
        func bytes(_ pages: UInt32) -> Double { Double(pages) * Double(vm_page_size) }
        let sample = Self(active: bytes(vm.active_count), inactive: bytes(vm.inactive_count),
                          wired: bytes(vm.wire_count), compressed: bytes(vm.compressor_page_count),
                          speculative: bytes(vm.speculative_count), purgeable: bytes(vm.purgeable_count),
                          external: bytes(vm.external_page_count), swapIn: vm.swapins, swapOut: vm.swapouts)
        guard sample.app >= 0, sample.used > 0, sample.used <= Double(ProcessInfo.processInfo.physicalMemory)
        else { return nil }
        return sample
    }
}

struct CoreReader {
    private var previous: [UInt32] = []

    mutating func read() -> [Double?] {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var data: processor_info_array_t?
        var cores: natural_t = 0
        var count: mach_msg_type_number_t = 0
        guard host_processor_info(host, PROCESSOR_CPU_LOAD_INFO, &cores, &data, &count) == KERN_SUCCESS,
              let data else { return [] }
        defer { vm_deallocate(mach_task_self_, vm_address_t(bitPattern: data), vm_size_t(count) * 4) }
        guard count == cores * UInt32(CPU_STATE_MAX), cores <= 64 else { return [] }
        let current = UnsafeBufferPointer(start: data, count: Int(count)).map(UInt32.init(bitPattern:))
        defer { previous = current }
        guard previous.count == current.count else { return [] }
        return (0..<Int(cores)).map { index in
            let base = index * Int(CPU_STATE_MAX)
            func delta(_ field: Int32) -> Double {
                let offset = base + Int(field)
                return Double(current[offset] &- previous[offset])
            }
            let busy = delta(CPU_STATE_USER) + delta(CPU_STATE_SYSTEM) + delta(CPU_STATE_NICE)
            let total = busy + delta(CPU_STATE_IDLE)
            return total > 0 ? busy / total : nil
        }
    }
}

struct Traffic {
    let down, up: Double
}

struct TrafficReader {
    struct Bytes {
        let down, up: UInt32
    }
    private var last: [String: Bytes] = [:]
    private var clock = ContinuousClock.now

    mutating func read() -> Traffic? {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { last = [:]; return nil }
        defer { freeifaddrs(first) }
        var counters = [String: Bytes]()
        for cursor in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let item = cursor.pointee
            guard item.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
                  item.ifa_flags & UInt32(IFF_UP) != 0, let raw = item.ifa_data else { continue }
            let name = String(cString: item.ifa_name)
            guard name == "en0" || name.hasPrefix("pdp_ip") else { continue }
            let info = raw.loadUnaligned(as: if_data.self)
            counters[name] = Bytes(down: info.ifi_ibytes, up: info.ifi_obytes)
        }
        return sample(counters, now: .now)
    }

    mutating func sample(_ counters: [String: Bytes], now: ContinuousClock.Instant) -> Traffic? {
        defer { last = counters; clock = now }
        let elapsed = clock.duration(to: now).components
        let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
        guard seconds > 0, !counters.isEmpty, last.keys == counters.keys else { return nil }
        var down = 0.0, up = 0.0
        for (key, value) in counters {
            guard let old = last[key], value.down >= old.down, value.up >= old.up else { return nil }
            down += Double(value.down - old.down)
            up += Double(value.up - old.up)
        }
        return Traffic(down: down / seconds, up: up / seconds)
    }
}
