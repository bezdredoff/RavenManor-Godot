# GAME-UI-06: Evelyn no longer shows through doors and walls

Task IDs: GAME-UI-05, MAP-LIVE-01
Changes: A door is drawn before or behind Evelyn by where her feet are, the masks that hid her behind walls in two doorways are gone, no leaf shuts through her, and she does not stop in a doorway.
Verification: Godot 4.7.2 Linux headless: all 114 smokes of `check.sh` and `check_data.sh`. Every door was watched frame by frame in captures, open ones both ways and closed ones from the side she can reach. `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-31, with two pictures: Evelyn seemed to pass behind or through the bathroom door and the garden door; correct these and check all other doors and walls.

## Cause and correction

- A shut leaf was always drawn above her, so it covered her body while she stood before it. `raven_map_doors.gd` now compares her feet with the floor line of the leaf.
- Between the hall and the corridor and at the bedroom, a strip of wall was drawn above her and faded in and out, so she went through it as a ghost. She only ever passes through the doorway there, so the player map no longer draws these masks. The scenes and tools of MAP-PROD-01 keep them.
- A leaf shut as soon as she stopped, even inside the doorway. It now waits until she has left.
- `passages` in `manor_free_floor.v1.json` covers every doorway: a tap there leads beside it. The floor edges by the wall in the library, the conservatory and the kitchen moved away from the wall. Each place of the free floor was compared with the wall pixels of the painting.

## Save and migration

None.

## Rollback

Revert the merge.
