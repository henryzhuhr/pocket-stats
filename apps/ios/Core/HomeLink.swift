import Foundation
import Network
import Security
import CryptoKit

struct HomeProfile: Codable {
    let address: String
    let port: UInt16
    let gateway: String
    let certificate: Data
    let token: String

    var fingerprint: String {
        SHA256.hash(data: certificate).map { String(format: "%02X", $0) }.joined(separator: ":")
    }
    var endpoint: String { "https://\(address):\(port)/v1/metrics" }
    var destinationID: String {
        let binding = [endpoint, gateway, fingerprint, token].joined(separator: "\n")
        return Data(SHA256.hash(data: Data(binding.utf8))).base64EncodedString()
    }

    static func parse(_ data: Data) throws -> Self {
        guard data.count <= 65536 else { throw CocoaError(.fileReadTooLarge) }
        let profile = try JSONDecoder().decode(Self.self, from: data)
        guard profile.port > 0, profile.address != profile.gateway,
              [profile.address, profile.gateway].allSatisfy({ host in
                  guard let ip = IPv4Address(host), ip.interface == nil, ip.rawValue.map({ String($0) }).joined(separator: ".") == host else { return false }
                  let bytes = Array(ip.rawValue)
                  return bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1]))
                      || (bytes[0] == 192 && bytes[1] == 168)
              }),
              (24...256).contains(profile.token.utf8.count),
              profile.token.utf8.allSatisfy({ (33...126).contains($0) }),
              SecCertificateCreateWithData(nil, profile.certificate as CFData) != nil
        else { throw CocoaError(.fileReadCorruptFile) }
        return profile
    }

    func matches(wifi: Bool, gateways: [String]) -> Bool {
        wifi && gateways.contains(gateway)
    }

    func matches(_ path: NWPath) -> Bool {
        matches(wifi: path.status == .satisfied && path.usesInterfaceType(.wifi)
                && !path.usesInterfaceType(.cellular) && !path.usesInterfaceType(.other),
                gateways: path.gateways.compactMap {
            guard case .hostPort(.ipv4(let ip), _) = $0 else { return nil }
            return ip.rawValue.map { String($0) }.joined(separator: ".")
        })
    }

    func connection() -> NWConnection {
        let tls = NWProtocolTLS.Options()
        let options = tls.securityProtocolOptions
        sec_protocol_options_set_tls_resumption_enabled(options, false)
        sec_protocol_options_set_verify_block(options, { _, peer, done in
            let trust = sec_trust_copy_ref(peer).takeRetainedValue()
            guard let anchor = SecCertificateCreateWithData(nil, certificate as CFData),
                  let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
                  let leaf = chain.first, SecCertificateCopyData(leaf) as Data == certificate,
                  SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, address as CFString)) == errSecSuccess,
                  SecTrustSetNetworkFetchAllowed(trust, false) == errSecSuccess,
                  SecTrustSetAnchorCertificates(trust, [anchor] as CFArray) == errSecSuccess,
                  SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess,
                  SecTrustEvaluateWithError(trust, nil) else { done(false); return }
            done(true)
        }, .global(qos: .utility))
        let params = NWParameters(tls: tls)
        params.requiredInterfaceType = .wifi
        params.acceptLocalOnly = true
        params.preferNoProxies = true
        return NWConnection(host: .ipv4(IPv4Address(address)!), port: NWEndpoint.Port(rawValue: port)!, using: params)
    }
}

struct HomeSchedule {
    var home = false
    var next = Date.distantPast
    mutating func update(_ allowed: Bool) {
        if allowed != home { next = .distantPast }
        home = allowed
    }
    mutating func reserve(at now: Date) -> Bool {
        guard home, now >= next else { return false }
        next = now.addingTimeInterval(120)
        return true
    }
}
