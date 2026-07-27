import SwiftUI

struct BonzoRootView: View {
    private enum Screen {
        case map
        case briefing
        case playing
        case result
    }

    private let store = CampaignProgressStore()

    @State private var screen: Screen = .map
    @State private var progress = CampaignProgressStore().load()
    @State private var activeLevel = LevelDefinition.all[0]
    @State private var latestResult: GameResult?

    var body: some View {
        Group {
            switch screen {
            case .map:
                CampaignMapView(progress: progress) { level in
                    activeLevel = level
                    screen = .briefing
                }
            case .briefing:
                LevelBriefingView(
                    level: activeLevel,
                    record: progress.record(for: activeLevel.id),
                    onStart: {
                        screen = .playing
                    },
                    onBack: {
                        screen = .map
                    }
                )
            case .playing:
                GameHostView(
                    level: activeLevel,
                    onFinish: handleResult,
                    onExit: {
                        screen = .map
                    }
                )
                .id(activeLevel.id)
            case .result:
                resultScreen
            }
        }
        .animation(.easeInOut(duration: 0.22), value: screen)
        .statusBarHidden(true)
    }

    @ViewBuilder
    private var resultScreen: some View {
        if let latestResult {
            ZStack {
                SunsetBackdrop(palette: activeLevel.palette)
                ResultOverlayView(
                    result: latestResult,
                    level: activeLevel,
                    onNext: nextAction,
                    onRetry: {
                        screen = .playing
                    },
                    onMap: {
                        screen = .map
                    }
                )
            }
        } else {
            CampaignMapView(progress: progress) { level in
                activeLevel = level
                screen = .briefing
            }
        }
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
            latestResult = nil
            screen = .briefing
        }
    }

    private func handleResult(_ result: GameResult) {
        var updated = progress
        updated.recordResult(
            levelID: result.levelID,
            score: result.score,
            cleared: result.isCleared
        )
        progress = updated
        store.save(updated)
        latestResult = result
        screen = .result
    }
}
