import SwiftUI

struct FullTourPaywallView: View {
    let displayPrice: String?
    let isLoadingProduct: Bool
    let isPurchasing: Bool
    let isRestoring: Bool
    let isPending: Bool
    let errorMessage: String?
    let isOffline: Bool
    let onPurchase: () -> Void
    let onDismiss: () -> Void
    let onRestore: () -> Void
    let onRetryProduct: () -> Void

    init(
        displayPrice: String?,
        isLoadingProduct: Bool = false,
        isPurchasing: Bool = false,
        isRestoring: Bool = false,
        isPending: Bool = false,
        errorMessage: String? = nil,
        isOffline: Bool = false,
        onPurchase: @escaping () -> Void,
        onDismiss: @escaping () -> Void,
        onRestore: @escaping () -> Void,
        onRetryProduct: @escaping () -> Void = {}
    ) {
        self.displayPrice = displayPrice
        self.isLoadingProduct = isLoadingProduct
        self.isPurchasing = isPurchasing
        self.isRestoring = isRestoring
        self.isPending = isPending
        self.errorMessage = errorMessage
        self.isOffline = isOffline
        self.onPurchase = onPurchase
        self.onDismiss = onDismiss
        self.onRestore = onRestore
        self.onRetryProduct = onRetryProduct
    }

    private let features = [
        FullTourFeature(
            symbol: "map.fill",
            title: "第 3–9 章",
            detail: "共 42 個主關"
        ),
        FullTourFeature(
            symbol: "crown.fill",
            title: "7 場新 Boss",
            detail: "一路打到全澳總決賽"
        ),
        FullTourFeature(
            symbol: "flag.checkered",
            title: "14 個進階特技關",
            detail: "反彈、風場與保護動物挑戰"
        ),
        FullTourFeature(
            symbol: "scope",
            title: "Hooktail 與 Ironbark",
            detail: "兩款進階迴力鏢"
        ),
        FullTourFeature(
            symbol: "shippingbox.fill",
            title: "剩餘 21 個收藏",
            detail: "袋鼠蛋蛋開瓶器紀念品"
        ),
        FullTourFeature(
            symbol: "timer",
            title: "Rodeo Run",
            detail: "三分鐘計分模式"
        ),
        FullTourFeature(
            symbol: "bolt.fill",
            title: "Boss Rush",
            detail: "九王連戰"
        ),
        FullTourFeature(
            symbol: "wrench.and.screwdriver.fill",
            title: "同一戰役後續更新",
            detail: "包含未來修正與內容更新"
        ),
    ]

