import SwiftUI

struct GameSettingsView: View {
    @State private var settings: GameSettings
    let onSave: (GameSettings) -> Void
    let onClose: () -> Void

    init(
        settings: GameSettings,
        onSave: @escaping (GameSettings) -> Void,
        onClose: @escaping () -> Void
    ) {
        _settings = State(initialValue: settings)
        self.onSave = onSave
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all.first?.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SunsetGlassPanel {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("遊戲設定")
                                .font(.system(size: 31, weight: .black, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.paper)
                                .accessibilityAddTraits(.isHeader)
                            Text("讓荒謬留下。把不舒服的部分拿掉。")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.mutedPaper)
                        }
                    }

                    SunsetGlassPanel {
                        VStack(spacing: 4) {
                            settingToggle(
                                "震動",
                                subtitle: "命中、回程與接鏢回饋",
                                value: $settings.hapticsEnabled
                            )
                            settingToggle(
                                "減少動態效果",
                                subtitle: "關閉鏡頭震動與大幅旋轉",
                                value: $settings.reduceMotion
                            )
                            settingToggle(
                                "高對比弱點",
                                subtitle: "用粗框與圖形標記，不只靠顏色",
                                value: $settings.highContrastWeakpoints
                            )
                            settingToggle(
                                "擴大接鏢區",
                                subtitle: "普通與 Perfect 接鏢範圍都稍微放寬",
                                value: $settings.expandedCatchAssist
                            )
                            settingToggle(
                                "失接慢動作回放",
                                subtitle: "用短暫慢動作顯示差在哪裡",
                                value: $settings.slowMotionMissReplay
                            )
                        }
                    }

                    SunsetGlassPanel {
                        VStack(alignment: .leading, spacing: 18) {
                            volumeSlider(
                                title: "音效",
                                value: $settings.effectsVolume
                            )
                            volumeSlider(
                                title: "音樂",
                                value: $settings.musicVolume
                            )
                        }
                    }

                    Button {
                        onSave(settings)
                        onClose()
                    } label: {
                        Label("儲存並返回", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(ArcadePrimaryButtonStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private func settingToggle(
        _ title: String,
        subtitle: String,
        value: Binding<Bool>
    ) -> some View {
        Toggle(isOn: value) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(subtitle)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
            }
        }
        .tint(BonzoViewTheme.amber)
        .padding(.vertical, 10)
    }

    private func volumeSlider(
        title: String,
        value: Binding<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                Spacer()
                Text("\(Int((value.wrappedValue * 100).rounded()))%")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
            }
            Slider(value: value, in: 0...1, step: 0.05)
                .tint(BonzoViewTheme.amber)
        }
    }
}
