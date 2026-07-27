import SwiftUI

struct RooBallsCollectionView: View {
    let profile: PlayerProfile
    let onClose: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all.last?.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    milestones

                    ForEach(1...9, id: \.self) { chapter in
                        chapterShelf(chapter)
                    }

                    if profile.souvenirCount == RooBallsCollection.all.count {
                        hiddenEnding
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

    private var header: some View {
        SunsetGlassPanel {
            HStack(spacing: 16) {
                RooBallsSouvenirView(
                    definition: RooBallsCollection.all.last!,
                    isCollected: profile.souvenirCount == RooBallsCollection.all.count,
                    size: 74
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text("袋鼠蛋蛋紀念品櫃")
                        .font(.system(size: 29, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .tracking(-0.6)
                        .accessibilityAddTraits(.isHeader)

                    Text("\(profile.souvenirCount)／27")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.amber)
                        .monospacedDigit()

                    Text("只收藏，不消耗。Roadhouse 終於守住了底線。")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var milestones: some View {
        SunsetGlassPanel {
            VStack(alignment: .leading, spacing: 10) {
                Text("收藏里程")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)

                milestone(count: 3, label: "金屬「叮」接鏢聲")
                milestone(count: 9, label: "瓶蓋命中特效")
                milestone(count: 18, label: "毛袋鏢尾吊飾")
                milestone(count: 27, label: "金色開瓶器鏢外觀＋隱藏結尾")
            }
        }
    }

    private func milestone(count: Int, label: String) -> some View {
        let unlocked = profile.souvenirCount >= count
        return HStack(spacing: 9) {
            Image(systemName: unlocked ? "checkmark.seal.fill" : "lock.fill")
                .foregroundStyle(unlocked ? BonzoViewTheme.amber : BonzoViewTheme.mutedPaper)
                .frame(width: 22)
            Text("\(count) 個")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .frame(width: 44, alignment: .leading)
            Text(label)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(
                    unlocked ? BonzoViewTheme.paper : BonzoViewTheme.mutedPaper
                )
        }
        .accessibilityElement(children: .combine)
    }

    private func chapterShelf(_ chapter: Int) -> some View {
        let souvenirs = RooBallsCollection.all.filter { $0.chapter == chapter }
        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("第 \(chapter) 章")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                Spacer()
                Text("\(souvenirs.filter { profile.collectedSouvenirs.contains($0.id) }.count)／3")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(souvenirs) { souvenir in
                    let collected = profile.collectedSouvenirs.contains(souvenir.id)
                    VStack(spacing: 8) {
                        RooBallsSouvenirView(
                            definition: souvenir,
                            isCollected: collected,
                            size: 72
                        )
                        Text(collected ? souvenir.tag : "？？？")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(
                                collected
                                    ? BonzoViewTheme.paper
                                    : BonzoViewTheme.mutedPaper
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112)
                    .background(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .fill(BonzoViewTheme.panel.opacity(collected ? 0.82 : 0.48))
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(
                                collected
                                    ? Color(bonzoHex: souvenir.enamelHex).opacity(0.52)
                                    : Color.white.opacity(0.08),
                                lineWidth: 1
                            )
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        collected
                            ? "已收藏，\(souvenir.tag) 袋鼠蛋蛋開瓶器"
                            : "尚未收藏，第 \(souvenir.levelID) 關"
                    )
                }
            }
        }
    }

    private var hiddenEnding: some View {
        SunsetGlassPanel {
            VStack(alignment: .leading, spacing: 13) {
                Text("隱藏結尾・Roadhouse 打烊")
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .accessibilityAddTraits(.isHeader)

                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(bonzoHex: "#193E3A"),
                                    Color(bonzoHex: "#D49D3E"),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    Circle()
                        .fill(Color(bonzoHex: "#F4D46A"))
                        .frame(width: 72, height: 72)
                        .offset(x: 90, y: -24)

                    TourBoomerangGlyph(id: .redgumClassic)
                        .frame(width: 90, height: 90)
                        .saturation(0.4)
                        .overlay {
                            Color(bonzoHex: "#F2C34B")
                                .blendMode(.color)
                                .clipShape(Circle())
                        }
                        .rotationEffect(.degrees(-18))

                    VStack {
                        Spacer()
                        Text("27 個開瓶器排好。Bonzo 終於打開一瓶汽水。")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .multilineTextAlignment(.center)
                            .padding(12)
                            .frame(maxWidth: .infinity)
                            .background(BonzoViewTheme.ink.opacity(0.72))
                    }
                }
                .frame(height: 190)

                Text("全澳巡迴結束。袋鼠敬禮，鏢回手上，沒有任何動物需要為這個笑話負責。")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct RooBallsSouvenirView: View {
    let definition: RooBallsSouvenirDefinition
    let isCollected: Bool
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Circle()
                .fill(BonzoViewTheme.ink.opacity(0.54))

            pouch
                .opacity(isCollected ? 1 : 0.26)
                .saturation(isCollected ? 1 : 0)

            if !isCollected {
                Image(systemName: "questionmark")
                    .font(.system(size: size * 0.27, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var pouch: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(bonzoHex: "#F9D472"),
                            Color(bonzoHex: "#B8741E"),
                            Color(bonzoHex: "#6F401C"),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    Canvas { context, canvasSize in
                        for index in 0..<12 {
                            let x = canvasSize.width
                                * (0.12 + CGFloat((index * 7) % 10) / 13)
                            let y = canvasSize.height
                                * (0.12 + CGFloat((index * 11) % 12) / 15)
                            var hair = Path()
                            hair.move(to: CGPoint(x: x, y: y))
                            hair.addLine(
                                to: CGPoint(
                                    x: x + (index.isMultiple(of: 2) ? 2 : -2),
                                    y: y + 4
                                )
                            )
                            context.stroke(
                                hair,
                                with: .color(.white.opacity(0.19)),
                                lineWidth: 0.8
                            )
                        }
                    }
                    .clipShape(Capsule(style: .continuous))
                }
                .frame(width: size * 0.43, height: size * 0.52)
                .offset(y: size * 0.11)

            KangarooOpenerShape()
                .stroke(
                    LinearGradient(
                        colors: [.white, Color(bonzoHex: "#A9ADB5")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(
                        lineWidth: max(1.7, size * 0.038),
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: size * 0.35, height: size * 0.33)
                .offset(x: -size * 0.03, y: -size * 0.27)

            RoundedRectangle(cornerRadius: size * 0.03, style: .continuous)
                .fill(Color(bonzoHex: definition.enamelHex))
                .frame(width: size * 0.29, height: size * 0.16)
                .overlay {
                    Text("AUSSIE")
                        .font(.system(
                            size: max(4.5, size * 0.058),
                            weight: .black,
                            design: .rounded
                        ))
                        .foregroundStyle(.white)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.03)
                        .stroke(Color.white.opacity(0.55), lineWidth: 0.7)
                }
                .rotationEffect(.degrees(8))
                .offset(x: size * 0.28, y: size * 0.10)

            Capsule()
                .fill(Color(bonzoHex: definition.strapHex))
                .frame(width: size * 0.08, height: size * 0.35)
                .rotationEffect(.degrees(-18))
                .offset(x: -size * 0.25, y: size * 0.04)
        }
    }
}

private struct KangarooOpenerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        path.addEllipse(
            in: CGRect(
                x: w * 0.34,
                y: h * 0.02,
                width: w * 0.28,
                height: h * 0.28
            )
        )
        path.move(to: CGPoint(x: w * 0.49, y: h * 0.31))
        path.addCurve(
            to: CGPoint(x: w * 0.60, y: h * 0.68),
            control1: CGPoint(x: w * 0.42, y: h * 0.41),
            control2: CGPoint(x: w * 0.43, y: h * 0.57)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.91, y: h * 0.95),
            control1: CGPoint(x: w * 0.70, y: h * 0.77),
            control2: CGPoint(x: w * 0.81, y: h * 0.86)
        )
        path.move(to: CGPoint(x: w * 0.45, y: h * 0.43))
        path.addLine(to: CGPoint(x: w * 0.18, y: h * 0.60))
        path.addLine(to: CGPoint(x: w * 0.03, y: h * 0.88))
        path.move(to: CGPoint(x: w * 0.51, y: h * 0.25))
        path.addLine(to: CGPoint(x: w * 0.41, y: h * 0.03))
        path.move(to: CGPoint(x: w * 0.56, y: h * 0.26))
        path.addLine(to: CGPoint(x: w * 0.67, y: h * 0.04))
        path.move(to: CGPoint(x: w * 0.55, y: h * 0.65))
        path.addLine(to: CGPoint(x: w * 0.34, y: h * 0.96))
        path.move(to: CGPoint(x: w * 0.61, y: h * 0.68))
        path.addLine(to: CGPoint(x: w * 0.66, y: h * 0.99))
        return path
    }
}
