# FORTUNE-02: the eight ball and the tarot in the main menu

Task IDs: GAME-LOOP-01
Changes: Two things on both sides of Evelyn in the main menu open the fortune-telling games. Until they are found in the manor they are dark with a lock, and a touch tells which chapter to play and where to look.
Verification: Godot 4.7.2 Linux headless suite including the menu part of `fortune_smoke.gd`, data and governance checks, and the menu rendered at 390x844, 320x568, 360x640 and 1100x700; `check.ps1` on Windows and a phone are NOT_RUN.
Owner QA: NOT_RUN. The look and the hints need owner review.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-31: add them to the main menu to start them from there; locked by default, and a touch on a locked one says what to pass, like chapter 1 and chapter 3.

## Rules

- Open once the thing is found (`RM-FLAG-FOUND-EIGHT-BALL`, `RM-FLAG-FOUND-TAROT`), the same flags as on the map. The menu only reads them.
- The hint changes: first the chapter, then, when the thing already lies in the room, the exact place. With a started story the card also has "Continue".
- The hints are `menuLocked` and `menuWaiting` in `manor_story_places.v1.json`.
- A new game erases the save, so both are locked again.

## UPDS reuse

Adapter. The menu stays the UPDS-derived one; the disc buttons, the card and the games are Raven's shared code. The donor has no such entries.
