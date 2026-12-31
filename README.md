# Raven Manor

Готическая аниме-история о старом поместье: визуальная новелла, карта дома и «три в ряд».

### [▶ Играть в браузере](https://bezdredoff.github.io/RavenManor-Godot/)

| Последняя сборка | |
| --- | --- |
| **Браузер**, телефон или компьютер | [Открыть игру](https://bezdredoff.github.io/RavenManor-Godot/) |
| **Windows** | [Скачать RavenManor.exe](https://github.com/bezdredoff/RavenManor-Godot/releases/download/latest-build/RavenManor.exe) |
| **Android** | [Скачать RavenManor.apk](https://github.com/bezdredoff/RavenManor-Godot/releases/download/latest-build/RavenManor.apk) |

[![Последняя сборка](https://img.shields.io/github/v/release/bezdredoff/RavenManor-Godot?display_name=release&label=%D1%81%D0%B1%D0%BE%D1%80%D0%BA%D0%B0&color=8f1f3f)](https://github.com/bezdredoff/RavenManor-Godot/releases/tag/latest-build)

Ссылки не меняются, а новая сборка появляется за ними после ручного запуска в GitHub Actions. Если браузер показывает старую версию, обновите страницу. Это тестовые сборки: Windows и Android могут предупредить о неизвестном издателе, а на Android перед новой версией нужно удалить старую вместе с её сохранением.

![Карта поместья, сад, сцена, карточка уровня, уровень и меню](docs/images/screens.webp)

_In English: [play in the browser](https://bezdredoff.github.io/RavenManor-Godot/), or take the latest [Windows](https://github.com/bezdredoff/RavenManor-Godot/releases/download/latest-build/RavenManor.exe) and [Android](https://github.com/bezdredoff/RavenManor-Godot/releases/download/latest-build/RavenManor.apk) test builds. The links always lead to the latest published build; new ones are published by hand._

---

# For developers

## Approved UPDS-first UI migration (2026-11-03)

**All game UI** must be audited against the existing [UPDS-godot donor](https://github.com/bezdredoff/UPDS-godot) before writing replacement code. Approved scope includes VN shell, menus, settings, Match-3 UI, save/load, overlays, mobile layout, accessibility and shared widgets. VN Skip must follow UPDS **previously-read-lines only** semantics, stopping at unread lines and choice gates; the existing Raven page-reveal Skip is not parity. The [approved source inventory, decisions and phased plan](docs/production/UPDS_UI_REUSE_APPROVED_PLAN_20261103_RU.md) are authoritative for future work. Draft PR #171 is superseded as the canonical layout approach. These are plans, not claims of shipped parity.


Cozy gothic-anime, portrait-first narrative restoration game.

[Open the Prototype Lab](https://bezdredoff.github.io/RavenManor-Godot/?lab): the button appears in the menu of the same Web build.

**Pages scope (2026-11-06):** only the Godot Web game and the lightweight `/dashboard/` are deployed. Art Handbook, Room Builder and candidate preview source stay in GitHub and are tested where appropriate, without being published. The dashboard may be removed from Pages later without changing the game.

Art production handbook is retained as [repository source](art-handbook/) with ComfyUI evidence and download tooling, but **not deployed to GitHub Pages**. Run `art-handbook/index.html` locally or see [its agent guide](art-handbook/files/AGENT_GUIDE.md). Its source validation remains part of CI.

Game bible, narrative/design source and production materials live in [bezdredoff/RavenManor](https://github.com/bezdredoff/RavenManor). This repository contains the Godot runtime, tests and Web deployment.

**Current development baseline (2026-11-15, main after #261):** A Godot native route editor with freehand drawing and editable default navigation constraints (#251–255), visually calibrated 08B room-route candidate (#257), evidence-based real-door review (#258), isolated hotspot→Match-3→VN QA loop (#259), explicit QA/production navigation-source adapter (#260) and editable 09B TEST_ONLY opening blueprint (#261) are merged. **Production geometry, real doors, full save/Continue and owner/device acceptance are not complete.** The current priorities are in [NEXT_PLAN.md](docs/NEXT_PLAN.md), with verified delivery/status boundaries summarized in [STATUS.md](docs/STATUS.md). Dashboard statuses depend on domain-shard reconciliation PRs #262/#263, not on manually editing generated JSON.

**Game baseline summarized on 2026-11-04 (historical status; consult main/shards for newer implementation evidence):** UPDS VN shell/read Skip, tri-locale onboarding, shared settings/audio, 25 Match-3 levels (3 story + 22 optional), boosters, and optional campaign menu access are merged technical slices. Hall physical calibration, map chibi, full game-loop/device acceptance and cup/quill candidate-art approval remain open. See `docs/audits/MULTI_AGENT_READINESS_20261104_RU.md`.

The touch-first [Room Builder PWA](tools/room-builder/) remains available for **local development** and CI browser checks, but is no longer copied into the public Pages deployment. It exports draft JSON/PNG; output is not approved gameplay geometry.

Read `AGENTS.md`, `docs/PROJECT_CONTEXT.md`, and `docs/IMPLEMENTATION_PLAN.md` before changes.

Approved source packages: Stage 1 v0.5, Stage 2 v0.2; Stage 3 research v0.2 is a planning baseline. Product-owner decisions in `docs/DECISIONS.md` supersede older conflicting design contracts. The storage, Match-3 contract and VN line player are narrowly adapted from proven UPDS patterns; Raven data, state, IDs and reducer remain isolated.

## Verify

```powershell
.\check.ps1 -GodotPath "C:\path\to\Godot_v4.7.2-stable_win64.exe"
```

See `docs/NARRATIVE_GAMEPLAY_INTEGRATION.md` for the current story canon mirrored into gameplay, reveal rules and the exact RM-VS-01 narrative mapping.
See `docs/RM_HUB_001_FOUNDATION.md` for the save schema and event API.
See `docs/RM_HUB_001_NAVIGATION.md` for authored graph and greybox extension instructions.
See `docs/PROTOTYPE_LAB_AND_PAGES.md` for the shared prototype launcher, Web export and GitHub Pages deployment.
See `docs/QUICKSTART_PREVIEWS.md` for exact Match-3/VN IDs, isolated preview controls, full-flow launch and save/reset instructions.
See `docs/STATUS.md` for canonical current status, `docs/NEXT_PLAN.md` for priority order, and `docs/ROOM_PIPELINE_NEXT_GATE.md` for the next room-production acceptance gate.

## Season 1 production preparation (PR #44)

Full scene/asset/map production shotlist: `docs/production/SEASON1_VISUAL_MAP_AND_PROP_PRODUCTION.md`. RU/BE/EN source review and translation plan: `docs/production/LOCALIZATION_UPDS_ADAPTATION.md`. Machine-readable **planning** registries live under `data/raven/production/`: character performance, 28 scene shots and 280 line cues, 37 prop families, 28 popup translations, 28 narrative routes and full Russian source dialogues. New chapters' event IDs and world-map/NPC anchors are **not yet runtime-authored or art-calibrated**; this PR does not implement the full season. Use `python3 scripts/raven/tools/validate_production_narrative.py --release` for RU/BE/EN catalog coverage; manual editorial/device QA is separate. `python3 scripts/raven/tools/export_translation_worklist.py` creates a translator-friendly CSV.

## Paired production roadmaps (2026-10-27)

The [graphics plan](docs/production/GRAPHICS_PRODUCTION_ROADMAP_RU.md) (GFX-00…GFX-13) and [code plan](docs/production/CODE_PRODUCTION_ROADMAP_RU.md) (CODE-00…CODE-13) share a **Hall end-to-end approval gate** before chapter-scale production. The code roadmap prioritizes extracting proven systems from `bezdredoff/UPDS-godot`; Raven-specific additions are map navigation, NPC/object interactions and restoration/metaprogression. The detailed proposed [engineering work backlog](data/raven/production/code_work_packages.json) tracks prerequisites and art gates; it does not imply tasks are already implemented. At roadmap creation, source-code migration PR #46 remained unmerged.

## Production Dashboard & multi-agent collaboration

After deployment, the [Raven Manor production dashboard](https://bezdredoff.github.io/RavenManor-Godot/dashboard/) displays the current CODE/GFX tasks and additional process/UX gaps, their criteria, dependencies, priority and explicit evidence. Dashboard files are **generated**; current task status/evidence lives in `data/raven/production/progress/<domain>.json` (15 owner shards). `production_progress.json` is frozen historical data.

All agents (ChatGPT, Codex, DeepSeek, Hermes) follow `AGENTS.md`, `docs/process/AI_COLLABORATION_RU.md` and `docs/architecture/MULTI_AGENT_DATA_CONTRACTS_RU.md`. Unique per-PR evidence and domain shards avoid status conflicts; each domain owner closes its **own** verified merged task, while one integration owner handles shared runtime/API/CI changes. Read `docs/process/AGENT_ORCHESTRATION_RU.md` and applicable local `AGENTS.md` before starting an independent agent. For oversized phone-to-GitHub handoffs, see `docs/process/MOBILE_ZIP_PIPELINE_RU.md`: ZIP preflight is present, while upload automation and isolated `/preview/` require a separate security-reviewed production gate.

### Candidate ZIP review and non-deployed Web artifacts

Candidate Web builds remain downloadable from [GitHub Actions](https://github.com/bezdredoff/RavenManor-Godot/actions) when explicitly requested by the candidate workflow. **No `/preview/` portal is deployed** to the stable game origin, and candidate code is never executed there. See `docs/process/MOBILE_ZIP_PIPELINE_RU.md` for the secure review and phone ZIP handoff.

### Parallel agent task progress (PROC-007, 2026-11-05)

Production task status and evidence now live in independent `data/raven/production/progress/<domain>.json` owner shards; `build_production_dashboard.py` derives active workstreams and P2 memberships by status/priority and that shard's assignments. Shared workstream/P2 JSONs define QA and re-entry **policy only**. `dashboard/status.json` is generated; the historical `production_progress.json` is frozen. Agent-scope branch: `agent/<domain>/<task-id>-topic`, with an updated own shard and `docs/changes/` evidence. CI validates ownership and the full dashboard. See `docs/process/PROC_007_PROGRESS_SHARD_MIGRATION_RU.md`.

**Orchestrator entrypoint:** `HERMES.md` describes how an optional external harness can dispatch scoped roles (it is not an installed Hermes service). Codex, ChatGPT and DeepSeek use equivalent provider entrypoints; all inherit root and nested AGENTS instructions.
