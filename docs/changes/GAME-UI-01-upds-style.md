# GAME-UI-01: UPDS readability in the gothic look of Raven Manor

Task IDs: GAME-UI-01, GAME-LOOP-01
Changes: UPDS layout and readability in the gothic look of Raven Manor: painted Match-3 items, gilded special items, dark glass board, logo, emblem, app icon and cameo portraits, dusk palette, ornament and old-style fonts; a separate map place for the childhood keepsake.
Verification: Godot 4.7.2 Linux headless suite and rendered screenshots in RU/BE/EN at 390x844, plus the menu at 320x568, 390x667, 430x932 and 1000x700; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. All new art, the choice of backgrounds and the position of the trunk need owner review; physical phone is not checked.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-28: redraw all tiles and the background, add a place for the things, make a logo, and bring everything closer to UPDS.

The first version followed UPDS in colour and drawing as well. The owner answered: "уже лучше, но пропал готично уточненный стиль". This version keeps the UPDS structure and returns the manor's own mood.

## What was taken from UPDS and what was not

Reference: `UPDS-godot@3deed62`, read only. Taken: the menu order (logo, subtitle, portraits, one primary action), a single object per tile without a coloured square, a dark glass board with a thin grid over a visible room, special items that replace the tile picture, a comment card with a portrait. Not taken: its pictures, bright palette, cartoon outlines and rounded shapes.

## Art

- `assets/raven/match3/gothic/`: the painted items the game already had, enlarged, brightened and rimmed for a small dark cell. The quill is teal so it is not confused with the rose. Five special items (gold with stained-glass gems) and the cobweb are new. Source files are unchanged.
- `assets/raven/ui/brand/`: `emblem.svg` (a raven in a lancet window), `logo.svg` (Grenze Gotisch lettering converted to outlines), `app_icon.png`. It replaces the temporary `ui/app_icon.svg`.
- `assets/raven/ui/portraits/`: existing character art in oval gilt frames. `assets/raven/ui/frames/`: ornamental frames.
- `assets/raven/map/props/child_trunk_*.svg`: closed and open trunk.
- `assets/raven/ui/fonts/`: Cormorant for titles and EB Garamond for story text, subset to Latin and Cyrillic, SIL Open Font License files alongside.
- Level backgrounds are existing Raven Manor paintings, in evening light where one exists. No new background was painted.
- Every raster file is listed with its source in the art handbook.

## Map place

`RM-HS-004` used to borrow the bedroom work point. `data/raven/manor_story_places.v1.json` now adds a trunk by the bedroom window with its own anchor `RM-NAV-HS-004`. The signed plan `manor_production_candidate.v1.json` and its acceptance receipt are not edited. The new file names the SHA-256 of the plan it was measured on and is refused for any other plan; the merged plan passes the same walkable-floor and foot-clearance checks. `positionReview` is `PENDING_OWNER_REVIEW`.

The trunk picture is open when the saved clue exists, so it follows the save and never writes to it.

## Save and migration

No schema, ID or catalog change. `RM-NAV-HS-004` is a new anchor id inside the bedroom; an older build that meets it in a save falls back to the room's safe anchor.

## Tests

- `chapter_one_map_flow_smoke.gd`: Evelyn reaches the trunk itself, the trunk opens with the clue, a stale places file is refused, and the signed plan keeps its 119 anchors.

## Rollback

Revert the commit. Saves are unaffected.
