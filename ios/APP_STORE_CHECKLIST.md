# App Store 上架前檢查表

適用範圍：`BoomerangBonzo` 原生 iPhone 單機遊戲。每次準備候選版本時，
依實際 binary、App Store Connect 設定與 Apple 當期規則重新核對。

## 1. Bundle、版本與簽章

- [ ] Apple Developer 的 App ID 與 Xcode target 使用相同 Bundle ID：
      `com.nomadsustaintech.BoomerangBonzo`。
- [ ] App Store Connect app record 的 Bundle ID 完全相同；首次上傳 build
      後不可再以改名方式修正。
- [ ] `MARKETING_VERSION` 對應 App Store 版本；`CURRENT_PROJECT_VERSION`
      是本次未使用過的遞增 build number。
- [ ] Deployment target 為 iOS 17 以上；target 僅支援 iPhone 與直向。
- [ ] Release archive 使用正確的 Distribution signing。團隊、憑證與
      provisioning profile 由本機、CI secret store 或命令列提供，不寫入 Git。
- [ ] 未加入遊戲不需要的 capabilities、entitlements、background modes、
      Bluetooth、Local Network 或推播權限。
- [ ] 用實際發行設定執行 Archive、Validate App；清完所有 error，逐項判讀
      warning。
- [ ] 依 binary 的實際加密用途回答 export compliance；不以預設答案代替檢查。
- [ ] Archive 內的 app 名稱、bundle、版本、build、最低系統版本與架構正確。

Apple 參考：
[App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)、
[Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)。

## 2. App Icon 與啟動畫面

- [ ] `AppIcon.appiconset` 已放入核准的 1024 × 1024 PNG，不保留空白 slot
      或暫用圖。
- [ ] 主圖示無透明背景、測試字樣、截圖邊框或 Apple 裝置圖樣。
- [ ] standard、dark、tinted 版本在實機上均可辨識；小尺寸下主體不糊成一團。
- [ ] App Store Connect 顯示的圖示與安裝後圖示一致。
- [ ] 冷啟動、暖啟動與返回前景時沒有白屏、錯色、拉伸或方向跳動。
- [ ] 啟動畫面不偽裝成可操作畫面，也不放版本承諾或廣告文案。

## 3. Screenshots

- [ ] 先查 Apple 當期
      [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)；
      上傳目前要求的最高解析度 iPhone 尺寸。
- [ ] 每個語系至少有一張合規 screenshot，最多不超過 App Store Connect
      當期上限。
- [ ] Screenshot 來自實際候選 build，不用概念稿冒充遊戲畫面。
- [ ] 至少涵蓋：選關／開局、拖曳瞄準、命中與連擊、不同角色或關卡、結算。
- [ ] 命中畫面維持玩具感與卡通反應；不出現血、傷口或寫實動物痛苦。
- [ ] 圖上文案與實際功能一致；不放未上線關卡、假排名、假評價或保證式宣稱。
- [ ] 不出現 Android、其他商店、瀏覽器外框或未取得權利的素材。
- [ ] 繁中截圖內的字沒有截斷、錯字、簡繁混用或被瀏海與安全區遮住。
- [ ] 若加裝置框、標題或裝飾，先確認主畫面仍清楚，且所有素材權利完整。

Apple 參考：
[Upload app previews and screenshots](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots)。

## 4. Privacy：無資料收集版本

- [ ] 逐一檢查 app、套件與 build dependencies；沒有 analytics、廣告、
      crash upload、追蹤、帳號、遠端設定或其他會把資料送出裝置的 SDK。
- [ ] 遊戲進度與設定只存裝置本機，不同步到伺服器，也不包含可識別個人的資料。
- [ ] Network Instruments 或代理檢查只有玩家主動購買、恢復或 App Store
      核對所需的 Apple 連線，沒有自家後端或非預期第三方連線。
- [ ] App Store Connect 的 App Privacy 只有在上述條件成立時，選擇
      「No, we do not collect data from this app」。
- [ ] 沒有追蹤時，不加入 ATT prompt、IDFA 存取或廣告識別用途說明。
- [ ] iOS app 仍提供有效、公開、免登入的 HTTPS Privacy Policy URL。
- [ ] Privacy Policy 清楚寫明：不收集或傳送資料、本機進度的用途、移除 app
      後資料的處理方式，以及可聯絡的窗口。
- [ ] App 內有容易找到的隱私權政策入口。
- [ ] 檢查 archive 的 privacy report。若程式或 SDK 使用 Apple 列管的
      required-reason API，補齊正確的 `PrivacyInfo.xcprivacy` 與理由；
      不複製無關理由。
