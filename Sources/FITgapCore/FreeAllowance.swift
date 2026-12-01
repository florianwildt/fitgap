import Foundation
import Security

/// Activities a free install may load before the one-time purchase. A slot stays taken once used,
/// so deleting a file frees nothing and loading the same activity again costs nothing.
public struct FreeAllowance: Codable, Equatable, Sendable {
    public static let limit = 10
    public private(set) var keys: Set<ActivityKey>

    public init(keys: Set<ActivityKey> = []) { self.keys = keys }

    public var used: Int { min(keys.count, Self.limit) }
    public var remaining: Int { max(0, Self.limit - keys.count) }

    public func allows(_ key: ActivityKey) -> Bool { keys.contains(key) || keys.count < Self.limit }

    public mutating func use(_ key: ActivityKey) {
        guard allows(key) else { return }
        keys.insert(key)
    }

    /// The pending activities that may load now: those already counted, then the newest ones up to the free slots left.
    public func admissible(_ pending: [ActivityRecord]) -> Set<ActivityKey> {
        var allowed = Set(pending.map(\.key).filter(keys.contains))
        let newest = pending.filter { !keys.contains($0.key) }.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
        for record in newest.prefix(remaining) { allowed.insert(record.key) }
        return allowed
    }
}

/// Keeps the allowance in the Keychain, which also survives deleting and reinstalling the app.
public struct FreeAllowanceStore: Sendable {
    private let service: String
    public init(service: String = "org.fitgap.allowance") { self.service = service }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: "free", kSecAttrSynchronizable as String: false]
    }

    public func read() -> FreeAllowance {
        var query = query
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data,
              let allowance = try? JSONDecoder().decode(FreeAllowance.self, from: data) else { return FreeAllowance() }
        return allowance
    }

    /// Readable after the first unlock, so a sync that continues while the phone is locked can still count.
    public func write(_ allowance: FreeAllowance) {
        guard let data = try? JSONEncoder().encode(allowance) else { return }
        let attrs: [String: Any] = [kSecValueData as String: data,
                                   kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        if SecItemUpdate(query as CFDictionary, attrs as CFDictionary) == errSecItemNotFound {
            var addition = query
            addition.merge(attrs) { _, new in new }
            SecItemAdd(addition as CFDictionary, nil)
        }
    }

    public func remove() { SecItemDelete(query as CFDictionary) }
}
