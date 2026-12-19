import SwiftUI
import Network
import Security

private enum Vault {
    static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "PocketStats.Home",
        kSecAttrAccount as String: "reporting"
    ]
    static func read() -> HomeProfile? {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? HomeProfile.parse(data)
    }
    static func delete() throws {
        let result = SecItemDelete(query as CFDictionary)
        guard result == errSecSuccess || result == errSecItemNotFound else {
            throw CocoaError(.fileWriteUnknown)
        }
    }
    static func save(_ data: Data) throws {
        let attributes: [String: Any] = [kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        var result = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if result == errSecItemNotFound {
            result = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil)
        }
        guard result == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }
}

@MainActor
final class Reporting: ObservableObject {
    @Published private(set) var profile = Vault.read()
    @Published private(set) var status = "未启用"
    @Published private(set) var last: Date?
    @Published private(set) var enabled = false
    private let consentKey = "homeConsent.v2"

    func authorize() {
        guard let profile else { return }
        UserDefaults.standard.set(profile.destinationID, forKey: consentKey)
        enabled = true
        refresh()
    }

    func stop() {
        UserDefaults.standard.removeObject(forKey: consentKey)
        enabled = false
        refresh()
    }

    func forget() throws {
        stop()
        try Vault.delete()
        profile = nil
        last = nil
    }

    private let monitor = NWPathMonitor()
    private var foreground = false
    private var schedule = HomeSchedule()
    private var active: NWConnection?

    init() {
        UserDefaults.standard.removeObject(forKey: "homeEnabled")
        if let profile {
            enabled = UserDefaults.standard.string(forKey: consentKey) == profile.destinationID
        }
        monitor.pathUpdateHandler = { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        monitor.start(queue: .main)
    }
    deinit { monitor.cancel(); active?.cancel() }

    func preview(_ url: URL) throws -> HomeProfile {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        return try HomeProfile.parse(file.read(upToCount: 65537) ?? Data())
    }

    func install(_ config: HomeProfile) throws {
        stop()
        try Vault.save(JSONEncoder().encode(config))
        profile = config
        last = nil
    }

    func setForeground(_ value: Bool) {
        foreground = value
        refresh()
    }

    private var allowed: Bool {
        enabled && foreground && profile?.matches(monitor.currentPath) == true
    }

    private func refresh() {
        let wasHome = schedule.home
        schedule.update(allowed)
        if !schedule.home {
            active?.cancel()
            active = nil
            status = !enabled ? "未启用" : !foreground ? "后台暂停" : "已暂停 · 等待家庭 Wi-Fi"
        } else if !wasHome { status = "等待本机采样" }
    }

    func submit(_ sample: Snapshot) {
        refresh()
        guard let profile, active == nil, schedule.reserve(at: Date()) else { return }
        let connection = profile.connection()
        active = connection
        status = "正在验证家庭证书"
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            Task { @MainActor in
                guard let self, let connection, self.active === connection else { return }
                switch state {
                case .ready:
                    guard self.allowed, let body = try? sample.export() else { self.finish(connection); return }
                    self.status = "正在上报"
                    let headers = ["POST /v1/metrics HTTP/1.1", "Host: \(profile.address):\(profile.port)",
                                   "Authorization: Bearer \(profile.token)", "Content-Type: application/json",
                                   "Content-Length: \(body.count)", "Connection: close", "", ""]
                    let packet = Data(headers.joined(separator: "\r\n").utf8) + body
                    connection.send(content: packet, completion: .contentProcessed { [weak self, weak connection] error in
                        Task { @MainActor in
                            guard let self, let connection, self.active === connection else { return }
                            if error != nil { self.finish(connection); return }
                            self.response(connection)
                        }
                    })
                case .failed, .cancelled: self.finish(connection)
                default: break
                }
            }
        }
        connection.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self, weak connection] in
            if let connection { self?.finish(connection) }
        }
    }

    private func response(_ connection: NWConnection) {
        // Read just the fixed HTTP/1.x status prefix. Never follow redirects.
        connection.receive(minimumIncompleteLength: 13, maximumLength: 512) { [weak self, weak connection] data, _, _, _ in
            Task { @MainActor in
                guard let self, let connection else { return }
                let line = String(decoding: data ?? Data(), as: UTF8.self)
                let success = line.hasPrefix("HTTP/1.0 200 ") || line.hasPrefix("HTTP/1.1 200 ")
                self.finish(connection, success: success)
            }
        }
    }

    private func finish(_ connection: NWConnection, success: Bool = false) {
        guard active === connection else { return }
        active = nil
        connection.cancel()
        if success { last = Date() }
        status = success ? "已连接 · 每 120 秒上报" : "未连接 · 请检查本地网络权限、证书和令牌"
    }
}
