# GAME-UI-05: the manor map and the interface drawn anew

Task IDs: GAME-UI-05, MAP-LIVE-01
Changes: New interface kit, new animated map characters, new camera and markers, a sharp copy of the map painting. Free walking over the floor and 29 more things to look at. Places, actions, saves and story are unchanged.
Verification: Godot 4.7.2 Linux headless: all 113 smokes of `check.sh` and `check_data.sh`; three map smokes inside the exported Web package; the package was opened in Chromium and the menu and the guide answered to taps. Screens were looked at in captures at 320x568, 360x640, 390x844 (also at 2x) and 1280x720 in Russian, Belarusian and English. `check.ps1` on Windows and a physical phone NOT_RUN.
After the figures were redrawn: again all 113 smokes and `check_data.sh`; the Web package was not exported again by hand.
After free walking and the new things: all 114 smokes and `check_data.sh`; walks filmed at 390x844 in the hall, library, corridor, garden and conservatory.
Owner QA: NOT_RUN. All new art is a candidate until the owner accepts it.
Status impact: Evidence only; status, priority and approval are unchanged.

## Why

The owner asked for the interface and for the movement through the manor to be made again from scratch, closer to Gardenscapes, keeping where things stand and how they are used.

## Reuse

New Raven-only code. The owner asked for a fresh start, and UPDS has no comparable map or interface kit within reach of this work. No picture, sound or font of Gardenscapes is used; it is a reference for the feel only.

## Movement

- Evelyn, Ada, Rowan and Lucas are new figures. The first ones, rendered from 3D models, were turned down by the owner on 2026-12-31; of three drawn styles the owner chose "to match the drawing of the house". ChatGPT drew the sheets from the accepted portraits, `scripts/raven/tools/map_cast` turns them into `assets/raven/chibi/map_cast`: five directions (the left side is mirrored), a 16-frame step tied to the distance walked, breathing, blinking and a wave. Figures with a thing in the hands have one view.
- A balloon that the top panel would press onto a face steps aside.
- The signed actor still does the walking at the approved speed. `raven_map_walker.gd` follows it, rounds the corners and turns gradually.
- The camera stands closer, looks ahead of the walk, leans in at the destination, glides after a finger and can be pinched. The room card and the task card step aside during the walk.
- Doors swing with weight. Lamps flicker, dust and fireflies drift, the fountain runs. Reduced motion stops all of it.
- `assets/raven/map/crisp` holds a 2x copy of the approved painting; the original stays untouched and its hash is still checked.

## Free walking (RM-DEC-032)

- `data/raven/manor_free_floor.v1.json` holds the floor of every room and the painted things on it, measured on the approved painting. `raven_free_floor.gd` finds the way around them, around props that lie there now and around people.
- A tap on the floor sends Evelyn to that place, or to the nearest free one. A tap in another open room leads her through the doors. A tap in a closed room only says that she cannot go there. A tap on the way changes the goal.
- Walks to doors, people and things take the same straight way. The signed plan stays byte-identical: the steps of a way are added to the room graph in memory and vanish with the next way.
- A free place is never saved. Entering the garden from the conservatory saves the garden's safe place at once, so she no longer has to walk to the far side of the garden first.
- She does not stop inside the two double doors, where the leaves would hide her.

## More to look at

29 inspections in all rooms, in Russian, Belarusian and English, for the owner to read. With `standAt` instead of `stopHotspotId` an inspection needs no anchor in the plan. Looking changes no progress.

## Interface

- One kit drawn by `scripts/raven/tools/ui_frames.py`: green moves the story on, violet is any other action, cream with a wooden rim is for reading, wine red is for ribbons and counts. Text is Nunito (OFL, listed in Licences).
- Map: chapter and room at the top, the task with its giver and "Go" at the bottom, balloons over story places, small arrows at doors, sparkles on things worth a look.
- The same kit dresses scenes, the main menu, level cards, Match-3, notices, windows and the optional levels.

## Tests changed

- New `free_walk_smoke.gd`: corners of rooms, every open and closed room, a real tap, a change of goal, the garden gate, and in every step of the story the way to each stop of each open room.
- `map_live_01_smoke.gd`: she stands beside each new thing, and a second look opens the card at once.
- `chapter_one_map_flow_smoke.gd`: a marker keeps its size on the screen by its scale, so the check measures the scaled rectangle; the trunk is recognised by its name, because the map shows its sharp copy.
- `chapter_two_map_flow_smoke.gd`: figures facing left are mirrored, so the breathing check compares absolute scale.
- `optional_campaign_controller_smoke.gd`: the lock and the tick are a child picture of the round button.

## Save and migration

None.

## Rollback

Revert the merge.
