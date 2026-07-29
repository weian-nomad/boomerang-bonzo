import Foundation
import StoreKit
import StoreKitTest
import XCTest
@testable import BoomerangBonzo

final class FullTourCommerceTests: XCTestCase {
    func testFreeCampaignStopsAfterLevelTwelve() {
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessCampaignLevel(
                1,
                hasFullTour: false
            )
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessCampaignLevel(
                12,
                hasFullTour: false
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessCampaignLevel(
                13,
                hasFullTour: false
            )
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessCampaignLevel(
                54,
                hasFullTour: true
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessCampaignLevel(
                55,
                hasFullTour: true
            )
        )
    }

    func testPaidContentGatesMatchTheTwoFreeChapters() {
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessStunt(
                chapter: 2,
                hasFullTour: false
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessStunt(
                chapter: 3,
                hasFullTour: false
            )
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessStunt(
                chapter: 3,
                hasFullTour: true
            )
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessBoomerang(
                unlockChapter: 0,
                hasFullTour: false
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessBoomerang(
                unlockChapter: 3,
                hasFullTour: false
            )
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessBoomerang(
                unlockChapter: 6,
                hasFullTour: true
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessBoomerang(
                unlockChapter: -1,
                hasFullTour: true
            )
        )
        XCTAssertFalse(
            FullTourAccessPolicy.canAccessEndgame(hasFullTour: false)
        )
        XCTAssertTrue(
            FullTourAccessPolicy.canAccessEndgame(hasFullTour: true)
        )
    }

    func testCacheCodecRoundTripsOnlyTheExpectedProductAndSchema() throws {
        let date = Date(timeIntervalSince1970: 1_752_200_000)
        let record = FullTourEntitlementCacheRecord(
            originalTransactionID: 987_654_321,
            verifiedAt: date
        )

        let data = try FullTourEntitlementCacheCodec.encode(record)

        XCTAssertEqual(
            FullTourEntitlementCacheCodec.decode(data),
            record
        )

        let wrongProduct = FullTourEntitlementCacheRecord(
            productID: "example.other.product",
            originalTransactionID: 987_654_321,
            verifiedAt: date
        )
        XCTAssertNil(
            FullTourEntitlementCacheCodec.decode(
                try FullTourEntitlementCacheCodec.encode(wrongProduct)
            )
        )

        let futureSchema = FullTourEntitlementCacheRecord(
            version: FullTourEntitlementCacheRecord.schemaVersion + 1,
            originalTransactionID: 987_654_321,
            verifiedAt: date
        )
        XCTAssertNil(
            FullTourEntitlementCacheCodec.decode(
                try FullTourEntitlementCacheCodec.encode(futureSchema)
            )
        )
        XCTAssertNil(
            FullTourEntitlementCacheCodec.decode(Data("broken".utf8))
        )
    }

    func testKeychainCacheRoundTripsAndRemovesEntitlement() throws {
        let cache = KeychainFullTourEntitlementCache(
            service: "FullTourCommerceTests-\(UUID().uuidString)",
            account: "full-tour"
        )
        defer { try? cache.remove() }
        let record = FullTourEntitlementCacheRecord(
            originalTransactionID: 42,
            verifiedAt: Date(timeIntervalSince1970: 1_752_200_000)
        )

        try cache.save(record)
        XCTAssertEqual(try cache.load(), record)

        try cache.remove()
        XCTAssertNil(try cache.load())
    }

    func testResolverAcceptsOnlyActiveVerifiedFullTourTransaction() {
        let purchaseDate = Date(timeIntervalSince1970: 1_752_200_000)
        let verifiedAt = purchaseDate.addingTimeInterval(10)
        let active = FullTourTransactionSnapshot(
            productID: FullTourProduct.fullTourID,
            originalTransactionID: 123,
            purchaseDate: purchaseDate,
            revocationDate: nil
        )
        let revoked = FullTourTransactionSnapshot(
            productID: FullTourProduct.fullTourID,
            originalTransactionID: 456,
            purchaseDate: purchaseDate.addingTimeInterval(1),
            revocationDate: verifiedAt
        )
        let unrelated = FullTourTransactionSnapshot(
            productID: "example.other.product",
            originalTransactionID: 789,
            purchaseDate: purchaseDate.addingTimeInterval(2),
            revocationDate: nil
        )

        XCTAssertEqual(
            FullTourEntitlementResolver.resolve(
                verifiedTransactions: [active, unrelated],
                cachedRecord: nil,
                verifiedAt: verifiedAt
            ),
            .verified(
                FullTourEntitlementCacheRecord(
                    originalTransactionID: 123,
                    verifiedAt: verifiedAt
                )
            )
        )
        XCTAssertEqual(
            FullTourEntitlementResolver.resolve(
                verifiedTransactions: [revoked, unrelated],
                cachedRecord: nil,
                verifiedAt: verifiedAt
            ),
            .locked
        )
    }

    func testEmptyStoreKitEvidencePreservesPreviouslyVerifiedCache() {
        let date = Date(timeIntervalSince1970: 1_752_200_000)
        let cached = FullTourEntitlementCacheRecord(
            originalTransactionID: 123,
            verifiedAt: date
        )

        XCTAssertEqual(
            FullTourEntitlementResolver.resolve(
                verifiedTransactions: [],
                cachedRecord: cached,
                verifiedAt: date.addingTimeInterval(100)
            ),
            .cached(cached)
        )
    }

    func testVerifiedRevocationClearsCacheAndActivePurchaseUpgradesIt() {
        let date = Date(timeIntervalSince1970: 1_752_200_000)
        let cached = FullTourEntitlementCacheRecord(
            originalTransactionID: 123,
            verifiedAt: date
        )
        let revoked = FullTourTransactionSnapshot(
            productID: FullTourProduct.fullTourID,
            originalTransactionID: 123,
            purchaseDate: date,
            revocationDate: date.addingTimeInterval(10)
        )
        let active = FullTourTransactionSnapshot(
            productID: FullTourProduct.fullTourID,
            originalTransactionID: 456,
            purchaseDate: date.addingTimeInterval(20),
            revocationDate: nil
        )

        XCTAssertEqual(
            FullTourEntitlementResolver.resolve(
                verifiedTransactions: [revoked],
                cachedRecord: cached,
                verifiedAt: date.addingTimeInterval(30)
            ),
            .locked
        )
        XCTAssertEqual(
            FullTourEntitlementResolver.resolve(
                verifiedTransactions: [active],
                cachedRecord: cached,
                verifiedAt: date.addingTimeInterval(30)
            ),
            .verified(
                FullTourEntitlementCacheRecord(
                    originalTransactionID: 456,
                    verifiedAt: date.addingTimeInterval(30)
                )
            )
        )
    }

    func testOperationFailuresMapToCalmActionableIssues() {
        XCTAssertEqual(
            FullTourPurchaseIssue.mapped(from: .loadProduct),
            .productUnavailable
        )
        XCTAssertEqual(
            FullTourPurchaseIssue.mapped(from: .purchase),
            .purchaseFailed
        )
        XCTAssertEqual(
            FullTourPurchaseIssue.mapped(from: .restore),
            .restoreFailed
        )
        XCTAssertFalse(FullTourPurchaseIssue.networkUnavailable.message.isEmpty)
        XCTAssertFalse(FullTourPurchaseIssue.purchaseNotAllowed.message.isEmpty)
        XCTAssertFalse(
            FullTourPurchaseIssue.storefrontUnavailable.message.isEmpty
        )
        XCTAssertFalse(FullTourPurchaseIssue.purchaseFailed.message.isEmpty)
        XCTAssertFalse(FullTourPurchaseIssue.restoreFailed.message.isEmpty)
    }

    func testStoreKitFailureClassifierMapsTypedErrorsAndFallbacks() {
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: StoreKitError.userCancelled
            ),
            .cancelled
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: StoreKitError.networkError(
                    URLError(.notConnectedToInternet)
                )
            ),
            .issue(.networkUnavailable)
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: StoreKitError.notAvailableInStorefront
            ),
            .issue(.storefrontUnavailable)
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: Product.PurchaseError.productUnavailable
            ),
            .issue(.productUnavailable)
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: Product.PurchaseError.purchaseNotAllowed
            ),
            .issue(.purchaseNotAllowed)
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .restore,
                error: StoreKitError.systemError(
                    URLError(.timedOut)
                )
            ),
            .issue(.networkUnavailable)
        )
        XCTAssertEqual(
            FullTourStoreFailureClassifier.classify(
                operation: .purchase,
                error: NSError(
                    domain: "example.store.error",
                    code: 42
                )
            ),
            .issue(.purchaseFailed)
        )
    }

    @MainActor
    func testPurchaseMapsSimulatedPurchaseNotAllowed() async throws {
        let session = try await makeStoreKitSession()
        let cache = makeTestCache()
        defer {
            session.clearTransactions()
            try? cache.remove()
        }
        let store = FullTourPurchaseStore(
            cache: cache,
            startsAutomatically: false
        )
        await store.retryLoadingProduct()
        XCTAssertNotNil(store.product)

        try await session.setSimulatedError(
            SKTestFailures.Purchase.purchase(.purchaseNotAllowed),
            forAPI: StoreKitPurchaseAPI()
        )
        await store.purchase()
        try await clearSimulatedPurchaseError(session)

        XCTAssertEqual(store.phase, .failed(.purchaseNotAllowed))
        XCTAssertEqual(store.lastIssue, .purchaseNotAllowed)
        XCTAssertFalse(store.isFullTourUnlocked)
    }

    @MainActor
    func testSuccessfulProductRetryClearsPreviousLoadFailure() async throws {
        let session = try await makeStoreKitSession()
        let cache = makeTestCache()
        defer {
            session.clearTransactions()
            try? cache.remove()
        }
        let store = FullTourPurchaseStore(
            cache: cache,
            startsAutomatically: false
        )

        try await session.setSimulatedError(
            SKTestFailures.LoadProducts.generic(
                .networkError(URLError(.notConnectedToInternet))
            ),
            forAPI: StoreKitLoadProductsAPI()
        )
        await store.retryLoadingProduct()

        XCTAssertEqual(store.phase, .failed(.networkUnavailable))
        XCTAssertEqual(store.lastIssue, .networkUnavailable)
        XCTAssertNil(store.product)

        try await clearSimulatedLoadProductsError(session)
        await store.retryLoadingProduct()

        XCTAssertEqual(store.phase, .ready)
        XCTAssertNil(store.lastIssue)
        XCTAssertNotNil(store.product)
    }

    @MainActor
    func testThrownUserCancellationDoesNotShowFailure() async throws {
        let session = try await makeStoreKitSession()
        let cache = makeTestCache()
        defer {
            session.clearTransactions()
            try? cache.remove()
        }
        let store = FullTourPurchaseStore(
            cache: cache,
            startsAutomatically: false
        )
        await store.retryLoadingProduct()
        XCTAssertNotNil(store.product)

        try await session.setSimulatedError(
            SKTestFailures.Purchase.generic(.userCancelled),
            forAPI: StoreKitPurchaseAPI()
        )
        await store.purchase()
        try await clearSimulatedPurchaseError(session)

        XCTAssertEqual(store.phase, .cancelled)
        XCTAssertNil(store.lastIssue)
        XCTAssertFalse(store.isFullTourUnlocked)
    }

    @MainActor
    func testRestoreMapsSimulatedNetworkFailure() async throws {
        let session = try await makeStoreKitSession()
        let cache = makeTestCache()
        defer {
            session.clearTransactions()
            try? cache.remove()
        }
        let store = FullTourPurchaseStore(
            cache: cache,
            startsAutomatically: false
        )

        try await session.setSimulatedError(
            SKTestFailures.AppStoreSync.generic(
                .networkError(URLError(.notConnectedToInternet))
            ),
            forAPI: StoreKitAppStoreSyncAPI()
        )
        await store.restorePurchases()
        try await clearSimulatedSyncError(session)

        XCTAssertEqual(store.phase, .failed(.networkUnavailable))
        XCTAssertEqual(store.lastIssue, .networkUnavailable)
        XCTAssertFalse(store.isFullTourUnlocked)
    }

    @MainActor
    func testLocalStoreKitConfigurationOffersFullTourProduct() async throws {
        let session = try SKTestSession(
            configurationFileNamed: "Configuration"
        )
        session.disableDialogs = true
        session.clearTransactions()

        let products = try await Product.products(
            for: [FullTourProduct.fullTourID]
        )

        XCTAssertEqual(products.map(\.id), [FullTourProduct.fullTourID])
        let product = try XCTUnwrap(products.first)
        XCTAssertEqual(product.type, .nonConsumable)
        XCTAssertGreaterThan(product.price, 0)
        XCTAssertFalse(product.displayPrice.isEmpty)
    }

    @MainActor
    private func makeStoreKitSession() async throws -> SKTestSession {
        let session = try SKTestSession(
            configurationFileNamed: "Configuration"
        )
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        try await clearSimulatedLoadProductsError(session)
        try await clearSimulatedPurchaseError(session)
        try await clearSimulatedSyncError(session)
        return session
    }

    private func makeTestCache() -> KeychainFullTourEntitlementCache {
        KeychainFullTourEntitlementCache(
            service: "FullTourCommerceTests-\(UUID().uuidString)",
            account: "full-tour"
        )
    }

    @MainActor
    private func clearSimulatedPurchaseError(
        _ session: SKTestSession
    ) async throws {
        try await session.setSimulatedError(
            Optional<SKTestFailures.Purchase>.none,
            forAPI: StoreKitPurchaseAPI()
        )
    }

    @MainActor
    private func clearSimulatedLoadProductsError(
        _ session: SKTestSession
    ) async throws {
        try await session.setSimulatedError(
            Optional<SKTestFailures.LoadProducts>.none,
            forAPI: StoreKitLoadProductsAPI()
        )
    }

    @MainActor
    private func clearSimulatedSyncError(
        _ session: SKTestSession
    ) async throws {
        try await session.setSimulatedError(
            Optional<SKTestFailures.AppStoreSync>.none,
            forAPI: StoreKitAppStoreSyncAPI()
        )
    }
}
