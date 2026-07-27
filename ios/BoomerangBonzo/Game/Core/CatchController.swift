import CoreGraphics
import Foundation

enum CatchOutcome: Equatable, Sendable {
    case missed
    case caught
    case perfect
}

struct CatchController: Equatable, Sendable {
    static let movementBandFraction: CGFloat = 0.22
    static let baseCatchRadius: CGFloat = 26
    static let basePerfectRadius: CGFloat = 10

    let playfield: CGRect
    let assistScale: CGFloat
    private(set) var catcherPosition: CGPoint

    init(
        playfield: CGRect,
        catcherPosition: CGPoint,
        assistScale: CGFloat = 1
    ) {
        let bounds = playfield.standardized
        self.playfield = bounds
        self.catcherPosition = CGPoint(
            x: min(bounds.maxX, max(bounds.minX, catcherPosition.x)),
            y: min(bounds.maxY, max(bounds.minY, catcherPosition.y))
        )
        self.assistScale = assistScale.isFinite
            ? max(1, assistScale)
            : 1
    }

    var movementBand: CGRect {
        CGRect(
            x: playfield.minX,
            y: playfield.minY,
            width: playfield.width,
            height: playfield.height * Self.movementBandFraction
        )
    }

    var catchRadius: CGFloat {
        Self.baseCatchRadius * assistScale
    }

    var perfectRadius: CGFloat {
        Self.basePerfectRadius * assistScale
    }

    /// Moves only on the horizontal axis and only when the touch is inside the
    /// bottom 22 percent of the playfield. The x coordinate clamps at the
    /// playfield edges so an off-edge drag still feels continuous.
    @discardableResult
    mutating func moveHorizontally(toward touch: CGPoint) -> Bool {
        guard
            touch.y >= movementBand.minY,
            touch.y <= movementBand.maxY
        else {
            return false
        }

        catcherPosition.x = min(
            playfield.maxX,
            max(playfield.minX, touch.x)
        )
        return true
    }

    func evaluateCatch(
        boomerangPosition: CGPoint
    ) -> CatchOutcome {
        let distance = hypot(
            boomerangPosition.x - catcherPosition.x,
            boomerangPosition.y - catcherPosition.y
        )
        if distance <= perfectRadius {
            return .perfect
        }
        if distance <= catchRadius {
            return .caught
        }
        return .missed
    }
}