- [ ] Privacy label、Privacy Policy、review notes 與候選 binary 的行為一致。
- [ ] Privacy Policy 說明 StoreKit 由 Apple 處理，開發者不取得付款資料；
      Keychain 只保存最小化的已驗證離線解鎖狀態。

Apple 參考：
[Manage app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)、
[App Review Guidelines 5.1](https://developer.apple.com/app-store/review/guidelines/#privacy)。

## 5. Non-Consumable 完整巡迴

- [ ] Account Holder 已接受 Paid Apps Agreement，銀行與稅務資料狀態可販售。
- [ ] 商品類型為 Non-Consumable；Reference Name 是
      `Full Australia Tour Unlock`，Product ID 是
      `com.nomadsustaintech.boomerangbonzo.fulltour`。
- [ ] Australia 是基準地區，基準價為 A$7.99；其餘地區使用 Apple 等值價格，
      App 內只顯示 `Product.displayPrice`，不寫死幣別或金額。
- [ ] 繁中與英文 display name、description 已完成；販售地區與稅務分類正確。
- [ ] Family Sharing 已開啟，並已理解開啟後不能關閉。
- [ ] App Review Screenshot 使用候選 build 的實際付費頁，不含測試價格、
      Sandbox 帳號或個資。
- [ ] 免費內容固定為第 1–12 關、兩章、兩場 Boss、四個特技與六個收藏；
      關閉付費頁後仍可永久重玩。
- [ ] 付費內容固定為第 3–9 章、42 個主關、七場 Boss、14 個特技、兩支
      進階鏢、21 個收藏、Rodeo Run 與 Boss Rush。
- [ ] 沒有訂閱、逐章販售、付費復活、第二貨幣、倒數、假折扣或額外版本。
- [ ] 第 12 關先完成勝利、徽章與收藏結算，再播轉場與付費頁；付費頁關閉後
      回地圖，不在每次啟動時主動彈出。
- [ ] 第一個 Non-Consumable 與新的 app version、build 及同一份 submission
      一起送審；商品未達 Ready to Submit 前不送出。

Apple 參考：
[In-App Purchase types](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-types/)、
[Set a price](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-a-price-for-an-in-app-purchase/)、
[Family Sharing](https://developer.apple.com/help/app-store-connect/configure-in-app-purchase-settings/turn-on-family-sharing-for-in-app-purchases/)、
[Submit an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)。

## 6. Age Rating 與內容

- [ ] 在 App Store Connect 完整回答最新 Age Rating questionnaire；不自行先寫
      一個預期級別當作結果。
- [ ] 如實申報卡通／幻想式命中內容及出現頻率；以實際最強烈畫面為準。
- [ ] 因「Roo Balls」收藏笑話會固定出現，如實申報粗俗幽默；不把它誤填
      為裸露或性內容。
- [ ] 確認沒有寫實暴力、血腥、武器傷害、賭博、抽獎、聊天、使用者生成內容、
      成人內容或受管制物質。
- [ ] 「道路徽章」、「分數」與隨機波次不構成下注、現金獎勵或可購買抽獎。
- [ ] 未刻意申請 Kids Category 時，不勾選 Made for Kids，也不在 metadata
      使用「兒童專用」等保留措辭。
- [ ] 若上架地區包含額外遊戲分級或登記要求，先完成當地檢查；不能完成就先
      排除該 storefront。
- [ ] 確認角色、音效、字型、圖示與行銷素材均有商用與跨地區發行權利。

Apple 參考：
[Set an app age rating](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating)。

## 7. Product Page Metadata

- [ ] Primary language 與主要市場一致；繁中 localization 已完整填寫。
- [ ] App name 不超過 30 字元；subtitle 不超過 30 字元。
- [ ] Name、subtitle、description、keywords、promotional text 與 screenshots
      描述的是目前 build，不寫未完成功能。
- [ ] Primary category 設為 `Games`；依實際玩法選擇 Arcade、Casual 等
      subcategory，不為曝光硬塞無關分類。
- [ ] Description 說清楚單機、拖曳丟鏢、接鏢、關卡與卡通演出；不暗示
      multiplayer、雲端存檔、藍牙或區網連線。
- [ ] Description 與 screenshots 清楚揭露第 13–54 關等內容需要一次性 App
      內購買，不把付費內容寫成免費內含。
- [ ] Support URL 可公開開啟，包含真實可用的聯絡方式。
- [ ] Privacy Policy URL 可公開開啟，內容與 App Privacy 回答一致。
- [ ] Copyright、SKU、Content Rights、價格、供應地區與 DSA trader status
      已由有權限的人確認。
- [ ] 「What’s New」只列本版可驗證的改動。
- [ ] 沒有使用其他平台名稱、無關關鍵字、競品商標、假獎項或排名。
- [ ] App Store Connect 所有 required 欄位均完成，且已選定正確 build。

Apple 參考：
[Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)、
[Required properties](https://developer.apple.com/help/app-store-connect/reference/app-information/required-localizable-and-editable-properties/)。

## 8. TestFlight、Sandbox 與候選版本驗證

- [ ] Upload 後等待 build processing 完成，檢查 processing warning、export
      compliance 與 app icon。
- [ ] 先建立 internal testing group；填 beta description、What to Test、
      feedback email 與測試聯絡資訊。
- [ ] 至少在一台 iOS 17 實機與一台目前系統版本實機完成全流程。
- [ ] 覆蓋小／大尺寸 iPhone、安全區、低電量模式、靜音、音效切換、觸覺回饋、
      中斷後回前景與來電／鎖屏情境。
- [ ] 每一關都能開始、結束、重試與解鎖；本機存檔重開後仍正確，壞存檔能回復
      預設值。
- [ ] StoreKit Configuration、Sandbox 與 TestFlight 各至少完成一次真實購買；
      覆蓋成功、使用者取消、失敗、Ask to Buy／pending、恢復購買與退款／撤銷。
- [ ] `Transaction.currentEntitlements` 啟動核對、`Transaction.updates` 監聽、
      verified-only、`finish()` 與 `AppStore.sync()` 都已實際驗證。
- [ ] 未購買時，無網路仍可重玩前 12 關；已驗證購買後，無網路可完整遊玩，
      不顯示無限 loading。購買或恢復離線時提供可行動的錯誤。
- [ ] 重新安裝、新裝置與家庭成員各完成一次恢復或家庭共享同步；進度仍各自
      保存在裝置上。
- [ ] VoiceOver 能辨識主要按鈕與結果；減少動態效果設定不影響可玩性。
- [ ] 收集並處理 crash、hang、耗電、過熱、掉幀與 tester screenshot feedback。
- [ ] External testing 如有需要，另備 TestFlight Beta App Review 資訊；不要把
      beta build 當正式 App Store build 狀態。
- [ ] 選定 release candidate 後停止加入功能；任何程式變更都產生新 build 並
      重跑必要檢查。

Apple 參考：
[TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)。

## 9. App Review Information 與 Notes

- [ ] Review contact 的姓名、電話與 email 可在審查期間聯絡。
- [ ] App 不需登入，因此不填虛構 demo account。
- [ ] Review notes 明確寫：原生、單機、前 12 關免費、一個 Non-Consumable、
      購買後離線、無廣告、無帳號、無開發者資料收集。
- [ ] 寫明地圖右上角與設定可直接開啟付費頁；第 12 關付費牆只在完整勝利
      結算與塔斯馬尼亞轉場後顯示。
- [ ] 簡述操作：選一關、拖曳後放手、迴力鏢返回時在底部左右滑動 Bonzo 接住。
- [ ] 說明進度只存在裝置本機；移除 app 會移除該裝置的進度。
- [ ] 提供 Product ID、免費／付費內容清單、恢復購買位置與 Sandbox 可見路徑。
- [ ] 說明只有穿競技護具的虛構玩具感動物可命中；其他動物是保護、提示、
      景觀或搭配獨立機關靶。命中只有星星、護具彈開與敬禮。
- [ ] 說明袋鼠蛋蛋是從 Roadhouse 架或腰側競技袋取得的不可消耗開瓶器
      收藏，永遠不從動物身體或胯下掉出。
- [ ] 提供審查可快速看到後續關卡或頭目的實際步驟；若沒有測試入口，就寫明
      正常解鎖條件，不聲稱存在隱藏功能。
- [ ] 若音效、觸覺回饋或減少動態效果會影響觀察方式，在 notes 補充。
- [ ] Notes 內不放 team ID、憑證、API key、個人密碼或其他秘密。
- [ ] Metadata、review notes 與 app 內可見功能一致；沒有 dormant 或未說明功能。

Apple 參考：
[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)、
[Choose a build to submit](https://developer.apple.com/help/app-store-connect/manage-builds/choose-a-build-to-submit)。

## 最後 Gate

- [ ] Release archive 與 TestFlight 驗證的是同一個候選 build。
- [ ] Critical crash、資料遺失、無法結算、無法解鎖與阻斷式 UI 問題均為零。
- [ ] App Store Connect 的 privacy、age rating、screenshots、metadata、build
      與 review information 已由第二人覆核。
- [ ] 第一個 Non-Consumable 已加入同一份 App Review submission，但尚未在
      Sandbox、TestFlight 與實機驗證前送出。
- [ ] 發行方式與 availability 已選定，且仍保留可撤回候選 build 的操作空間。
