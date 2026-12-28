# GAME-UI-01: Raven Manor in the UPDS visual language

Task IDs: GAME-UI-01, GAME-LOOP-01
Changes: New Match-3 tiles, special items and cobweb; UPDS board surface; a bright room behind every level; logo, emblem, app icon and round portraits; navy, cream and rose UI with a serif for titles and story text; a separate map place for the childhood keepsake.
Verification: Godot 4.7.2 Linux headless suite and rendered screenshots in RU/BE/EN at 390x844, plus the menu at 320x568, 390x667, 430x932 and 1000x700; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. All new art, the choice of backgrounds and the position of the trunk need owner review; physical phone is not checked.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-28: redraw all tiles and the background, add a place for the things, make a logo, and bring everything closer to UPDS.

## What was taken from UPDS and what was not

Reference: `UPDS-godot@3deed62`, read only. Taken: the layout and colour rules, that is one bright object per tile without a coloured square, a dark glass board with a thin grid over a visible room, special items that replace the tile picture, a comment card with a round portrait, the menu order (title, subtitle, portraits, one rose action, cream actions), a serif for titles and story text. No UPDS picture, character or story text is copied.

## Art

- `assets/raven/match3/upds_style/`: 8 tiles, 5 special items and a cobweb, SVG written for this change. The older tile files stay in the repository.
- `assets/raven/ui/brand/`: `emblem.svg`, `logo.svg` (lettering converted to outlines), `app_icon.png` (existing Evelyn and manor paintings with the new raven and key). It replaces the temporary `ui/app_icon.svg`.
- `assets/raven/ui/portraits/`: crops of existing character art.
- `assets/raven/map/props/child_trunk_*.svg`: closed and open trunk.
- `assets/raven/ui/fonts/NotoSerif-wdth-wght.ttf`: SIL Open Font License, licence file alongside.
- Level backgrounds are existing Raven Manor paintings, chosen per level. No new background was painted.

## Map place

`RM-HS-004` used to borrow the bedroom work point. `data/raven/manor_story_places.v1.json` now adds a trunk by the bedroom window with its own anchor `RM-NAV-HS-004`. The signed plan `manor_production_candidate.v1.json` and its acceptance receipt are not edited. The new file names the SHA-256 of the plan it was measured on and is refused for any other plan; the merged plan passes the same walkable-floor and foot-clearance checks. `positionReview` is `PENDING_OWNER_REVIEW`.

The trunk picture is open when the saved clue exists, so it follows the save and never writes to it.

## Save and migration

No schema, ID or catalog change. `RM-NAV-HS-004` is a new anchor id inside the bedroom; an older build that meets it in a save falls back to the room's safe anchor.

## Tests

- `chapter_one_map_flow_smoke.gd`: Evelyn reaches the trunk itself, the trunk opens with the clue, a stale places file is refused, and the signed plan keeps its 119 anchors.

## Rollback

Revert the commit. Saves are unaffected.
