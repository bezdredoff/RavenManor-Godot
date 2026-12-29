# MATCH3-JUICE-01: calm walking, a phone-wide board and UPDS tile behaviour

Task IDs: GFX-07-01, CODE-02
Changes: An even and slower walk, a Match-3 board that fills the phone, and the tile behaviour, effects and remarks of the latest UPDS in the manor style.
Verification: Godot 4.7.2 Linux headless suite 105/105 including two new smokes, five smokes inside the exported Web package, and the exported Web build played in Chromium at 402x690; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. Feel of the walk and of the board needs the owner's phone; sound was not listened to.
Status impact: Evidence only; status, priority and approval are unchanged.

Asked by the product owner on 2026-12-29 with a phone screenshot: the walk was too fast and jerky, the
Match-3 field too small, and the level lacked the polish of the latest UPDS.

## Walking
- A route consists of 8 px segments. After every one the rest of the frame was dropped, Evelyn took the
  standing pose and a whole frame passed before the next segment. `raven_gameplay_host.gd` now has
  `walk()`: one drawn frame may finish several segments, each still through `advance()` and its checks.
- 88 px/s instead of 160 and a longer stride: about two walk cycles a second instead of five. She gathers
  speed at the start and slows down before the stop.
- The four drawn poses are unchanged. The previous pose fades over the new one and the body rises between
  steps. `frames.json` and the sheet are untouched.
- The walk sheet is drawn through mipmaps, so her hair and face no longer flicker at map size.
- In front of the stairs the door layer cut off her head, although she stood nearer than the wall. It now
  fades while her feet are south of the landing. The signed layer file is unchanged.
- A map button fades while she passes behind it.
- The camera glides after her. The save is still read on every frame of a walk, but the same text is not
  parsed and validated again.

## Board size
- On a phone the level and the story scene use the whole window; only a window wider than 0.8 of its height
  gets a centred column. The old 430 px cap left strips at the sides.
- Cells grow up to 84 px within the free width and height. The hint moved into Evelyn's card, as in UPDS,
  and the booster bar appears with the first booster of the story.

## Tile behaviour
- Reuse decision: **adapt**. Donor `bezdredoff/UPDS-godot@3deed62`, `scripts/match3/match3_screen.gd`, blob
  `76b42df35d4857f242d3f6bc06b9f989d43ad0a3`. Ported: dragging under the finger with a yielding neighbour,
  swap, refused swap with return and shake, clearing pop, settling time, reshuffle, selection and hint pulse,
  swaying item to deliver, special impacts, the word over the board and a character's remarks.
  Not copied: UPDS art and story text. Settling still uses the shared `match3_tile_motion_layer.gd`.
- New, because the donor has no counterpart: `match3_board_fx.gd` (sparks, beams over the whole row or
  column, items flying to their goal), the entrance of items, landing, the birth of a special item, and the
  celebration before the level is reported as won. The donor's beam shader takes 169 samples a pixel; one
  node with three small gradients is used instead because the game runs in a phone browser.
- A refused move no longer holds the player for 0.7 s as in the donor.
- Reduced motion switches all of it off, as before. Rules, goals, rewards and saves are unchanged.

## Checks
- `tests/raven/walk_pace_smoke.gd`: every frame of a walk covers the same distance and none shows the standing pose.
- `tests/raven/match3_juice_smoke.gd`: board size on three phone windows, drag, return, refused move, goal labels, one win.
- Both also ran inside the exported Web package in this change's local checks.
- `vn_locale_save_parity_smoke.gd` now sets a phone size, because a wider page no longer splits that line.
- The level was opened and played in Chromium at 402x690. Not checked: a physical phone, sound, Windows `check.ps1`.
