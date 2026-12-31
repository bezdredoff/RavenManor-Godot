# FORTUNE-01: an eight ball and a tarot deck to find in the manor

Task IDs: GAME-LOOP-01
Changes: Two things to find on the map, a fortune-telling game for each, a shelf for found things on the map screen, a temporary public-domain deck, and a ready ComfyUI batch that redraws it.
Verification: Godot 4.7.2 Linux headless suite including the new `fortune_smoke.gd`, data and handbook checks, unit tests of the ComfyUI batch against a stand-in server, and screens rendered at 390x844, 320x568 and 1100x700 in RU, BE and EN; `check.ps1` on Windows, a phone and a real ComfyUI run are NOT_RUN.
Owner QA: NOT_RUN. The texts, the look, the places of the finds and shaking a real phone need owner review.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-31: an eight ball somewhere among the things in the manor, then a mini-game where it is shaken and answers; the same with a tarot deck and readings that explain the cards; a free deck for now and a ComfyUI task to redraw it.

## How it works

- The ball lies in the bedroom after `RM-REST-001`, the deck on the library shelf after `RM-REST-004`. Evelyn walks up, the thing leaves the room and its picture stays on the right of the map screen, so the game opens from any room.
- Ball: drag it, shake the phone or press the button. 20 answers, never the same twice in a row.
- Tarot: one card or three (past, present, future), drawn by hand from the fan. A third of the cards come reversed. Each card is explained, then all three together.
- With reduced motion both games show the result at once.

## UPDS reuse

New. The donor repository is not reachable from this session, and the audits of it in `docs/` list no such games. The look, sounds, buttons, cards on the map and safe insets are Raven's own shared code.

## Save and migration

Two story flags are added to the catalog: `RM-FLAG-FOUND-EIGHT-BALL` and `RM-FLAG-FOUND-TAROT`. They are set by the existing `story_flag_set` event and nothing in the story reads them. Old saves need no change. Readings are not saved.

## Known limits

- Phone shaking needs the accelerometer, which Godot gives in the Android app. A browser uses the drag or the button.
- The temporary faces are classical drawings and six of them show nude figures. The ComfyUI task draws those anew with dressed figures and never shows the old ones to the model.
