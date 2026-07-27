import SwiftUI

struct BoomerangLoadoutView: View {
    let profile: PlayerProfile
    let campaign: CampaignProgress
    let hasFullTourAccess: Bool
    let onEquip: (TourBoomerangID) -> Void
    let onOpenFullTour: () -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all.first?.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SunsetGlassPanel {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Roadhouse 鏢架")
                                .font(.system(size: 31, weight: .black, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.paper)
                                .tracking(-0.6)
                                .accessibilityAddTraits(.isHeader)
                            Text("三支都是側向解法。沒有稀有度，也不准偷偷升級。")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.mutedPaper)
                        }
                    }

                    ForEach(TourBoomerangCatalog.all) { definition in
                        loadoutCard(definition)
                    }

                    Button(action: onClose) {
                        Label("回到巡迴地圖", systemImage: "map.fill")
                    }
                    .buttonStyle(ArcadeSecondaryButtonStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private func loadoutCard(
        _ definition: TourBoomerangDefinition
    ) -> some View {
        let progressUnlocked = profile.isBoomerangUnlocked(
            definition.id,
            campaign: campaign
        )
        let purchaseLocked = !FullTourAccessPolicy.canAccessBoomerang(
            unlockChapter: definition.id.unlockChapter,
            hasFullTour: hasFullTourAccess
        )
        let unlocked = progressUnlocked && !purchaseLocked
        let equipped = unlocked
            && profile.equippedBoomerang == definition.id

        return SunsetGlassPanel {
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 14) {
                    TourBoomerangGlyph(id: definition.id)
                        .frame(width: 72, height: 72)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(definition.id.displayName)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)

                        Text(definition.summary)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.mutedPaper)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                    ],
                    spacing: 8
                ) {
                    loadoutStat("鏢速", "×\(formatted(definition.stats.flightSpeed))")
                    loadoutStat("回程曲線", "×\(formatted(definition.stats.returnCurve))")
                    loadoutStat("射程", "×\(formatted(definition.stats.range))")
                    loadoutStat("接鏢區", "\(Int(definition.stats.catchRadius)) pt")
                }

                if equipped {
                    Label("目前使用中", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.amber)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .accessibilityAddTraits(.isSelected)
                } else if purchaseLocked {
                    Button(action: onOpenFullTour) {
                        Label("完整巡迴解鎖", systemImage: "lock.open.fill")
                    }
                    .buttonStyle(ArcadePrimaryButtonStyle())
                } else if unlocked {
                    Button {
                        onEquip(definition.id)
                    } label: {
                        Label("裝備這支鏢", systemImage: "scope")
                    }
                    .buttonStyle(ArcadePrimaryButtonStyle())
                } else {
                    Label(
                        "通過第 \(definition.id.unlockChapter) 章 Boss 解鎖",
                        systemImage: "lock.fill"
                    )
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
            }
        }
        .opacity(unlocked ? 1 : 0.68)
    }

    private func loadoutStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
            Text(value)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.34))
        )
    }

    private func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2)))
    }
}

struct TourBoomerangGlyph: View {
    let id: TourBoomerangID

    private var color: Color {
        switch id {
        case .redgumClassic: Color(bonzoHex: "#E26C45")
        case .hooktail: Color(bonzoHex: "#56A68A")
        case .ironbark: Color(bonzoHex: "#B9BDC5")
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(BonzoViewTheme.ink.opacity(0.44))
            BoomerangShape()
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.72), color],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    BoomerangShape()
                        .stroke(Color.white.opacity(0.28), lineWidth: 1)
                }
                .padding(14)
                .rotationEffect(.degrees(id == .hooktail ? -12 : 5))
        }
        .accessibilityHidden(true)
    }
}

private struct BoomerangShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.06, y: rect.minY + rect.height * 0.18))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.07),
            control1: CGPoint(x: rect.minX + rect.width * 0.20, y: rect.midY),
            control2: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY - rect.height * 0.10)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX - rect.width * 0.05, y: rect.minY + rect.height * 0.12),
            control1: CGPoint(x: rect.maxX - rect.width * 0.30, y: rect.maxY - rect.height * 0.13),
            control2: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.midY)
        )
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.20, y: rect.minY + rect.height * 0.08))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.34),
            control1: CGPoint(x: rect.maxX - rect.width * 0.31, y: rect.midY),
            control2: CGPoint(x: rect.maxX - rect.width * 0.41, y: rect.maxY - rect.height * 0.39)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.19, y: rect.minY + rect.height * 0.12),
            control1: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY - rect.height * 0.40),
            control2: CGPoint(x: rect.minX + rect.width * 0.28, y: rect.midY)
        )
        path.closeSubpath()
        return path
    }
}
