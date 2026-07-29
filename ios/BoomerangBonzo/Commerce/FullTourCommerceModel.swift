import Foundation

enum FullTourProduct {
    static let fullTourID =
        "com.nomadsustaintech.boomerangbonzo.fulltour"
}

enum FullTourAccessPolicy {
    static let freeLevelRange = 1...12
    static let campaignLevelRange = 1...54
    static let freeChapterRange = 1...2
    static let campaignChapterRange = 1...9

    static func canAccessCampaignLevel(
        _ levelID: Int,
        hasFullTour: Bool
    ) -> Bool {
        guard campaignLevelRange.contains(levelID) else { return false }
        return hasFullTour || freeLevelRange.contains(levelID)
    }

    static func canAccessChapter(
        _ chapter: Int,
        hasFullTour: Bool
    ) -> Bool {
        guard campaignChapterRange.contains(chapter) else { return false }
        return hasFullTour || freeChapterRange.contains(chapter)
    }

    static func canAccessStunt(
        chapter: Int,
        hasFullTour: Bool
    ) -> Bool {
        canAccessChapter(chapter, hasFullTour: hasFullTour)
    }

    static func canAccessBoomerang(
        unlockChapter: Int,
        hasFullTour: Bool
    ) -> Bool {
        guard (0...campaignChapterRange.upperBound).contains(
            unlockChapter
        ) else {
            return false
        }
        return unlockChapter == 0 || hasFullTour
    }

    static func canAccessSouvenir(
        chapter: Int,
        hasFullTour: Bool
    ) -> Bool {
        canAccessChapter(chapter, hasFullTour: hasFullTour)
    }

    static func canAccessEndgame(hasFullTour: Bool) -> Bool {
        hasFullTour
    }
}

struct FullTourEntitlementCacheRecord: Codable, Equatable, Sendable {
    static let schemaVersion = 1

    let version: Int
    let productID: String
    let originalTransactionID: UInt64
    let verifiedAt: Date

    init(
        version: Int = FullTourEntitlementCacheRecord.schemaVersion,
        productID: String = FullTourProduct.fullTourID,
        originalTransactionID: UInt64,
        verifiedAt: Date
    ) {
        self.version = version
        self.productID = productID
        self.originalTransactionID = originalTransactionID
        self.verifiedAt = verifiedAt
    }

    var isCurrentSchemaAndProduct: Bool {
        version == Self.schemaVersion
            && productID == FullTourProduct.fullTourID
            && originalTransactionID > 0
    }
}

enum FullTourEntitlementCacheCodec {
    static func encode(
        _ record: FullTourEntitlementCacheRecord
    ) throws -> Data {
        try JSONEncoder().encode(record)
    }

    static func decode(
        _ data: Data
    ) -> FullTourEntitlementCacheRecord? {
        guard
            let record = try? JSONDecoder().decode(
                FullTourEntitlementCacheRecord.self,
                from: data
            ),
            record.isCurrentSchemaAndProduct
        else {
            return nil
        }
        return record
    }
}

struct FullTourTransactionSnapshot: Equatable, Sendable {
    let productID: String
    let originalTransactionID: UInt64
    let purchaseDate: Date
    let revocationDate: Date?

    var grantsFullTour: Bool {
        productID == FullTourProduct.fullTourID
            && originalTransactionID > 0
            && revocationDate == nil
    }
}

enum FullTourEntitlementResolution: Equatable, Sendable {
    case locked
    case cached(FullTourEntitlementCacheRecord)
    case verified(FullTourEntitlementCacheRecord)
}

enum FullTourEntitlementResolver {
    static func resolve(
        verifiedTransactions: [FullTourTransactionSnapshot],
        cachedRecord: FullTourEntitlementCacheRecord?,
        verifiedAt: Date
    ) -> FullTourEntitlementResolution {
        let matchingTransactions = verifiedTransactions.filter {
            $0.productID == FullTourProduct.fullTourID
                && $0.originalTransactionID > 0
        }

        guard
            let latest = matchingTransactions.max(
                by: { left, right in
                    if left.purchaseDate == right.purchaseDate {
                        return left.revocationDate == nil
                            && right.revocationDate != nil
                    }
                    return left.purchaseDate < right.purchaseDate
                }
            )
        else {
            if let cachedRecord, cachedRecord.isCurrentSchemaAndProduct {
                return .cached(cachedRecord)
            }
            return .locked
        }

        guard latest.grantsFullTour else {
            return .locked
        }

        return .verified(
            FullTourEntitlementCacheRecord(
                originalTransactionID: latest.originalTransactionID,
                verifiedAt: verifiedAt
            )
        )
    }
}

enum FullTourPurchaseOperation: Equatable, Sendable {
    case loadProduct
    case purchase
    case restore
}

enum FullTourPurchaseIssue: Error, Equatable, Sendable {
    case productUnavailable
    case networkUnavailable
    case purchaseNotAllowed
    case storefrontUnavailable
    case verificationFailed
    case purchaseFailed
    case restoreFailed
    case nothingToRestore
    case offlineCacheUnavailable

    static func mapped(
        from operation: FullTourPurchaseOperation
    ) -> FullTourPurchaseIssue {
        switch operation {
        case .loadProduct:
            .productUnavailable
        case .purchase:
            .purchaseFailed
        case .restore:
            .restoreFailed
        }
    }

    var message: String {
        switch self {
        case .productUnavailable:
            "完整巡迴目前無法購買。可先繼續玩前 12 關，稍後再試。"
        case .networkUnavailable:
            "目前連不上 App Store。確認網路後再試；現有進度不受影響。"
        case .purchaseNotAllowed:
            "這台 iPhone 目前不允許 App 內購買。請檢查「螢幕使用時間」的購買限制後再試。"
        case .storefrontUnavailable:
            "完整巡迴目前未在這個 App Store 地區販售。可先繼續玩前 12 關。"
        case .verificationFailed:
            "App Store 無法驗證這筆交易。未驗證前不會解鎖內容。"
        case .purchaseFailed:
            "購買沒有完成。請稍後再試；未完成的交易不會解鎖。"
        case .restoreFailed:
            "目前無法恢復購買。請稍後再試；現有進度不受影響。"
        case .nothingToRestore:
            "這個 Apple 帳號目前沒有可恢復的完整巡迴購買。"
        case .offlineCacheUnavailable:
            "已完成解鎖，但本機憑證暫時無法保存。連線時仍會向 App Store 核對。"
        }
    }
}

enum FullTourEntitlementState: Equatable, Sendable {
    case locked
    case cached
    case verified

    var grantsAccess: Bool {
        self != .locked
    }
}

enum FullTourPurchasePhase: Equatable, Sendable {
    case idle
    case loadingProduct
    case ready
    case purchasing
    case pending
    case purchased
    case restoring
    case restored
    case cancelled
    case failed(FullTourPurchaseIssue)

    var isBusy: Bool {
        switch self {
        case .loadingProduct, .purchasing, .restoring:
            true
        default:
            false
        }
    }
}
