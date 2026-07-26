# 鏢袋啦！Boomerang Bonzo

一款手機優先、單指操作的五關街機遊戲。拖曳瞄準，放手丟鏢；去程誘騙，回程解題，接住後再丟。完全單機，關卡進度只存在這台裝置。

## Status

- Lifecycle: prototype
- Canonical source: this embedded repository
- Hosting: OpenAI Sites, configured in `.openai/hosting.json`
- Mode: fully single-player, with no accounts or network play
- Persistence: device-local campaign progress and per-level stars
- Offline: after the first complete load, the game can be reopened offline

## Gameplay

- 五關依序遇上一般袋鼠、袋熊、矮袋鼠、肌肉袋鼠與超級肌肉袋鼠
- 每關都有明確目標；完成目標才會前進，分數只用來結算星等
- 去程與回程都能解題，一鏢可以連續處理多個目標
- 飛回底部時點一下接鏢，完美接鏢可延續倍率
- 累積能量會觸發 6 秒沙塵暴
- 全程單機，不使用藍牙、同 Wi-Fi、多人模式或帳號

所有角色都是玩具感卡通動物。互動表現只有眼冒星星、帽子飛掉和彈開，不含血腥或寫實傷害。

## Run

Requires Node.js 22.13 or newer.

```bash
npm install
npm run dev
```

Local preview defaults to `http://localhost:3000/`.

## Validate

```bash
npm run build
npm test
npm run lint
```

The primary validation is a production build plus campaign, offline-shell, and rendered HTML contract tests. Gameplay uses native Canvas 2D with no external game engine.

## Source map

- `app/BoomerangGameV2.tsx`: game loop, input, collision, audio, particles, and Canvas art
- `app/game/campaign.ts`: five-level rules, stars, unlocks, and device-local save schema
- `app/game/offline.ts` and `public/sw.js`: first-load asset capture and offline reopening
- `app/globals.css`: responsive shell, HUD, menus, accessibility, and reduced-motion styles
- `app/page.tsx`: route entry and page metadata
- `app/layout.tsx`: global metadata and social-card URLs
- `public/og.png`: generated social preview image

Generated folders such as `node_modules/`, `dist/`, `.vinext/`, `.wrangler/`, `outputs/`, and `.npm-cache/` are not source of truth and must not be committed.
