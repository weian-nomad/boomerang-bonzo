# Boomerang Bonzo 原生 iOS 版

這裡是原生 iPhone 專案的 XcodeGen source of truth。九章、54 個主關、單機、直向、單指操作。主要用途仍然是把 Token 當柴燒。

遊戲使用 SwiftUI 與 SpriteKit，不含 WebView。進度與最佳成績存於本機，也沒有藍牙、同 Wi-Fi、帳號、雲端同步、廣告追蹤或分析工具。

`PrivacyInfo.xcprivacy` 宣告零資料收集，並只為本機進度存檔申報
`UserDefaults` 的核准用途。App 內也可直接查看隱私與支援說明。

Web demo 維持原本五關，不包含這版新增的澳洲巡迴內容。

## 內容

- 九章 × 六關，另有 18 個特技關、Rodeo Run 與 Boss Rush
- 45 種原生動物分成競技對手、保護、機關、提示與景觀五種職能
- 舊 v1.0 關卡 1–5 的紀錄會遷移成第一章道路徽章，不會清除既有成績
- 27 個金色「袋鼠蛋蛋／Roo Balls」是不可消耗的紀念品開瓶器收藏
- Redgum Classic、Hooktail、Ironbark 是無升級、無稀有度的側向鏢
- 每關三枚道路徽章，共 162 枚；只解鎖外觀，不影響主線能力

向後拖曳瞄準、放手丟鏢；鏢回到畫面底部時左右滑動 Bonzo 接住。命中分數先暫存在本鏢，接住才入帳。章節只由上一章 Boss 解鎖，不用徽章卡進度。

## 需求

- Xcode 26 或更新版本
- XcodeGen 2.45 或更新版本
- iOS 17 或更新版本

App 僅支援 iPhone 與直向畫面，專案使用 Swift 6。儲存庫不含開發團隊、憑證或 provisioning profile。

## 產生 Xcode 專案

在 `ios/` 目錄執行：

```bash
xcodegen generate
```

產生的 `BoomerangBonzo.xcodeproj` 是本機輸出，已列入忽略清單。

## 模擬器建置

先查看可用的 iPhone 模擬器：

```bash
xcrun simctl list devices available
xcodebuild \
  -project BoomerangBonzo.xcodeproj \
  -scheme BoomerangBonzo \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## 測試

`BoomerangBonzoTests` 已加入共用 scheme，涵蓋 54 關資料完整性、v2→v3 存檔遷移、道路徽章、不可消耗收藏、三支側向鏢、暫存計分、空間接鏢、Frenzy 與額外模式規則。

```bash
xcodebuild \
  -project BoomerangBonzo.xcodeproj \
  -scheme BoomerangBonzo \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO \
  test
```

## 安裝到 iPhone

先以傳輸線連接並解鎖 iPhone，在手機上信任這台 Mac。接著於 Xcode 選取該裝置與自己的開發團隊，按下 Run。

若使用命令列，將團隊識別碼放在執行環境，不要寫進專案：

```bash
xcodebuild \
  -project BoomerangBonzo.xcodeproj \
  -scheme BoomerangBonzo \
  -destination 'generic/platform=iOS' \
  DEVELOPMENT_TEAM="$IOS_DEVELOPMENT_TEAM" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates \
  build
```

`IOS_DEVELOPMENT_TEAM` 必須由目前的 shell 或 CI secret store 提供。不要把值寫入 `project.yml`、build settings、log 或提交內容。

## App Store 準備

`Assets.xcassets/AppIcon.appiconset/Contents.json` 只提供標準 1024 × 1024 圖示；深色與 tinted 版本交由 iOS 自動產生。Archive 或上架前，仍須確認圖示、簽署、版本資料與 App Store Connect 頁面。

專案可以建置不代表已在 App Store 公開。那一關需要 Apple 帳號處理，不靠肌肉。

繁中商品頁與審查說明草稿見
[`APP_STORE_METADATA.zh-TW.md`](APP_STORE_METADATA.zh-TW.md)，完整送審前檢查
見 [`APP_STORE_CHECKLIST.md`](APP_STORE_CHECKLIST.md)。
