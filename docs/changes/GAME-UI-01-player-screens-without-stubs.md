# GAME-UI-01: player screens without developer stubs

Task IDs: GAME-UI-01
Changes: Shared theme and icon set; working guide, settings and confirmation windows; player level list; localized Match-3 board with drawn special items; plain map messages; Prototype Lab hidden from players; one new smoke in both runners.
Verification: Godot 4.7.2 Linux headless and rendered screenshots at 390x844, see "Tests" below; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. The theme, icons, app icon and new RU/BE/EN copy need owner review; physical phone and touch are not checked.
Status impact: GAME-UI-01 evidence only; status, priority and approval are unchanged.

## What was broken

1. "How to play", which opens before every new game, was an empty grey window. The settings window inside the game was collapsed, with the close button over the language selector. A plain `Window` does not lay out its children.
2. The pause and new-game confirmations were wider than a phone screen, and one was titled "Please Confirm...".
3. The Match-3 level list was the QA shell: `RM-VS-01`, Save, Reload, Reset.
4. Match-3 showed `RM-LVL-002`, "SET", "--", "|" and "O". Level numbers in the header were one lower than in the list. All board copy was Russian in every locale. Items to bring down were drawn as "◇".
5. Holes on 9x7 boards were drawn as tiles with a dot: JSON holes are floats and were compared with ints. Hiding those cells would have shifted the grid, so they now stay in place and are transparent.
6. Goals did not say which tile to collect, and grouped goals named only the first item.
7. `→`, `✓`, `☰`, `🔒` and `◇` are missing from the default font. Desktop builds borrow them from the system, the Web build cannot.
8. The map printed raw reason codes such as `scene-approval-pending`. They now go to the log, and the player reads a sentence.

## How it works now

- `assets/raven/ui/raven_theme.tres` is the project theme. Icons are plain SVG files in `assets/raven/ui/icons/`, written for this change. Tile art, the logo and the UPDS colours came later, see `GAME-UI-01-upds-style.md`.
- `raven_match3_copy.gd` holds Match-3 words. Item names describe the art on screen, for example "brooches" for the tile id `brooch`. Tile ids, targets and rewards are untouched.
- `raven_ui.gd::lab_enabled` shows Prototype Lab in debug builds and on the Web page opened with `?lab`. This narrows the earlier "one tap from the menu" scope for players and needs owner confirmation.
- The slice keeps its QA tools when it is opened from Prototype Lab.

## Reuse decision

UPDS board rules, motion, paging and dialogs are reused unchanged. Theme, icons and copy are Raven-specific. The visual comparison with UPDS is in `GAME-UI-01-upds-style.md`.

## Save and migration

No schema, ID or catalog change.

## Tests

- New `tests/raven/player_screens_no_stubs_smoke.gd`: menu, guide, confirmations, level list, all 22 optional levels, opening VN, map and settings in RU/BE/EN. It fails on technical ids, QA captions, glyphs outside the built-in font, windows that leave the screen, and shifted board cells.
- Match-3 and level-list smokes now expect icons instead of text marks.

## Rollback

Revert the PR. Saves are unaffected.