    private var resolvedDisplayPrice: String? {
        guard let displayPrice else {
            return nil
        }

        let trimmed = displayPrice.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var resolvedErrorMessage: String? {
        guard let errorMessage else {
            return nil
        }

        let trimmed = errorMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var canPurchase: Bool {
        resolvedDisplayPrice != nil
            && !isLoadingProduct
            && !isPurchasing
            && !isRestoring
            && !isPending
            && !isOffline
    }

    private var canRestore: Bool {
        !isPurchasing && !isRestoring && !isPending && !isOffline
    }

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: CampaignChapter.tasmania.palette)

            paywallContent
        }
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(isPurchasing || isRestoring)
    }

    private var paywallContent: some View {
        ScrollView {
            VStack(spacing: 18) {
                routeTicket

                SunsetGlassPanel {
                    VStack(alignment: .leading, spacing: 20) {
                        titleBlock

                        Divider()
                            .overlay(Color.white.opacity(0.14))

                        featureList

                        statusMessage

                        actions

                        Text("支援家庭共享，遊戲進度各自保存。")
                            .font(.system(.footnote, design: .rounded, weight: .semibold))
                            .foregroundStyle(BonzoViewTheme.mutedPaper)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 36)
        }
        .scrollIndicators(.hidden)
    }

    private var routeTicket: some View {
        VStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(BonzoViewTheme.panel.opacity(0.92))
                Circle()
                    .stroke(BonzoViewTheme.amber.opacity(0.9), lineWidth: 3)
                    .padding(5)
                Circle()
                    .trim(from: 0.08, to: 0.92)
                    .stroke(
                        Color.white.opacity(0.34),
                        style: StrokeStyle(lineWidth: 2, dash: [3, 5])
                    )
                    .rotationEffect(.degrees(-24))
                    .padding(12)

                Image(systemName: "map.fill")
                    .font(.system(size: 34, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
            }
            .frame(width: 92, height: 92)
            .shadow(color: BonzoViewTheme.ink.opacity(0.36), radius: 16, y: 9)

            Text("下一站：塔斯馬尼亞")
                .font(.system(.caption, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .padding(.horizontal, 13)
                .frame(minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(BonzoViewTheme.eucalyptus.opacity(0.86))
                )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("下一站，塔斯馬尼亞")
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("完整澳洲巡迴")
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.7)
                .accessibilityAddTraits(.isHeader)

            Text("一次購買，永久解鎖")
                .font(.system(.title3, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.amber)

            Text("前 12 關仍可永久重玩。這一筆只解鎖其餘公路。")
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var featureList: some View {
        VStack(spacing: 0) {
            ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                FullTourFeatureRow(feature: feature)

                if index < features.count - 1 {
                    Divider()
                        .overlay(Color.white.opacity(0.09))
                        .padding(.leading, 44)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.30))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var statusMessage: some View {
        if isPending {
            FullTourStatusMessage(
                symbol: "clock.badge.checkmark",
                title: "購買正在等待核准",
                detail: "App Store 完成核准後會自動解鎖。現在可以先回地圖，不需要重複購買。",
                tint: BonzoViewTheme.amber
            )
        } else if isOffline {
            FullTourStatusMessage(
                symbol: "wifi.slash",
                title: "目前沒有網路",
                detail: "連上 App Store 後即可購買或恢復；已解鎖內容仍可離線玩。",
                tint: BonzoViewTheme.amber
            )
        } else if let resolvedErrorMessage {
            FullTourStatusMessage(
                symbol: "exclamationmark.triangle.fill",
                title: "這次沒有完成",
                detail: resolvedErrorMessage,
                tint: Color(red: 0.98, green: 0.52, blue: 0.36)
            )
        } else if isLoadingProduct, resolvedDisplayPrice == nil {
            FullTourStatusMessage(
                symbol: "arrow.triangle.2.circlepath",
                title: "正在取得 App Store 價格",
                detail: "價格載入後才能購買；前 12 關與目前進度不受影響。",
                tint: BonzoViewTheme.amber,
                showsProgress: true
            )
        } else if resolvedDisplayPrice == nil {
            FullTourStatusMessage(
                symbol: "cart.badge.questionmark",
                title: "暫時讀不到 App Store 價格",
                detail: "前 12 關仍可遊玩。連上 App Store 後再開啟完整巡迴。",
                tint: BonzoViewTheme.amber
            )
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if resolvedDisplayPrice == nil,
               !isLoadingProduct,
               !isPending {
                Button(action: onRetryProduct) {
                    Label(
                        "重新取得 App Store 價格",
                        systemImage: "arrow.clockwise"
                    )
                }
                .buttonStyle(ArcadePrimaryButtonStyle())
                .disabled(isPurchasing || isRestoring || isOffline)
            } else {
                Button(action: onPurchase) {
                    HStack(spacing: 10) {
                        if isPurchasing {
                            ProgressView()
                                .tint(BonzoViewTheme.ink)
                                .accessibilityHidden(true)
                        } else {
                            Image(systemName: "lock.open.fill")
                        }

                        Text(purchaseButtonTitle)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.78)
                    }
                }
                .buttonStyle(ArcadePrimaryButtonStyle())
                .disabled(!canPurchase)
                .accessibilityIdentifier("full-tour-purchase-button")
                .accessibilityHint(purchaseAccessibilityHint)
            }

            Button(action: onDismiss) {
                Label("稍後再說", systemImage: "map")
            }
            .buttonStyle(ArcadeSecondaryButtonStyle())
            .disabled(isPurchasing || isRestoring)
            .accessibilityHint("回到地圖，免費關卡仍可重玩")

            Button(action: onRestore) {
                HStack(spacing: 10) {
                    if isRestoring {
                        ProgressView()
                            .tint(BonzoViewTheme.paper)
                            .accessibilityHidden(true)
                    }

                    Text(isRestoring ? "正在恢復購買…" : "恢復購買")
                }
                .font(.system(.body, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.paper)
                .frame(maxWidth: .infinity, minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!canRestore)
            .opacity(canRestore ? 1 : 0.5)
            .accessibilityHint(
                isOffline
                    ? "連上 App Store 後即可恢復購買"
                    : "從 App Store 重新取得已購買的完整巡迴"
            )
        }
    }

    private var purchaseButtonTitle: String {
        if isPurchasing {
            return "正在向 App Store 購買…"
        }
        if isPending {
            return "等待 App Store 核准…"
        }

        guard let resolvedDisplayPrice else {
            return isLoadingProduct
                ? "正在取得 App Store 價格…"
                : "App Store 價格尚未載入"
        }

        return "解鎖完整巡迴・\(resolvedDisplayPrice)"
    }

    private var purchaseAccessibilityHint: String {
        if isOffline {
            return "連上 App Store 後即可購買"
        }
        if resolvedDisplayPrice == nil {
            return "App Store 價格載入後即可購買"
        }
        return "向 App Store 購買一次性永久解鎖"
    }
}

private struct FullTourFeature: Identifiable {
    let symbol: String
    let title: String
    let detail: String

    var id: String {
        title
    }
}

private struct FullTourFeatureRow: View {
    let feature: FullTourFeature

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: feature.symbol)
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(feature.title)
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(feature.detail)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}

private struct FullTourStatusMessage: View {
    let symbol: String
    let title: String
    let detail: String
    let tint: Color
    var showsProgress = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if showsProgress {
                ProgressView()
                    .tint(tint)
                    .frame(width: 24, height: 24)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(tint)
                    .frame(width: 24, height: 24)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(detail)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(tint.opacity(0.11))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(tint.opacity(0.30), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct FullTourPaywallViewPreviews: PreviewProvider {
    static var previews: some View {
        FullTourPaywallView(
            displayPrice: nil,
            isLoadingProduct: true,
            onPurchase: {},
            onDismiss: {},
            onRestore: {}
        )
        .previewDisplayName("商品載入中")
    }
}
