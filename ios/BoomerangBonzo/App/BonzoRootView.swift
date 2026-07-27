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
    }

    private let progressStore = CampaignProgressStore()
    private let profileStore = PlayerProfileStore()
    private let settingsStore = GameSettingsStore()

    @State private var screen: Screen = .map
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

    var body: some View {
        Group {
            switch screen {
            case .map:
                mapScreen
            case .collection:
                RooBallsCollectionView(
                    profile: profile,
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
                    profile: profile,
                    campaign: progress,
                    onEquip: equipBoomerang,
                    onClose: {
                        screen = .map
                    }
                )
            case .settings:
                GameSettingsView(
                    settings: settings,
                    onSave: saveSettings,
                    onClose: {
                        screen = .map
                    }
                )
            case .bonusModes:
                BonusModesView(
                    campaign: progress,
                    profile: profile,
                    onSelect: startBonusRun,
                    onClose: {
                        screen = .map
                    }
                )
            case .briefing:
                LevelBriefingView(
                    level: activeLevel,
                    record: progress.record(for: activeLevel.id),
                    equippedBoomerang: profile.equippedBoomerang,
                    onStart: {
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
                    boomerangID: profile.equippedBoomerang,
                    boomerangStats: TourBoomerangCatalog
                        .definition(for: profile.equippedBoomerang)
                        .stats,
                    settings: effectiveGameSettings,
                    collectedSouvenirs: profile.collectedSouvenirs,
                    roadBadgeCount: progress.earnedBadgeCount,
                    onFinish: handleResult,
                    onExit: {
                        screen = isCampaignRun ? .map : .bonusModes
                    }
                )
                .id(runIdentity)
            case .result:
                resultScreen
            }
        }
        .animation(
            settings.reduceMotion || systemReduceMotion
                ? nil
                : .easeInOut(duration: 0.22),
            value: screen
        )
        .statusBarHidden(true)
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
                        onNext: nextAction,
                        onRetry: {
                            screen = .playing
                        },
                        onMap: {
                            screen = .map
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
            profile: profile,
            onSelect: { level in
                activeLevel = level
                activeRun = .campaign(level)
                screen = .briefing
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
        guard
            latestResult?.isCleared == true,
            let next = LevelDefinition.level(id: activeLevel.id + 1)
        else {
            return nil
        }
        return {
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

    private var runIdentity: String {
        switch activeRun.kind {
        case let .campaign(levelID): "campaign-\(levelID)"
        case let .stunt(id): "stunt-\(id.rawValue)"
        case .rodeo: "rodeo"
        case .bossRush: "boss-rush"
        }
    }

    private func startBonusRun(_ run: GameRunDefinition) {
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
        var updated = profile
        guard updated.equip(id, campaign: progress) else { return }
        profile = updated
        profileStore.save(updated)
    }

    private func saveSettings(_ updated: GameSettings) {
        settings = updated
        settingsStore.save(updated)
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
