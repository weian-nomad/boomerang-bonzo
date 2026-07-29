import Foundation

enum FrenzyState: Equatable, Sendable {
    case charging
    case armed
    case active
}

struct FrenzyController: Equatable, Sendable {
    static let chargeRequired = 100.0
    static let baseDuration: TimeInterval = 6
    static let perfectCatchExtension: TimeInterval = 0.5
    static let maximumExtension: TimeInterval = 2

    private(set) var charge: Double
    private(set) var state: FrenzyState
    private(set) var remainingDuration: TimeInterval
    private(set) var grantedExtension: TimeInterval

    init(charge: Double = 0) {
        let safeCharge = charge.isFinite
            ? min(Self.chargeRequired, max(0, charge))
            : 0
        self.charge = safeCharge
        state = safeCharge >= Self.chargeRequired ? .armed : .charging
        remainingDuration = 0
        grantedExtension = 0
    }

    var isArmed: Bool {
        state == .armed
    }

    var isActive: Bool {
        state == .active
    }

    mutating func addCharge(_ amount: Double) {
        guard
            state == .charging,
            amount.isFinite,
            amount > 0
        else {
            return
        }

        charge = min(Self.chargeRequired, charge + amount)
        if charge >= Self.chargeRequired {
            state = .armed
        }
    }

    /// Frenzy never starts automatically. The player must activate it after
    /// the meter reaches 100.
    @discardableResult
    mutating func activate() -> Bool {
        guard state == .armed else { return false }
        charge = 0
        state = .active
        remainingDuration = Self.baseDuration
        grantedExtension = 0
        return true
    }

    /// Advances active Frenzy only while the boomerang is flying.
    ///
    /// Returns `true` when this tick exhausts Frenzy.
    @discardableResult
    mutating func tick(
        _ deltaTime: TimeInterval,
        isFlying: Bool
    ) -> Bool {
        guard
            state == .active,
            isFlying,
            deltaTime.isFinite,
            deltaTime > 0
        else {
            return false
        }

        remainingDuration = max(0, remainingDuration - deltaTime)
        guard remainingDuration == 0 else { return false }
        endActiveFrenzy()
        return true
    }

    /// A missed catch ends an active Frenzy immediately.
    mutating func handleMissedCatch() {
        guard state == .active else { return }
        endActiveFrenzy()
    }

    /// Returns the extension actually granted for this Perfect Catch.
    @discardableResult
    mutating func handlePerfectCatch() -> TimeInterval {
        guard state == .active else { return 0 }
        let available = max(
            0,
            Self.maximumExtension - grantedExtension
        )
        let granted = min(Self.perfectCatchExtension, available)
        guard granted > 0 else { return 0 }

        grantedExtension += granted
        remainingDuration += granted
        return granted
    }

    private mutating func endActiveFrenzy() {
        state = .charging
        charge = 0
        remainingDuration = 0
        grantedExtension = 0
    }
}
