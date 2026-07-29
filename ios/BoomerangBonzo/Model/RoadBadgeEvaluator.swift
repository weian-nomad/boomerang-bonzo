import Foundation

enum TechniqueRequirement: Equatable, Sendable {
    case outboundHits(minimum: Int)
    case returnHits(minimum: Int)
    case totalHits(minimum: Int)
    case outboundAndReturn(minimumEach: Int)
    case weakpointHits(minimum: Int)
    case perfectCatches(minimum: Int)
    case maxCombo(minimum: Int)
    case noProtectedHits
    case catchAccuracy(minimum: Double, maximumMisses: Int)

    func isSatisfied(by metrics: RunMetrics) -> Bool {
        let metrics = metrics.sanitized()
        switch self {
        case let .outboundHits(minimum):
            return metrics.outboundHits >= max(0, minimum)
        case let .returnHits(minimum):
            return metrics.returnHits >= max(0, minimum)
        case let .totalHits(minimum):
            return metrics.outboundHits + metrics.returnHits
                >= max(0, minimum)
        case let .outboundAndReturn(minimumEach):
            return metrics.outboundHits >= max(0, minimumEach)
                && metrics.returnHits >= max(0, minimumEach)
        case let .weakpointHits(minimum):
            return metrics.weakpointHits >= max(0, minimum)
        case let .perfectCatches(minimum):
            return metrics.perfectCatches >= max(0, minimum)
        case let .maxCombo(minimum):
            return metrics.maxCombo >= max(0, minimum)
        case .noProtectedHits:
            return metrics.protectedHits == 0
        case let .catchAccuracy(minimum, maximumMisses):
            return metrics.catchRate >= min(1, max(0, minimum))
                && metrics.missedCatches <= max(0, maximumMisses)
        }
    }
}

enum RoadBadgeEvaluator {
    static func evaluate(
        level: LevelDefinition,
        result: GameResult
    ) -> Set<RoadBadgeKind> {
        guard result.levelID == level.id, result.isCleared else {
            return []
        }

        var earned: Set<RoadBadgeKind> = [.completion]
        let requirement = techniqueRequirement(for: level)
        if requirement.isSatisfied(by: result.metrics) {
            earned.insert(.technique)
        }
        if result.score >= level.star3Threshold,
           canInferSuccessfulFinalCatch(from: result.metrics)
        {
            earned.insert(.mastery)
        }
        return earned
    }

    static func techniqueRequirement(
        for level: LevelDefinition
    ) -> TechniqueRequirement {
        let modifiers = level.modifiers

        // Safety challenges take precedence whenever protected wildlife shares
        // the route. The badge is earned by finishing without a protected hit.
        if modifiers.contains(.protectedLane) {
            return .noProtectedHits
        }

        if modifiers.contains(.limitedMisses) {
            return .catchAccuracy(minimum: 2.0 / 3.0, maximumMisses: 2)
        }

        if !modifiers.isDisjoint(with: [
            .forcedFrenzy,
            .perfectCatchExtension,
            .movingCatchZone,
            .movingDeck,
            .memoryPreview,
        ]) {
            return .perfectCatches(minimum: 1)
        }

        if !modifiers.isDisjoint(with: [
            .apexWeakPoint,
            .directionalShield,
            .mirageDecoys,
            .dynamicShadow,
            .fogSilhouette,
            .nocturnalMarkers,
        ]) {
            return .weakpointHits(minimum: 1)
        }

        if modifiers.contains(.threeLaneChain) {
            return .totalHits(minimum: 3)
        }

        if !modifiers.isDisjoint(with: [
            .rhythmWindow,
            .rainRhythm,
            .flockOcclusion,
            .relayWaves,
        ]) {
            return .maxCombo(minimum: 3)
        }

        if !modifiers.isDisjoint(with: [
            .rearArmor,
            .terrainDeflection,
            .singleBank,
            .waterSkip,
            .fruitBank,
            .orderedSwitches,
            .vineGates,
            .routeGuidance,
            .waterLevel,
            .heatColumns,
        ]) {
            return .outboundAndReturn(minimumEach: 1)
        }

        if !modifiers.isDisjoint(with: [
            .audioTelegraph,
            .sideWind,
            .verticalTrack,
            .horizontalScroll,
            .forestOcclusion,
            .lowRouteBlocked,
            .floatingPlatform,
        ]) {
            return .returnHits(minimum: 1)
        }

        if modifiers.contains(.fixedTargets) {
            return .outboundHits(minimum: 3)
        }

        if !modifiers.isDisjoint(with: [
            .maximumPower,
            .inflatableTarget,
        ]) {
            return .outboundHits(minimum: 1)
        }

        return fallbackRequirement(for: level.rules.throwPattern)
    }

    private static func fallbackRequirement(
        for throwPattern: RequiredThrowPattern
    ) -> TechniqueRequirement {
        switch throwPattern {
        case .returnOnly:
            .returnHits(minimum: 1)
        case .outboundThenReturn, .bankThenHit, .phaseSequence:
            .outboundAndReturn(minimumEach: 1)
        case .hitThenCatch, .perfectCatchThenHit:
            .perfectCatches(minimum: 1)
        case .eitherPass:
            .totalHits(minimum: 1)
        }
    }

    private static func canInferSuccessfulFinalCatch(
        from rawMetrics: RunMetrics
    ) -> Bool {
        let metrics = rawMetrics.sanitized()
        if metrics.catchRate >= 0.999_999 {
            return true
        }
        return metrics.missedCatches == 0
            && metrics.perfectCatches > 0
    }
}
