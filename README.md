# 鏢袋啦！Boomerang Bonzo

一款原生 iPhone 澳洲巡迴迴力鏢動作冒險。用途很單純：把 Token 當柴燒，認真做一件沒有要解決任何問題的事。

正式遊玩版本使用 SwiftUI 與 SpriteKit，不是把網頁塞進 App。另有一份 [Web demo](https://boomerang-bonzo.weian0309.chatgpt.site/) 方便直接試玩。

![原生 iOS 關卡地圖](docs/screenshots/campaign-map.png)

## 專案狀態

- Lifecycle：prototype
- Source of truth：此儲存庫
- 原生版：iPhone、直向、iOS 17 以上
- Web 版：手機優先，首次完整載入後可離線重開

## 玩法

向後拖曳規劃出程，放手丟鏢。去程先開路，回程負責第二次得分；鏢回到底部時左右滑動 Bonzo，把本鏢分數接回家。

- 九章、54 個主關走完澳洲一圈，另有 18 個一鏢特技、Rodeo Run 與 Boss Rush
- 45 種澳洲原生動物分成競技對手、保護目標、機關、提示與生態背景；不是每一隻都拿來打
- 每關三枚道路徽章，共 162 枚；章節進度只看上一章 Boss，不用徽章卡關
- 同一支鏢的去程與回程都算，一鏢可以連續處理多個目標
- 命中分數先留在本鏢；接住才入帳，漏接只丟掉這一鏢，不扣命也不重開整關
- Frenzy 滿格後由玩家啟動，六秒飛行時間內鏢更快、目標稍慢、得分加倍
- 27 個「袋鼠蛋蛋／Roo Balls」是金色澳洲紀念品開瓶器；出程開架、回程穿過、成功接鏢後才收藏
- 三支迴力鏢都是側向選擇，沒有稀有度、貨幣、升級或每日任務
- 關卡、徽章、收藏、設定與最佳成績只存在這台裝置

所有可命中的動物都穿著明顯競技護具。演出只有轉圈、星星、護具彈開與向玩家敬禮；沒有血、傷口或寫實傷害。

## 免費試玩與完整巡迴

App 免費下載，前 12 關、兩章、兩場 Boss 與四個特技關可永久遊玩。完成第 12 關的勝利與收藏結算後，才會展開完整巡迴說明。

完整澳洲巡迴只有一個非消耗型 App 內購買：澳洲基準價 A$7.99，一次購買，永久解鎖第 3–9 章、42 個主關、14 個進階特技、Hooktail、Ironbark、Rodeo Run、Boss Rush 與其餘 21 個紀念品。實際幣別與價格一律由 App Store 顯示，不在介面寫死。

![完整澳洲巡迴 StoreKit 購買頁](docs/screenshots/full-tour-paywall.png)

沒有訂閱、廣告、付費復活、章節拆售、第二貨幣、限時折扣或豪華版。

## 九章澳洲公路

| 章 | 地區 | 新麻煩 |
| --- | --- | --- |
| 1 | 新南威爾斯 | 出程、回程、空間接鏢、保護無尾熊 |
| 2 | 維多利亞 | 側風、鐵皮反彈、移動地面 |
| 3 | 塔斯馬尼亞 | 霧、聲音提示、渡輪甲板 |
| 4 | 南澳 | 長距離、熱浪假影、橫向追逐 |
| 5 | 西澳 | 森林遮擋、記憶路線、水面跳鏢 |
| 6 | Top End | 浮台、鳥群、水位與安全鱷口 |
| 7 | 澳洲中部 | 熱柱、沙塵、夜間聲光提示 |
| 8 | 北昆士蘭 | 樹冠門、雨拍、果實反彈 |
| 9 | ACT | 前八章規則的全澳總決賽 |

## 單機就是單機

本專案沒有藍牙、同 Wi-Fi 連線、多人模式、帳號、雲端同步、廣告追蹤或分析工具。第一次購買、恢復購買與新裝置同步需要連上 App Store；成功解鎖後，全部遊戲內容都在 App 本體，不需要自家伺服器或關卡下載。Web demo 完整載入一次後可離線重開。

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

Web 驗證仍包含原本五關規則、本機存檔、離線外殼與輸出 HTML 合約。依目前產品決定，Web demo 不跟著原生 iOS 的 54 關澳洲巡迴更新。

## 原始碼位置

- `ios/BoomerangBonzo/Game/`：原生 SpriteKit 遊戲場景
- `ios/BoomerangBonzo/Model/`：54 關規則、道路徽章、27 個收藏、三支側向鏢與本機存檔
- `ios/BoomerangBonzo/Commerce/`：StoreKit 2 永久解鎖、交易驗證與 Keychain 離線憑證
- `ios/BoomerangBonzo/Views/`：SwiftUI 關卡地圖、說明與結算介面
- `ios/BoomerangBonzoUITests/`：驗證 StoreKit 動態價格，以及實際關卡的 HUD、接鏢拖動與暫停流程
- `ios/Configuration.storekit`：本機購買、取消、待處理、恢復與家庭共享測試商品
- `ios/BoomerangBonzo/PrivacyInfo.xcprivacy`：本機存檔用途與零資料收集聲明
- `ios/project.yml`：XcodeGen 專案設定
- `app/BoomerangGameV2.tsx`：Web 遊戲循環、輸入、碰撞、音效與 Canvas 美術
- `app/game/campaign.ts`：Web 五關規則、星等、解鎖與裝置存檔格式
- `app/game/offline.ts`、`public/sw.js`：首次載入後的離線重開
- `public/og.png`：分享預覽圖

`node_modules/`、`dist/`、`.vinext/`、`.wrangler/`、`outputs/`、`.npm-cache/` 與產生的 `.xcodeproj` 都是本機輸出，不應提交。
