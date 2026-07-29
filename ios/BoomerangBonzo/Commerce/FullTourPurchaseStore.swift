import Combine
import Foundation
import StoreKit

@MainActor
final class FullTourPurchaseStore: ObservableObject {
    @Published private(set) var entitlementState: FullTourEntitlementState
    @Published private(set) var phase: FullTourPurchasePhase = .idle
    @Published private(set) var product: Product?
    @Published private(set) var lastIssue: FullTourPurchaseIssue?

    private let cache: any FullTourEntitlementCaching
    private var cachedEntitlement: FullTourEntitlementCacheRecord?
    private var entitlementRevision = 0
    private var finishedTransactionIDs: Set<UInt64> = []
    private var bootstrapTask: Task<Void, Never>?
    private var transactionUpdatesTask: Task<Void, Never>?

    init(
        cache: any FullTourEntitlementCaching =
            KeychainFullTourEntitlementCache(),
        startsAutomatically: Bool = true
    ) {
        self.cache = cache
        if let cached = try? cache.load(), cached.isCurrentSchemaAndProduct {
            cachedEntitlement = cached
            entitlementState = .cached
        } else {
            cachedEntitlement = nil
            entitlementState = .locked
        }

        if startsAutomatically {
            start()
        }
    }

    deinit {
        bootstrapTask?.cancel()
        transactionUpdatesTask?.cancel()
    }

    var isFullTourUnlocked: Bool {
        entitlementState.grantsAccess
    }

    var displayPrice: String? {
        product?.displayPrice
    }

    var isBusy: Bool {
        phase.isBusy
    }

    func start() {
        guard transactionUpdatesTask == nil else { return }

        transactionUpdatesTask = Task { [weak self] in
            await self?.observeTransactionUpdates()
        }
        bootstrapTask = Task { [weak self] in
            guard let self else { return }
            _ = await self.refreshCurrentEntitlements()
            await self.loadProduct()
        }
    }

    func retryLoadingProduct() async {
        lastIssue = nil
        await loadProduct()
    }

    func ensureProductLoaded() async {
        await loadProduct()
    }

    func purchase() async {
        lastIssue = nil

        if product == nil {
            await loadProduct()
        }
        guard let product else {
            fail(with: .productUnavailable)
            return
        }

        phase = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verification):
                guard case let .verified(transaction) = verification else {
                    if case let .unverified(_, error) = verification {
                        FullTourStoreFailureLogger.recordVerificationFailure(
                            operation: .purchase,
                            error: error
                        )
                    }
                    fail(with: .verificationFailed)
                    return
                }
                guard transaction.productID == FullTourProduct.fullTourID else {
                    fail(with: .verificationFailed)
                    return
                }

                applyVerifiedTransaction(transaction)
                await finishOnce(transaction)
                if isFullTourUnlocked {
                    phase = .purchased
                } else {
                    fail(with: .verificationFailed)
                }

            case .pending:
                phase = .pending

            case .userCancelled:
                phase = .cancelled

