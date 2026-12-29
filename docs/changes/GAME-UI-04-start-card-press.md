# GAME-UI-04: the "Start" button of a level answers everywhere

Task IDs: GAME-UI-04
Changes: While the card before a level is open, the Match-3 board under it takes no input, so a press on "Start" reaches the button and not the tile below it.
Verification: New smoke `match3_start_card_smoke.gd` presses five places of the button by mouse and touch on three levels and three window sizes; it fails on the previous code and passes now.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## Cause

The owner reported on 2026-12-29 that the card before a level does not go away. The board reads a press before any button does. The card did not switch the board off, so "Start" worked only where a gap between tiles or the edge of the field lay under the finger.

## Rollback

Revert the merge.
