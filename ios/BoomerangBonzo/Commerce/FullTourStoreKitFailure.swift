import Foundation
import OSLog
import StoreKit

enum FullTourStoreFailureDisposition: Equatable, Sendable {
    case cancelled
    case issue(FullTourPurchaseIssue)
}

enum FullTourStoreFailureClassifier {
    static func classify(
        operation: FullTourPurchaseOperation,
        error: any Error
    ) -> FullTourStoreFailureDisposition {
        classify(operation: operation, error: error, depth: 0)
    }

    private static func classify(
        operation: FullTourPurchaseOperation,
        error: any Error,
        depth: Int
    ) -> FullTourStoreFailureDisposition {
        if let storeKitError = error as? StoreKitError {
            switch storeKitError {
            case .userCancelled:
                return cancellationDisposition(for: operation)

            case .networkError:
                return .issue(.networkUnavailable)

            case let .systemError(underlyingError):
                guard depth < 2 else {
                    return fallbackDisposition(for: operation)
                }
                return classify(
                    operation: operation,
                    error: underlyingError,
                    depth: depth + 1
                )

            case .notAvailableInStorefront:
                return .issue(.storefrontUnavailable)

            case .unknown, .notEntitled, .unsupported:
                return fallbackDisposition(for: operation)

            @unknown default:
                return fallbackDisposition(for: operation)
            }
        }

        if let purchaseError = error as? Product.PurchaseError {
            switch purchaseError {
            case .productUnavailable:
                return .issue(.productUnavailable)

            case .purchaseNotAllowed:
                return .issue(.purchaseNotAllowed)

            case .invalidQuantity,
                 .ineligibleForOffer,
                 .invalidOfferIdentifier,
                 .invalidOfferPrice,
                 .invalidOfferSignature,
                 .missingOfferParameters:
                return fallbackDisposition(for: operation)

            @unknown default:
                return fallbackDisposition(for: operation)
            }
        }

        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            return .issue(.networkUnavailable)
        }

        if nsError.domain == SKErrorDomain,
           let code = SKError.Code(rawValue: nsError.code) {
            switch code {
            case .paymentCancelled:
                return cancellationDisposition(for: operation)

            case .paymentNotAllowed:
                return .issue(.purchaseNotAllowed)

            case .storeProductNotAvailable:
                return .issue(.storefrontUnavailable)

            case .cloudServiceNetworkConnectionFailed:
                return .issue(.networkUnavailable)

            default:
                return fallbackDisposition(for: operation)
            }
        }

        return fallbackDisposition(for: operation)
    }

    private static func cancellationDisposition(
        for operation: FullTourPurchaseOperation
    ) -> FullTourStoreFailureDisposition {
        switch operation {
        case .purchase, .restore:
            .cancelled
        case .loadProduct:
            fallbackDisposition(for: operation)
        }
    }

    private static func fallbackDisposition(
        for operation: FullTourPurchaseOperation
    ) -> FullTourStoreFailureDisposition {
        .issue(FullTourPurchaseIssue.mapped(from: operation))
    }
}

enum FullTourStoreFailureLogger {
    private static let logger = Logger(
        subsystem: "com.nomadsustaintech.BoomerangBonzo",
        category: "StoreKit"
    )

    static func record(
        operation: FullTourPurchaseOperation,
        error: any Error,
        disposition: FullTourStoreFailureDisposition
    ) {
        switch disposition {
        case .cancelled:
            logger.info(
                "StoreKit operation \(operation.logName, privacy: .public) was cancelled"
            )

        case let .issue(issue):
            let diagnostic = SafeStoreFailureDiagnostic(error: error)
            logger.error(
                """
                StoreKit operation \(operation.logName, privacy: .public) \
                failed with \(issue.logName, privacy: .public); \
                family=\(diagnostic.family.rawValue, privacy: .public) \
                code=\(diagnostic.code, privacy: .public)
                """
            )

            if let underlyingError = systemErrorUnderlyingError(error) {
                let underlying = SafeStoreFailureDiagnostic(
                    error: underlyingError
                )
                logger.error(
                    """
                    StoreKit wrapped error for \
                    \(operation.logName, privacy: .public); \
                    family=\(underlying.family.rawValue, privacy: .public) \
                    code=\(underlying.code, privacy: .public)
                    """
                )
            }
        }
    }

    static func recordVerificationFailure(
        operation: FullTourPurchaseOperation,
        error: any Error
    ) {
        let diagnostic = SafeStoreFailureDiagnostic(error: error)
        logger.error(
            """
            StoreKit verification failed during \
            \(operation.logName, privacy: .public); \
            family=\(diagnostic.family.rawValue, privacy: .public) \
            code=\(diagnostic.code, privacy: .public)
            """
        )
    }

    private static func systemErrorUnderlyingError(
        _ error: any Error
    ) -> (any Error)? {
        guard let storeKitError = error as? StoreKitError else {
            return nil
        }
        guard case let .systemError(underlyingError) = storeKitError else {
            return nil
        }
        return underlyingError
    }
}

private struct SafeStoreFailureDiagnostic {
    enum Family: String {
        case storeKit = "storekit"
        case purchase = "purchase"
        case url = "url"
        case legacyStoreKit = "legacy_storekit"
        case other
    }

    let family: Family
    let code: Int

    init(error: any Error) {
        let nsError = error as NSError
        code = nsError.code

        if error is StoreKitError {
            family = .storeKit
        } else if error is Product.PurchaseError {
            family = .purchase
        } else if error is URLError || nsError.domain == NSURLErrorDomain {
            family = .url
        } else if nsError.domain == SKErrorDomain {
            family = .legacyStoreKit
        } else {
            family = .other
        }
    }
}

private extension FullTourPurchaseOperation {
    var logName: String {
        switch self {
        case .loadProduct:
            "load_product"
        case .purchase:
            "purchase"
        case .restore:
            "restore"
        }
    }
}

private extension FullTourPurchaseIssue {
    var logName: String {
        switch self {
        case .productUnavailable:
            "product_unavailable"
        case .networkUnavailable:
            "network_unavailable"
        case .purchaseNotAllowed:
            "purchase_not_allowed"
        case .storefrontUnavailable:
            "storefront_unavailable"
        case .verificationFailed:
            "verification_failed"
        case .purchaseFailed:
            "purchase_failed"
        case .restoreFailed:
            "restore_failed"
        case .nothingToRestore:
            "nothing_to_restore"
        case .offlineCacheUnavailable:
            "offline_cache_unavailable"
        }
    }
}
