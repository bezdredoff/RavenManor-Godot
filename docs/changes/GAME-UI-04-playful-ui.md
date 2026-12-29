# GAME-UI-04: a playful interface in the manor style

Task IDs: GAME-UI-04, GAME-UI-01, CODE-02
Changes: Picture buttons, one goal-and-moves band, cards before and after a level, a map card with the person who gives the task, a menu with one big button, a path of round level numbers, a larger translucent Match-3 field and a ninth row in RM-LVL-004..009.
Verification: Godot 4.7.2 Linux headless suite: 109 of 110 passed in the full run; Chapter IV map flow failed on a tall map card at 320 px, was fixed, and all map smokes passed in a repeat run. Data, handbook and governance checks passed. Rendered screenshots at 390x844 and 320x568; `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: PARTIAL. The owner liked the second mockup on 2026-12-29; the screens in the game have not been reviewed.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner requests of 2026-12-29

- The interface is too technical and not playful enough; look at Candy Crush Saga and other match-3 games.
- Less gold in the interface, and full pictures instead of simple icons.
- The candles on the victory card must be the candles of the game.
- The field must be translucent again and larger: one more row or larger items.

## What changed

- `raven_ui.gd`: `make_object` turns a button into a thing on a dark disc with its name below; `springy` lets it give way under the finger. New glossy nine-patch buttons and frames without gold.
- Match-3: goals are pictures with the number left, moves stand on a shield, Evelyn looks worried on a loss and when moves run low. Tools lie on a tray under the field. Lights of special items leave the field.
- `raven_level_card.gd`: the start card names the goals; the victory card shows the candles of the chapter. A win is saved before its card appears, and closing the card changes nothing.
- Map: a card with the portrait of whoever waits at the next step, five candles of chapter progress (`Later.chapter_progress`, read from the save, nothing stored), a ring of light on the floor of that step.
- Menu: Continue is the one big button once there is a story to return to; before that it is New game, and Continue is hidden. "Match-3 Levels" is now "Levels".
- Optional levels are a path of round numbers. The full caption is the tooltip and the accessibility name.

## Field

- The field takes the width of the phone less 8 px (it was 36 px) and lets the room show through.
- RM-LVL-004..009 have 7 columns by 9 rows, as the optional levels do. The new row stands in the middle, so holes and cobwebs keep their symmetry. Goals and move limits are the same. RM-LVL-001..003 stay 6 by 8 with larger items, because a ninth row would make the items smaller on wide phones.
- RM-LVL-004 has a new seed (4210): with 4204 only 14 of 24 random players won on the taller field.
- 24 random players per level, wins within the move limit before and after: 004 21/20, 005 24/21, 006 24/23, 007 22/23, 008 24/24, 009 20/19.

## Art

- `assets/raven/ui/objects/`: ten things modelled and rendered in Blender by `scripts/raven/tools/ui_objects/make.py` and `post.py`; `candle_off.webp` is the Match-3 candle without its flame (`candle.py`). No generation.
- `assets/raven/ui/busts/`: crops of the accepted character art (`busts.py`).
- All of it is a candidate until the owner merges this change.

## Save and migration

No schema or ID change. A half-played level 004..009 starts again as soon as one of its recorded moves is not legal on the taller field.

## Tests

- `match3_booster_ui_smoke`: the number left is read from the badge; the target hint is checked as text because it now appears in Evelyn's bubble.
- `optional_campaign_controller_smoke`, `main_menu_match3_campaign_smoke`: captions are read from the tooltip of the round buttons.
- `main_menu_smoke`, `device_matrix_reachability_smoke`: the shorter name of the levels button.
- `match3_upds_shell_smoke`: the new width of the field.

## Rollback

Revert the merge. Saves are unaffected, with the same note about half-played levels.
