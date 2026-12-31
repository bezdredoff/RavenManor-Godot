# PROC-006 — независимые CI jobs Raven Manor
Дата плана: 2026-11-04. **Фактический статус на 2026-11-06: merged** — [PR #192](https://github.com/bezdredoff/RavenManor-Godot/pull/192), merge commit `c4399560ff9aa579541ff6a6cfcc825521e13ec9`. Шесть проверок подтверждены на свежем main `d9b3cacca`: [Actions run 42246686535](https://github.com/bezdredoff/RavenManor-Godot/actions/runs/42246686535), Pages [42246685672](https://github.com/bezdredoff/RavenManor-Godot/actions/runs/42246685672) PASS. Последующие PR должны снова проходить CI на своём exact head; технический CI не означает owner/device acceptance.

**С 2026-12-31 (PROC-009) CI запускается только вручную:** ни PR, ни push в `main` ничего не стартуют. Actions → «Test and deploy Prototype Lab» → Run workflow → ветка PR; запуск на `main` публикует сайт. Проверку evidence (`check_pr_governance.py`) выполняйте локально.

## Обязательные jobs
- `data-contracts`: PR evidence/governance + полный прежний non-Godot блок `scripts/check.sh` (отдельно `scripts/check_data.sh`); все production/release/backlog валидаторы по-прежнему blocking, визуальные snapshot-тесты dashboard остаются advisory.
- `godot-runtime`: Godot 4.7.2 headless, Hall scene regeneration и неизменённые Godot parse, VN Studio, Save, VN, Match-3, game-loop, map, gameplay tests. Только продублированные `data` проверки пропускаются через `RAVEN_SKIP_DATA_CHECKS=1`.
- `room-builder`: Node/Python importer, wall tools, art-manifest, source mirrors, browser smoke на Chromium. Не требует Godot.
- `art-pipeline`: art handbook генерация, Python + JS/browser checks, workflow pack.
- `web-package`: после data job экспорт Godot Web + сборка Art Handbook, Room Builder, dashboard, preview portal. PR не загружает Pages artifact.
- `build`: сохранено точное старое имя required check; `needs: [data, runtime, room-builder, art, web-package]`. Успех одного job не означает PASS PR.
- `deploy`: выполняется **только из main** после `build` и `web-package`; использует загруженный Pages artifact. На candidate/mobile workflow_dispatch создаётся только non-deployed `raven-candidate-web-<run>`.

## Сохранённая совместимость
- `bash scripts/check.sh` локально по умолчанию делает всё, что делал раньше: non-Godot плюс Godot проверки. `scripts/check_data.sh` можно отдельно запускать без Godot.
- Отдельный `.github/workflows/import-mobile-zip.yml` не меняется: read-only validation архива, безопасная candidate-ветка, `gh workflow run pages.yml --ref ...`, `gh run watch --exit-status`, ручной merge и ZIP cleanup остаются.
- Все игровые проверки остаются обязательными; импорт сцен Godot, Web export, Browser, Room Builder, Art и dashboard выполняются.
- Реальный incoming ZIP и опубликованный Pages после merge следует подтвердить отдельно. Права и защиту веток автоматически не меняем.

Следующий этап: измерить durations на реальном workflow, только потом дробить большой Godot-runtime job на VN/Match-3/map без отмены обязательного интеграционного game-loop smoke.
