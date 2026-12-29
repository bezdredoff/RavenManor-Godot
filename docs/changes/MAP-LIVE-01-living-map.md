# MAP-LIVE-01: doors, rooms and things on the manor map

Task IDs: GAME-LOOP-01
Changes: Visible doors that open for Evelyn, a walkable bathroom and kitchen, 18 things to look at, obstacles that disappear with the story, a change of goal on the way, a walk to the current goal through several rooms, looking around by dragging, and a layout for wide windows.
Verification: Godot 4.7.2 Linux headless suite including the new `map_live_01_smoke.gd`, three map smokes inside the exported Web package, and the exported Web build played in Chromium at 390x844 and 1893x931; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. New rooms, doorways, art and texts need owner review; the published site and a physical phone are not checked.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-28: "похоже что нужно реализовать всю работу с картой поместья, перемещением по нему и открыванием дверей и взаимодействием с предметами [...] нужно все перепроверить и исправить, а если чего-то не хватает - реализовать".

## What was missing

Walking and the story steps worked. Doors had no picture, nothing but story points reacted to a tap, the bathroom and the kitchen could be seen but never entered, the bedroom looked restored before the restoration, and a tap during a walk was ignored.

## Rooms and routes

All of it is in `data/raven/manor_story_places.v1.json`. The signed plan `manor_production_candidate.v1.json` and its receipt are not edited, and the merged plan passes the same walkable-floor, clearance and doorway checks.

- Bathroom: opens after `RM-REST-002`, as in `docs/preproduction/stage2/07b`. The signed no-go zone of its wall is replaced by two halves at the painted threshold.
- Kitchen: opens after `RM-BEAT-01-05`. The stage 2 plan reaches it from the corridor, but the painting has no such passage. It has a gold threshold between the hall and the kitchen, and the route uses that one: `RM-DOOR-HALL-KITCHEN-EAST`. The hidden corridor passage of MAP-QA-09B is not used.
- The library, the garden, the east wing and the upper floor stay closed, with a reason the player can read. The library belongs to chapter II.

## Rules kept

There is still no free tap-to-move: Evelyn walks only to authored doors, story points and stops. Looking at a thing saves nothing. Door pictures show the state and never decide it.

## Save and migration

No schema change. The catalog gains one room and two doors. Both doors follow from progress already in the save, so an old save after chapter I gets them on load. An older build that meets a save in the kitchen puts Evelyn in the hall.
