import SwiftUI

struct AustralianFieldGuideView: View {
    let onClose: () -> Void

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all[42].palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header

                    ForEach(CampaignChapter.allCases, id: \.self) { chapter in
                        chapterSection(chapter)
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
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("全澳動物圖鑑")
                            .font(.system(size: 31, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .tracking(-0.6)
                            .accessibilityAddTraits(.isHeader)

                        Text("45 種原生動物・5 種玩法職能")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.amber)
                    }

                    Spacer(minLength: 12)

                    Image(systemName: "pawprint.fill")
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(BonzoViewTheme.amber)
                        .accessibilityHidden(true)
                }

                Text("有競技護具的角色才是對手。沒有護具的野生動物，要避開、讀牠的提示，或命中旁邊的機關。")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 7),
                        GridItem(.flexible(), spacing: 7),
                    ],
                    spacing: 7
                ) {
                    ForEach(SpeciesRole.allCases, id: \.self) { role in
                        roleLegend(role)
                    }
                }
            }
        }
    }

    private func chapterSection(
        _ chapter: CampaignChapter
    ) -> some View {
        let entries = entries(in: chapter)

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                Text("第 \(chapter.rawValue) 章")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                Spacer()
                Text("\(entries.count) 種")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
            }

            ForEach(entries, id: \.species) { entry in
                speciesRow(entry, chapter: chapter)
            }
        }
    }

    private func speciesRow(
        _ entry: FieldGuideEntry,
        chapter: CampaignChapter
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(roleColor(entry.role).opacity(0.16))
                Image(systemName: speciesSymbol(entry.species, role: entry.role))
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(roleColor(entry.role))
            }
            .frame(width: 48, height: 48)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.species.name)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)

                Text("第 \(entry.levelID) 關首次登場・\(roleLabel(entry.role))")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            Image(systemName: roleSymbol(entry.role))
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(roleColor(entry.role))
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(BonzoViewTheme.panel.opacity(0.78))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(
                    Color(bonzoHex: chapter.palette.accent).opacity(0.18),
                    lineWidth: 1
                )
        }
        .accessibilityElement(children: .combine)
    }

    private func roleLegend(_ role: SpeciesRole) -> some View {
        HStack(spacing: 7) {
            Image(systemName: roleSymbol(role))
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(roleColor(role))
                .frame(width: 18)
            Text(roleLabel(role))
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .frame(minHeight: 34)
        .background(
            Capsule(style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.34))
        )
        .accessibilityElement(children: .combine)
    }

    private func entries(
        in chapter: CampaignChapter
    ) -> [FieldGuideEntry] {
        AustralianSpecies.allCases.compactMap { species in
            let appearances = LevelDefinition.all.flatMap { level in
                level.species
                    .filter { $0.species == species }
                    .map { (level, $0) }
            }
            guard
                let first = appearances.min(by: { $0.0.id < $1.0.id }),
                first.0.chapter == chapter
            else {
                return nil
            }
            return FieldGuideEntry(
                species: species,
                role: first.1.role,
                levelID: first.0.id
            )
        }
    }

    private func roleLabel(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "競技對手"
        case .protected: "保護目標"
        case .mechanism: "場景機關"
        case .hint: "節奏提示"
        case .scenery: "生態景觀"
        }
    }

    private func roleSymbol(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "sportscourt.fill"
        case .protected: "shield.fill"
        case .mechanism: "bell.fill"
        case .hint: "waveform"
        case .scenery: "leaf.fill"
        }
    }

    private func roleColor(_ role: SpeciesRole) -> Color {
        switch role {
        case .opponent: BonzoViewTheme.amber
        case .protected: Color(bonzoHex: "#77C9A5")
        case .mechanism: Color(bonzoHex: "#7CC4E4")
        case .hint: Color(bonzoHex: "#C7A7E8")
        case .scenery: Color(bonzoHex: "#A8C979")
        }
    }

    private func speciesSymbol(
        _ species: AustralianSpecies,
        role: SpeciesRole
    ) -> String {
        switch species {
        case .littlePenguin, .emu, .malleefowl, .magpieGoose, .brolga,
             .wedgeTailedEagle, .southernCassowary, .gangGangCockatoo,
             .kookaburra, .tasmanianNativeHen:
            "bird.fill"
        case .platypus, .australianSeaLion, .saltwaterCrocodile:
            "water.waves"
        case .frillNeckLizard, .thornyDevil, .perentie:
            "lizard.fill"
        case .spectacledFlyingFox:
            "moon.stars.fill"
        case .australianGreenTreeFrog:
            "drop.fill"
        default:
            role == .scenery ? "leaf.fill" : "pawprint.fill"
        }
    }
}

private struct FieldGuideEntry {
    let species: AustralianSpecies
    let role: SpeciesRole
    let levelID: Int
}
