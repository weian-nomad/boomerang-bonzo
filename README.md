# 鏢袋啦！Boomerang Bonzo

一款原生 iPhone 五關單機廢物遊戲。用途很單純：把 Token 當柴燒，認真做一件沒有要解決任何問題的事。

正式遊玩版本使用 SwiftUI 與 SpriteKit，不是把網頁塞進 App。另有一份 [Web demo](https://boomerang-bonzo.weian0309.chatgpt.site/) 方便直接試玩。

![原生 iOS 關卡地圖](docs/screenshots/campaign-map.png)

## 專案狀態

- Lifecycle：prototype
- Source of truth：此儲存庫
- 原生版：iPhone、直向、iOS 17 以上
- Web 版：手機優先，首次完整載入後可離線重開

## 玩法

單指拖曳瞄準，放手丟鏢。去程可以誘出空檔，回程負責收工；鏢飛回底部時點一下接住，再丟下一支。

- 五關依序遇上一般袋鼠、袋熊、矮袋鼠、肌肉袋鼠與超級肌肉袋鼠
- 每關都有目標；完成才解鎖下一關，分數只用來結算一至三顆星
- 同一支鏢的去程與回程都算，一鏢可以連續處理多個目標
- 接鏢可延續連段，累積能量會觸發 6 秒沙塵暴
- 關卡進度與最佳成績只存在這台裝置

所有角色都是玩具感卡通動物。牠們只會轉圈、帽子飛走，再若無其事地回來。

## 五位荒野同事

| 關卡 | 角色 | 麻煩 |
| --- | --- | --- |
| 赤土初投 | 一般袋鼠 | 最普通，也最有意見 |
| 袋熊低地 | 袋熊 | 去程翻面，回程收工 |
| 矮袋鼠草叢 | 矮袋鼠 | 草叢先抖，落點才出現 |
| 肌肉峽谷 | 肌肉袋鼠 | 正面擺姿勢，回程繞過去 |
| 超級肌肉荒野 | 超級肌肉袋鼠 | 五格自信，一條多餘腰帶 |

## 單機就是單機

本專案沒有藍牙、同 Wi-Fi 連線、多人模式、帳號、雲端同步、廣告追蹤或分析工具。原生版不需要網路；Web demo 完整載入一次後可離線重開。

## iOS 原生版

需求：

- Xcode 26 或更新版本
- XcodeGen 2.45 或更新版本
- iOS 17 或更新版本

```bash
cd ios
xcodegen generate
xcodebuild \
  -project BoomerangBonzo.xcodeproj \
  -scheme BoomerangBonzo \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

實機簽署、測試與安裝方式見 [`ios/README.md`](ios/README.md)。簽署資料不放進儲存庫。

上架前資料：

- [`PRIVACY.md`](PRIVACY.md)：公開隱私權政策
- [`SUPPORT.md`](SUPPORT.md)：支援方式
- [`ios/APP_STORE_METADATA.zh-TW.md`](ios/APP_STORE_METADATA.zh-TW.md)：繁中商品頁與審查說明草稿
- [`ios/APP_STORE_CHECKLIST.md`](ios/APP_STORE_CHECKLIST.md)：TestFlight 與送審檢查

## Web demo

Web 版需要 Node.js 22.13 或更新版本。

```bash
npm install
npm run dev
```

本機預覽預設位址為 `http://localhost:3000/`。

```bash
npm run build
npm test
npm run lint
```

驗證包含正式建置、五關規則、本機存檔、離線外殼與輸出 HTML 合約。遊戲畫面使用原生 Canvas 2D，沒有外部遊戲引擎。

## 原始碼位置

- `ios/BoomerangBonzo/Game/`：原生 SpriteKit 遊戲場景
- `ios/BoomerangBonzo/Model/`：五關規則、計分、解鎖與本機存檔
- `ios/BoomerangBonzo/Views/`：SwiftUI 關卡地圖、說明與結算介面
- `ios/BoomerangBonzo/PrivacyInfo.xcprivacy`：本機存檔用途與零資料收集聲明
- `ios/project.yml`：XcodeGen 專案設定
- `app/BoomerangGameV2.tsx`：Web 遊戲循環、輸入、碰撞、音效與 Canvas 美術
- `app/game/campaign.ts`：Web 五關規則、星等、解鎖與裝置存檔格式
- `app/game/offline.ts`、`public/sw.js`：首次載入後的離線重開
- `public/og.png`：分享預覽圖

`node_modules/`、`dist/`、`.vinext/`、`.wrangler/`、`outputs/`、`.npm-cache/` 與產生的 `.xcodeproj` 都是本機輸出，不應提交。
