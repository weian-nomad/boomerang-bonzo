import SwiftUI

struct BonzoRootView: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    private enum Screen {
        case map
        case collection
        case fieldGuide
        case loadout
        case settings
        case bonusModes
        case briefing
        case playing
        case result
        case unlockTransition
        case fullTourPaywall
    }

    private let progressStore = CampaignProgressStore()
    private let profileStore = PlayerProfileStore()
    private let settingsStore = GameSettingsStore()

    @StateObject private var fullTourStore = FullTourPurchaseStore()
    @State private var screen: Screen = .map
    @State private var paywallReturnScreen: Screen = .map
    @State private var progress = CampaignProgressStore().load()
    @State private var profile = PlayerProfileStore().load()
    @State private var settings = GameSettingsStore().load()
    @State private var activeLevel = LevelDefinition.all[0]
    @State private var activeRun = GameRunDefinition.campaign(
        LevelDefinition.all[0]
    )
    @State private var latestResult: GameResult?
    @State private var latestEarnedBadges: Set<RoadBadgeKind> = []
    @State private var latestNewBadges: Set<RoadBadgeKind> = []
    @State private var latestCollectedSouvenir: RooBallsSouvenirDefinition?
    @State private var shouldShowLevelTwelveTransition = false

    var body: some View {
        Group {
            switch screen {
            case .map:
                mapScreen
            case .collection:
                RooBallsCollectionView(
                    profile: effectiveProfile,
                    onClose: {
                        screen = .map
                    }
                )
            case .fieldGuide:
                AustralianFieldGuideView {
                    screen = .map
                }
            case .loadout:
                BoomerangLoadoutView(
                    profile: effectiveProfile,
                    campaign: progress,
                    hasFullTourAccess: fullTourStore.isFullTourUnlocked,
                    onEquip: equipBoomerang,
                    onOpenFullTour: {
                        presentFullTourPaywall(returningTo: .loadout)
                    },
                    onClose: {
                        screen = .map
                    }
                )
            case .settings:
                GameSettingsView(
                    settings: settings,
                    hasFullTourAccess: fullTourStore.isFullTourUnlocked,
                    onSave: saveSettings,
                    onOpenFullTour: {
                        presentFullTourPaywall(returningTo: .settings)
                    },
                    onClose: {
                        screen = .map
                    }
                )
            case .bonusModes:
                BonusModesView(
                    campaign: progress,
                    profile: effectiveProfile,
                    hasFullTourAccess: fullTourStore.isFullTourUnlocked,
                    onSelect: startBonusRun,
                    onOpenFullTour: {
                        presentFullTourPaywall(returningTo: .bonusModes)
                    },
                    onClose: {
                        screen = .map
                    }
                )
            case .briefing:
                LevelBriefingView(
                    level: activeLevel,
                    record: progress.record(for: activeLevel.id),
                    equippedBoomerang: effectiveBoomerangID,
                    onStart: {
                        guard canAccess(activeLevel) else {
                            presentFullTourPaywall(returningTo: .map)
                            return
                        }
                        activeRun = .campaign(activeLevel)
                        screen = .playing
                    },
                    onBack: {
                        screen = .map
                    }
                )
            case .playing:
                GameHostView(
                    level: activeLevel,
                    run: activeRun,
                    boomerangID: effectiveBoomerangID,
                    boomerangStats: TourBoomerangCatalog
                        .definition(for: effectiveBoomerangID)
                        .stats,
                    settings: effectiveGameSettings,
                    collectedSouvenirs: profile.collectedSouvenirs,
                    roadBadgeCount: progress.earnedBadgeCount,
                    onFinish: handleResult,
                    onExit: {
                        if isCampaignRun {
                            leaveCampaignResultForMap()
                        } else {
                            screen = .bonusModes
                        }
                    }
                )
                .id(runIdentity)
            case .result:
                resultScreen
            case .unlockTransition:
                PostLevelTwelveUnlockTransitionView {
                    shouldShowLevelTwelveTransition = false
                    presentFullTourPaywall(returningTo: .map)
                }
            case .fullTourPaywall:
                fullTourPaywall
            }
        }
        .animation(
            settings.reduceMotion || systemReduceMotion
                ? nil
                : .easeInOut(duration: 0.22),
            value: screen
        )
        .statusBarHidden(true)
        .task {
            fullTourStore.start()
        }
    }

    @ViewBuilder
    private var resultScreen: some View {
        if let latestResult {
            ZStack {
                SunsetBackdrop(palette: activeLevel.palette)
                if isCampaignRun {
                    ResultOverlayView(
                        result: latestResult,
                        level: activeLevel,
                        earnedBadges: latestEarnedBadges,
                        newlyEarnedBadges: latestNewBadges,
                        collectedSouvenir: latestCollectedSouvenir,
                        souvenirCount: profile.souvenirCount,
                        nextActionTitle: activeLevel.id == 12
                            && !fullTourStore.isFullTourUnlocked
                            ? "前往下一站"
                            : "前往下一關",
                        onNext: nextAction,
                        onRetry: {
                            screen = .playing
                        },
                        onMap: {
                            leaveCampaignResultForMap()
                        }
                    )
                } else {
                    BonusResultOverlayView(
                        run: activeRun,
                        result: latestResult,
                        onRetry: {
                            screen = .playing
                        },
                        onModes: {
                            screen = .bonusModes
                        },
                        onMap: {
                            screen = .map
                        }
                    )
                }
            }
        } else {
            mapScreen
        }
    }

    private var mapScreen: some View {
        CampaignMapView(
            progress: progress,
            profile: effectiveProfile,
            hasFullTourAccess: fullTourStore.isFullTourUnlocked,
            onSelect: { level in
                guard canAccess(level) else {
                    presentFullTourPaywall(returningTo: .map)
                    return
                }
                activeLevel = level
                activeRun = .campaign(level)
                screen = .briefing
            },
            onOpenFullTour: {
                presentFullTourPaywall(returningTo: .map)
            },
            onOpenCollection: {
                screen = .collection
            },
            onOpenFieldGuide: {
                screen = .fieldGuide
            },
            onOpenLoadout: {
                screen = .loadout
            },
            onOpenSettings: {
                screen = .settings
            },
            onOpenBonusModes: {
                screen = .bonusModes
            }
        )
    }

    private var nextAction: (() -> Void)? {
        guard latestResult?.isCleared == true else {
            return nil
        }

        if activeLevel.id == FullTourAccessPolicy.freeLevelRange.upperBound,
           !fullTourStore.isFullTourUnlocked {
            return {
                latestResult = nil
                if shouldShowLevelTwelveTransition {
                    screen = .unlockTransition
                } else {
                    presentFullTourPaywall(returningTo: .map)
                }
            }
        }

        guard let next = LevelDefinition.level(id: activeLevel.id + 1) else {
            return nil
        }

        return {
            guard canAccess(next) else {
                presentFullTourPaywall(returningTo: .map)
                return
            }
            activeLevel = next
            activeRun = .campaign(next)
            latestResult = nil
            screen = .briefing
        }
    }

    private func handleResult(_ result: GameResult) {
        latestCollectedSouvenir = nil

        switch activeRun.kind {
        case .campaign:
            let wasCompleted = progress
                .record(for: result.levelID)
                .isCompleted
            collectSouvenirs(from: result)
            let previousBadges = progress
                .record(for: result.levelID)
                .earnedBadges
            let evaluated = RoadBadgeEvaluator.evaluate(
                level: activeLevel,
                result: result
            )
            var updated = progress
            updated.recordResult(result, earnedBadges: evaluated)
            progress = updated
            progressStore.save(updated)
            latestEarnedBadges = updated
                .record(for: result.levelID)
                .earnedBadges
            latestNewBadges = latestEarnedBadges.subtracting(
                previousBadges
            )
            if result.levelID == FullTourAccessPolicy.freeLevelRange.upperBound,
               result.isCleared,
               !wasCompleted,
               !fullTourStore.isFullTourUnlocked {
                shouldShowLevelTwelveTransition = true
            }
        case let .stunt(stuntID):
            updateBonusRecord(key: stuntID.rawValue, result: result)
        case .rodeo:
            var updated = profile
            updated.rodeoRecord = mergedBonusRecord(
                updated.rodeoRecord,
                result: result
            )
            profile = updated
            profileStore.save(updated)
        case .bossRush:
            var updated = profile
            updated.bossRushRecord = mergedBonusRecord(
                updated.bossRushRecord,
                result: result
            )
            profile = updated
            profileStore.save(updated)
        }

        latestResult = result
        screen = .result
    }

    private var isCampaignRun: Bool {
        if case .campaign = activeRun.kind {
            return true
        }
        return false
    }

    private var effectiveGameSettings: GameSettings {
        var effective = settings
        effective.reduceMotion = settings.reduceMotion || systemReduceMotion
        return effective
    }

    private var effectiveBoomerangID: TourBoomerangID {
        FullTourAccessPolicy.canAccessBoomerang(
            unlockChapter: profile.equippedBoomerang.unlockChapter,
            hasFullTour: fullTourStore.isFullTourUnlocked
        )
            ? profile.equippedBoomerang
            : .redgumClassic
    }

    private var effectiveProfile: PlayerProfile {
        var effective = profile
        effective.equippedBoomerang = effectiveBoomerangID
        return effective
    }

    private var runIdentity: String {
        switch activeRun.kind {
        case let .campaign(levelID): "campaign-\(levelID)"
        case let .stunt(id): "stunt-\(id.rawValue)"
        case .rodeo: "rodeo"
        case .bossRush: "boss-rush"
        }
    }

    private func startBonusRun(_ run: GameRunDefinition) {
        guard canAccess(run) else {
            presentFullTourPaywall(returningTo: .bonusModes)
            return
        }

        activeRun = run
        switch run.kind {
        case let .stunt(id):
            let sourceID = StuntCatalog.definition(for: id).sourceLevelID
            activeLevel = LevelDefinition.level(id: sourceID)
                ?? LevelDefinition.all[0]
        case .rodeo:
            activeLevel = LevelDefinition.all[0]
        case .bossRush:
            activeLevel = LevelDefinition.level(id: 6)
                ?? LevelDefinition.all[0]
        case let .campaign(levelID):
            activeLevel = LevelDefinition.level(id: levelID)
                ?? LevelDefinition.all[0]
        }
        latestResult = nil
        screen = .playing
    }

    private func equipBoomerang(_ id: TourBoomerangID) {
        guard FullTourAccessPolicy.canAccessBoomerang(
            unlockChapter: id.unlockChapter,
            hasFullTour: fullTourStore.isFullTourUnlocked
        ) else {
            presentFullTourPaywall(returningTo: .loadout)
            return
        }

        var updated = profile
        guard updated.equip(id, campaign: progress) else { return }
        profile = updated
        profileStore.save(updated)
    }

    private func saveSettings(_ updated: GameSettings) {
        settings = updated
        settingsStore.save(updated)
    }

    private var fullTourPaywall: some View {
        FullTourPaywallView(
            displayPrice: fullTourStore.displayPrice,
            isLoadingProduct: fullTourStore.phase == .loadingProduct,
            isPurchasing: fullTourStore.phase == .purchasing,
            isRestoring: fullTourStore.phase == .restoring,
            isPending: fullTourStore.phase == .pending,
            errorMessage: fullTourStore.lastIssue?.message,
            onPurchase: {
                Task {
                    await fullTourStore.purchase()
                    if fullTourStore.isFullTourUnlocked {
                        screen = paywallReturnScreen
                    }
                }
            },
            onDismiss: {
                fullTourStore.clearTransientStatus()
                screen = paywallReturnScreen
            },
            onRestore: {
                Task {
                    await fullTourStore.restorePurchases()
                    if fullTourStore.isFullTourUnlocked {
                        screen = paywallReturnScreen
                    }
                }
            },
            onRetryProduct: {
                Task {
                    await fullTourStore.retryLoadingProduct()
                }
            }
        )
        .task {
            if fullTourStore.displayPrice == nil {
                await fullTourStore.retryLoadingProduct()
            }
        }
    }

    private func presentFullTourPaywall(returningTo screen: Screen) {
        guard !fullTourStore.isFullTourUnlocked else {
            self.screen = screen
            return
        }
        paywallReturnScreen = screen
        fullTourStore.clearTransientStatus()
        self.screen = .fullTourPaywall
    }

    private func leaveCampaignResultForMap() {
        if shouldShowLevelTwelveTransition,
           !fullTourStore.isFullTourUnlocked {
            screen = .unlockTransition
        } else {
            screen = .map
        }
    }

    private func canAccess(_ level: LevelDefinition) -> Bool {
        FullTourAccessPolicy.canAccessCampaignLevel(
            level.id,
            hasFullTour: fullTourStore.isFullTourUnlocked
        )
    }

    private func canAccess(_ run: GameRunDefinition) -> Bool {
        switch run.kind {
        case let .campaign(levelID):
            return FullTourAccessPolicy.canAccessCampaignLevel(
                levelID,
                hasFullTour: fullTourStore.isFullTourUnlocked
            )
        case let .stunt(stuntID):
            return FullTourAccessPolicy.canAccessStunt(
                chapter: StuntCatalog.definition(for: stuntID).chapter,
                hasFullTour: fullTourStore.isFullTourUnlocked
            )
        case .rodeo, .bossRush:
            return FullTourAccessPolicy.canAccessEndgame(
                hasFullTour: fullTourStore.isFullTourUnlocked
            )
        }
    }

    private func collectSouvenirs(from result: GameResult) {
        var updated = profile
        for rawID in result.metrics.collectedCollectibleIDs.sorted() {
            guard
                let id = RooBallsSouvenirID(rawValue: rawID),
                updated.collect(id)
            else {
                continue
            }
            if latestCollectedSouvenir == nil {
                latestCollectedSouvenir = RooBallsCollection.all.first {
                    $0.id == id
                }
            }
        }
        profile = updated
        profileStore.save(updated)
    }

    private func updateBonusRecord(
        key: String,
        result: GameResult
    ) {
        var updated = profile
        let current = updated.stuntRecords[key] ?? BonusRunRecord()
        updated.stuntRecords[key] = mergedBonusRecord(
            current,
            result: result
        )
        profile = updated
        profileStore.save(updated)
    }

    private func mergedBonusRecord(
        _ current: BonusRunRecord,
        result: GameResult
    ) -> BonusRunRecord {
        BonusRunRecord(
            completed: current.completed || result.isCleared,
            bestScore: max(current.bestScore, result.score),
            bestCombo: max(current.bestCombo, result.bestCombo),
            bestCatchRate: max(
                current.bestCatchRate,
                result.metrics.catchRate
            )
        )
    }
}
