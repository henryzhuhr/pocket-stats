// Run with the host Swift compiler. No network or real credentials required.
import Foundation

let start = Date()
var schedule = HomeSchedule()
for (offset, home, expected) in [(0, false, false), (1, true, true), (30, true, false),
                                 (121, true, true), (140, false, false), (150, true, true)] {
    schedule.update(home)
    precondition(schedule.reserve(at: start.addingTimeInterval(Double(offset))) == expected)
}
let profile = HomeProfile(address: "10.0.0.2", port: 4318, gateway: "10.0.0.1", certificate: Data(), token: "")
precondition(profile.matches(wifi: true, gateways: ["10.0.0.1"]))
precondition(!profile.matches(wifi: false, gateways: ["10.0.0.1"]))
precondition(!profile.matches(wifi: true, gateways: ["10.1.0.1"]))
precondition(!profile.matches(wifi: true, gateways: []))
let invalid = try JSONEncoder().encode(profile)
precondition((try? HomeProfile.parse(invalid)) == nil)
let snapshot = Snapshot(cpu: Load(system: 0.2, user: 0.3), battery: nil, charging: nil)
let payload = try JSONSerialization.jsonObject(with: snapshot.export()) as! [String: Any]
let resource = (payload["resourceMetrics"] as! [[String: Any]])[0]
let scope = (resource["scopeMetrics"] as! [[String: Any]])[0]
let names = (scope["metrics"] as! [[String: Any]]).map { $0["name"] as! String }
precondition(Set(["ios.cpu.system.ratio", "ios.cpu.user.ratio", "ios.thermal.state",
                  "ios.cpu.cores", "ios.cpu.active", "ios.memory.physical.bytes"]).isSubset(of: names))
precondition(!names.contains { $0.hasPrefix("ios.disk") || $0.hasPrefix("ios.network") || $0 == "ios.battery.ratio" })
let pages = MemoryPages(active: 100, inactive: 50, wired: 20, compressed: 30,
                        speculative: 5, purgeable: 15, external: 10, swapIn: 0, swapOut: 0)
precondition(pages.app == 130 && pages.used == 180 && pages.cache == 25)
var traffic = TrafficReader()
let now = ContinuousClock.now
let first = ["en0": TrafficReader.Bytes(down: 200, up: 100)]
let next = ["en0": TrafficReader.Bytes(down: 500, up: 180)]
precondition(traffic.sample(first, now: now) == nil)
let delta = traffic.sample(next, now: now.advanced(by: .seconds(2)))
precondition(delta?.down == 150 && delta?.up == 40)
precondition(traffic.sample(first, now: now.advanced(by: .seconds(4))) == nil)
precondition(traffic.sample([:], now: now.advanced(by: .seconds(6))) == nil)
print("Home network, schedule, recovery and metric checks passed")
precondition((try? HomeProfile.parse(Data(repeating: 32, count: 65537))) == nil)
let other = HomeProfile(address: profile.address, port: profile.port, gateway: profile.gateway,
                        certificate: profile.certificate, token: "different")
precondition(profile.destinationID != other.destinationID)
precondition(!names.contains { $0.contains("storage") || $0.contains("load.") })
