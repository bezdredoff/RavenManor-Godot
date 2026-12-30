# GAME-UI-04: a level survives an impatient player

Task IDs: GAME-UI-04, VN-RUNTIME-01
Changes: Tools and dialogs can no longer break a Match-3 move that is still being shown; no tooltip covers the items; long scene titles fit the header.
Verification: The game was played from a new game to the end of season one in the exported Web build in Chromium, with real clicks and taps, at 390x844, 320x568 and 1886x945; after the fixes the broken cases were repeated there. New smokes `match3_busy_board_smoke.gd` and `vn_title_fit_smoke.gd`. Godot 4.7.2 Linux headless: 114 of 114 smokes of `check.sh`, and `check_data.sh`. `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## What was wrong

1. "Hammer" pressed while the winning move was still falling redrew the board. The old board was the only one that could report the win, so the level stayed won but unfinished: no move, no card, no way on except the menu. A new language chosen at that moment took the same path.
2. Settings opened during a move: when the move ended, the board woke up under the open window and took clicks beside it. Closing the window during a move also ended the wait too early.
3. With a mouse, resting over the board showed a tooltip with an item name. It covered neighbouring items and kept the name of an item that had already fallen away.
4. Twelve of 28 Russian scene titles (9 Belarusian, 10 English) ended with "…" on a 390 px phone.

## Now

- The board keeps "a move is shown" and "something lies over me" apart and is open only when neither is true.
- Hammer and shuffle wait for the end of the move. A board redrawn after the winning move completes the level itself.
- The item name is the accessibility name of its cell instead of a tooltip.
- A long title takes smaller letters, then a second line.

## Save and migration

None.

## Rollback

Revert the merge.
