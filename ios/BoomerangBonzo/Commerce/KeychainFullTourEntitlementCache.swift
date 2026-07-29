import Foundation
import Security

protocol FullTourEntitlementCaching: Sendable {
    func load() throws -> FullTourEntitlementCacheRecord?
    func save(_ record: FullTourEntitlementCacheRecord) throws
    func remove() throws
}

enum FullTourKeychainError: Error, Equatable, Sendable {
    case unexpectedStatus(OSStatus)
}

struct KeychainFullTourEntitlementCache: FullTourEntitlementCaching {
    private let service: String
    private let account: String

    init(
        service: String =
            "com.nomadsustaintech.BoomerangBonzo.entitlements",
        account: String = "full-tour-v1"
    ) {
        self.service = service
        self.account = account
    }

    func load() throws -> FullTourEntitlementCacheRecord? {
        var query = baseQuery
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(
            query as CFDictionary,
            &item
        )

        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw FullTourKeychainError.unexpectedStatus(status)
        }
        guard
            let data = item as? Data,
            let record = FullTourEntitlementCacheCodec.decode(data)
        else {
            try? remove()
            return nil
        }
        return record
    }

    func save(_ record: FullTourEntitlementCacheRecord) throws {
        guard record.isCurrentSchemaAndProduct else {
            throw FullTourKeychainError.unexpectedStatus(errSecParam)
        }
        let encoded = try FullTourEntitlementCacheCodec.encode(record)

        var attributes: [String: Any] = [
            kSecValueData as String: encoded,
            kSecAttrAccessible as String:
                kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]

        let updateStatus = SecItemUpdate(
            baseQuery as CFDictionary,
            attributes as CFDictionary
        )
        if updateStatus == errSecSuccess {
            return
        }
        guard updateStatus == errSecItemNotFound else {
            throw FullTourKeychainError.unexpectedStatus(updateStatus)
        }

        attributes.merge(baseQuery) { current, _ in current }
        let addStatus = SecItemAdd(
            attributes as CFDictionary,
            nil
        )
        guard addStatus == errSecSuccess else {
            throw FullTourKeychainError.unexpectedStatus(addStatus)
        }
    }

    func remove() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw FullTourKeychainError.unexpectedStatus(status)
        }
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: kCFBooleanFalse as Any,
        ]
    }
}
