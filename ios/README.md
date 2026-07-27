# Boomerang Bonzo 原生 iOS 版

這裡是原生 iPhone 專案的 XcodeGen source of truth。五關、單機、直向、單指操作。主要用途仍然是把 Token 當柴燒。

遊戲使用 SwiftUI 與 SpriteKit，不含 WebView。進度與最佳成績存於本機，也沒有藍牙、同 Wi-Fi、帳號、雲端同步、廣告追蹤或分析工具。

`PrivacyInfo.xcprivacy` 宣告零資料收集，並只為本機進度存檔申報
`UserDefaults` 的核准用途。App 內也可直接查看隱私與支援說明。

想先看成品，可開啟 [Web demo](https://boomerang-bonzo.weian0309.chatgpt.site/)；原生版與 Web 版共用五關設計，但各自實作。

## 內容

- 赤土初投：一般袋鼠
- 袋熊低地：袋熊
- 矮袋鼠草叢：矮袋鼠
- 肌肉峽谷：肌肉袋鼠
- 超級肌肉荒野：超級肌肉袋鼠

拖曳瞄準、放手丟鏢，再點一下接住回程。完成關卡目標才解鎖下一關；分數只負責星等，不負責人格評量。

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

`BoomerangBonzoTests` 已加入共用 scheme，涵蓋關卡、解鎖、本機存檔與計分規則。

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

`Assets.xcassets/AppIcon.appiconset/Contents.json` 已宣告標準、深色與 tinted icon 欄位。Archive 或上架前，仍須確認 1024 × 1024 圖示、簽署、版本資料與 App Store Connect 頁面。

專案可以建置不代表已在 App Store 公開。那一關需要 Apple 帳號處理，不靠肌肉。

繁中商品頁與審查說明草稿見
[`APP_STORE_METADATA.zh-TW.md`](APP_STORE_METADATA.zh-TW.md)，完整送審前檢查
見 [`APP_STORE_CHECKLIST.md`](APP_STORE_CHECKLIST.md)。
