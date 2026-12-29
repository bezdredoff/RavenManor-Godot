# GAME-UI-03: one style for every player screen

Task IDs: GAME-UI-03, GAME-UI-01
Changes: One set of rules for panels, paper, buttons and type; map props baked into the look of the manor painting; the Match-3 room follows the chapter; quieter quill and brooch tiles.
Verification: Godot 4.7.2 Linux headless suite and rendered screenshots at 390x844, plus the menu at 320x568 and 390x667 and Match-3 at 320x568; `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: NOT_RUN. The look, the baked props and the two quieter tiles need owner review.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-29: "мне только дизайн всё меньше и меньше нравится, потому что он становится всё более и более неконстистентным".

## What had drifted apart

- Hand-drawn props with black contours lay on a painted map, and every chapter added more.
- Three kinds of panels, three fonts, four corner radii; the same button was serif in the menu and sans elsewhere.
- The story button on the map looked like a door, and large dark boxes covered the painting.
- Every story level after the third showed the same hall.

## The rules (`raven_ui.gd`, `raven_theme.tres`)

- Interface: plum glass, one gilt hairline, radius 8.
- Story: the parchment of the dialogue, also for notices and Match-3 cards. `frame_parchment_card.svg` is its small version.
- Burgundy: only the step that moves the story on (New game or Continue, Go, the story place, Next).
- Cormorant for titles and buttons, EB Garamond for everything that is read. `title_font.tres` turns on lining figures.
- Doors on the map are small signs. Their touch area is still 136x50.

## Art

- `assets/raven/map/props/painted/`: baked by `scripts/raven/tools/bake_map_props.py` from the existing drawings, which stay as sources. No generation.
- `quill_dusk.webp`, `brooch_dusk.webp`: the same tiles with lower saturation. The originals are unchanged.
- Level rooms are existing Raven Manor paintings.

## Save and migration

No schema, ID or catalog change.

## Tests

- `chapter_one_map_flow_smoke.gd` names the baked trunk pictures; the checks are the same.

## Rollback

Revert the commit. Saves are unaffected.