            @unknown default:
                fail(with: .purchaseFailed)
            }
        } catch {
            handleStoreFailure(
                error,
                operation: .purchase
            )
        }
    }

    func restorePurchases() async {
        lastIssue = nil
        phase = .restoring

        do {
            try await AppStore.sync()
            _ = await refreshCurrentEntitlements()
            if entitlementState == .verified {
                phase = .restored
            } else {
                fail(with: .nothingToRestore)
            }
        } catch {
            handleStoreFailure(
                error,
                operation: .restore
            )
        }
    }

    func clearTransientStatus() {
        lastIssue = nil
        switch phase {
        case .pending, .purchased, .restored:
            break
        default:
            phase = product == nil ? .idle : .ready
        }
    }

    private func loadProduct() async {
        guard product == nil else {
            if !phase.isBusy {
                phase = .ready
            }
            return
        }

        phase = .loadingProduct
        do {
            product = try await Product.products(
                for: [FullTourProduct.fullTourID]
            ).first { $0.id == FullTourProduct.fullTourID }

            if product == nil {
                fail(with: .productUnavailable)
            } else {
                phase = .ready
            }
        } catch {
            handleStoreFailure(
                error,
                operation: .loadProduct
            )
        }
    }

    @discardableResult
    private func refreshCurrentEntitlements()
        async -> FullTourEntitlementResolution?
    {
        let revisionAtStart = entitlementRevision
        var snapshots: [FullTourTransactionSnapshot] = []
        var foundUnverifiedFullTour = false

        for await verification in Transaction.currentEntitlements {
            switch verification {
            case let .verified(transaction):
                guard
                    transaction.productID == FullTourProduct.fullTourID
                else {
                    continue
                }
                snapshots.append(snapshot(for: transaction))

            case let .unverified(transaction, _):
                if transaction.productID == FullTourProduct.fullTourID {
                    foundUnverifiedFullTour = true
                }
            }
        }

        if let latest = await Transaction.latest(
            for: FullTourProduct.fullTourID
        ) {
            switch latest {
            case let .verified(transaction):
                snapshots.append(snapshot(for: transaction))

            case .unverified:
                foundUnverifiedFullTour = true
            }
        }

        guard revisionAtStart == entitlementRevision else { return nil }

        let resolution = FullTourEntitlementResolver.resolve(
            verifiedTransactions: snapshots,
            cachedRecord: cachedEntitlement,
            verifiedAt: .now
        )
        applyResolution(resolution)

        if foundUnverifiedFullTour {
            switch resolution {
            case .verified:
                break
            case .locked, .cached:
                lastIssue = .verificationFailed
            }
        }

        return resolution
    }

    private func observeTransactionUpdates() async {
        for await verification in Transaction.updates {
            guard !Task.isCancelled else { return }

            switch verification {
            case let .verified(transaction):
                guard
                    transaction.productID == FullTourProduct.fullTourID
                else {
                    continue
                }
                applyVerifiedTransaction(transaction)
                await finishOnce(transaction)
                if isFullTourUnlocked {
                    phase = .purchased
                } else {
                    phase = product == nil ? .idle : .ready
                }

            case let .unverified(transaction, _):
                if transaction.productID == FullTourProduct.fullTourID {
                    lastIssue = .verificationFailed
                }
            }
        }
    }

    private func applyVerifiedTransaction(_ transaction: Transaction) {
        let resolution = FullTourEntitlementResolver.resolve(
            verifiedTransactions: [snapshot(for: transaction)],
            cachedRecord: cachedEntitlement,
            verifiedAt: .now
        )
        applyResolution(resolution)
    }

    private func applyResolution(
        _ resolution: FullTourEntitlementResolution
    ) {
        entitlementRevision += 1

        switch resolution {
        case .locked:
            entitlementState = .locked
            cachedEntitlement = nil
            do {
                try cache.remove()
            } catch {
                lastIssue = .offlineCacheUnavailable
            }

        case let .cached(record):
            cachedEntitlement = record
            entitlementState = .cached

        case let .verified(record):
            cachedEntitlement = record
            entitlementState = .verified
            do {
                try cache.save(record)
            } catch {
                lastIssue = .offlineCacheUnavailable
            }
        }
    }

    private func snapshot(
        for transaction: Transaction
    ) -> FullTourTransactionSnapshot {
        FullTourTransactionSnapshot(
            productID: transaction.productID,
            originalTransactionID: transaction.originalID,
            purchaseDate: transaction.purchaseDate,
            revocationDate: transaction.revocationDate
        )
    }

    private func finishOnce(_ transaction: Transaction) async {
        guard finishedTransactionIDs.insert(transaction.id).inserted else {
            return
        }
        await transaction.finish()
    }

    private func fail(with issue: FullTourPurchaseIssue) {
        lastIssue = issue
        phase = .failed(issue)
    }

    private func handleStoreFailure(
        _ error: any Error,
        operation: FullTourPurchaseOperation
    ) {
        let disposition = FullTourStoreFailureClassifier.classify(
            operation: operation,
            error: error
        )
        FullTourStoreFailureLogger.record(
            operation: operation,
            error: error,
            disposition: disposition
        )

        switch disposition {
        case .cancelled:
            lastIssue = nil
            phase = .cancelled
        case let .issue(issue):
            fail(with: issue)
        }
    }
}
