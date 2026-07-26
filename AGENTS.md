# Boomerang Bonzo Project Rules

## Mission

- Project id: `boomerang-bonzo`
- Lifecycle: prototype
- Owner/context: Nomad Sustaintech side-project experiment
- Build a polished, mobile-first, one-finger arcade game with a complete five-level campaign.
- Keep V2 fully single-player. Campaign progress stays on the device, and the game must reopen offline after its first complete load.
- Keep the treatment obviously fictional and playful. Cartoon animals bounce away with stars and return; no blood, pain, or realistic injury.

## Source Of Truth

- Registry row: `docs/project-registry.md`
- Canonical source: this embedded repository
- Design and taste: this file plus the game implementation
- Hosting: OpenAI Sites through `.openai/hosting.json`
- Local preview: `http://localhost:3000/`

## Boundaries

- Canonical source: `app/`, `public/`, tests, configuration, and project docs
- Generated/runtime folders: `node_modules/`, `dist/`, `.vinext/`, `.wrangler/`, `.npm-cache/`, `outputs/`, and `work/`
- Private data: none is required; do not add analytics identifiers, secrets, or personal data
- Repo mode: embedded repo. Run Git commands from this directory only.

## Safety Rules

- Do not add real animal distress audio, blood, wounds, guns, or realistic violence.
- Do not add paid mechanics, dark patterns, ad tracking, or external data collection without explicit approval.
- Do not add Bluetooth, same-Wi-Fi play, multiplayer, accounts, cloud sync, or network-dependent gameplay.
- Keep hosted configuration secret-free. Runtime credentials, if ever introduced, stay outside Git.
- Public deployment must follow the Sites version and deployment flow.

## Design And Copy Rules

- Design read: high-polish cartoon arcade game for short mobile sessions, with an Australian sunset, toy-like characters, and physical throw/catch feedback.
- Dials: `DESIGN_VARIANCE 8`, `MOTION_INTENSITY 8`, `VISUAL_DENSITY 5`.
- Foundation: native Canvas 2D plus CSS. No generic component system is needed.
- Palette: charcoal-violet shell, ochre sunset, eucalyptus green, and one warm amber accent.
- Shape system: soft panels at 16-22px; pill shapes only for compact toggles and transient hints.
- Product voice: dry, silly, concise Traditional Chinese. Buttons name the action.
- Mobile is the primary layout. Maintain 64 CSS px or larger primary touch targets and respect safe areas.
- Honor `prefers-reduced-motion` and `prefers-reduced-transparency`.
- Do not use generic gradients, purple AI glows, emoji UI, fake metrics, or realistic animal injury.

## Development Workflow

- Install: `npm install`
- Run: `npm run dev`
- Test: `npm test`
- Lint: `npm run lint`
- Build: `npm run build`

## Deployment

- Host: OpenAI Sites
- Required environment variables: none
- Post-deploy: verify the Sites deployment reaches `succeeded`
- Rollback: redeploy the previous saved Sites version

## Git And Review

- Keep changes inside this embedded repo except for the narrow organization registry row.
- Never blanket-stage the company workspace.
- Definition of done: all five levels work with one finger, device-local progress and offline reopening are validated, build and tests pass, visible copy is audited, metadata is game-specific, and a saved Sites version is deployed.
