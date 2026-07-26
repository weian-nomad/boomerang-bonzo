# 鏢袋啦！Boomerang Bonzo

一款手機優先的單指街機遊戲。玩家拖曳瞄準、放手丟出迴力鏢，利用去程與回程連續命中卡通袋鼠，再在迴力鏢飛回時接住延續連擊。

## Status

- Lifecycle: prototype
- Canonical source: this embedded repository
- Hosting: OpenAI Sites, configured in `.openai/hosting.json`
- Persistence: device-local high score only

## Gameplay

- 一局 60 秒
- 去程、回程都可命中
- 一鏢多擊會提高單次得分
- 飛回底部時點一下接鏢，完美接鏢可加分並延續倍率
- 累積能量會觸發 6 秒沙塵暴
- 最後 10 秒會出現需要兩次命中的袋鼠隊長

所有袋鼠均為玩具感卡通角色。命中表現只有眼冒星星、帽子飛掉和彈開，不含血腥或寫實傷害。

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

The primary validation is a production build plus the rendered HTML contract test. Gameplay uses native Canvas 2D with no external game engine.

## Source map

- `app/BoomerangGame.tsx`: game loop, input, collision, audio, particles, and Canvas art
- `app/globals.css`: responsive shell, HUD, menus, accessibility, and reduced-motion styles
- `app/page.tsx`: route entry and page metadata
- `app/layout.tsx`: global metadata and social-card URLs
- `public/og.png`: generated social preview image

Generated folders such as `node_modules/`, `dist/`, `.vinext/`, `.wrangler/`, `outputs/`, and `.npm-cache/` are not source of truth and must not be committed.
