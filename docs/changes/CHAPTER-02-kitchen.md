# CHAPTER-02: the second chapter on the manor map

Task IDs: CODE-08-01, VN-RUNTIME-01
Changes: After chapter one the story goes on: tea in the hall, Rowan at the front door, a Match-3 level in the kitchen, the household ledger, the electrician and the meal.
Verification: Godot 4.7.2 Linux headless suite 106/106 (one check re-run after its test was updated), including a new smoke that plays the whole chapter in RU/BE/EN and closes the map between steps; the same smoke inside the exported Web package; `check.ps1` on Windows, a physical phone and sound NOT_RUN.
Owner QA: NOT_RUN. The owner asked to go on with chapters two and three on 2026-12-29 and has not seen this one yet; the people markers, the new props and the new level are candidates.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player does
| Step | Place | What happens |
| --- | --- | --- |
| `tea` | hall, tea table | RM-BEAT-02-01 |
| `rowan` | hall, front door | RM-BEAT-02-02 |
| `level4` | kitchen | RM-LVL-004 "Clear the kitchen table" opens when Evelyn walks in; 2 points |
| `ledger` | kitchen table | RM-BEAT-02-03 |
| `electrician` | kitchen fuse box | RM-REST-003 for 2 points, one hammer and one shuffle |
| `lunch` | kitchen table | RM-BEAT-02-04, then the card "End of chapter two" |

The lines, voices, backgrounds and portraits are the ones already in the catalogs; no dialogue was changed.

## How it is built
- `raven_later_chapters.gd` lists the steps. `raven_slice_director.gd` still owns the prologue and chapter one
  and is unchanged. A step is done when its scene, level or restoration is in the save, so the save format is
  the same and an old finished save simply gets the next step.
- `raven_vn_runtime_dispatch.gd` had the tea table written into it. Now each map point names its scene, and
  only the scene that is next can open. `npc_tap` and `object_tap` gates pass only with the value that the
  bound point supplies after a confirmed arrival; `kitchen_power_safe` is the finished restoration RM-REST-003.
- The host forgets a scene once it is seen. Before, a second production scene in one visit was refused.
- Whoever waits for Evelyn is shown as a portrait in a ring (`raven_map_people.gd`; full-height figures since `GFX-07-07-cast-figures.md`). There are no
  walking sprites for Ada and Rowan, and drawing them is a separate art task.
- Points, props and people are in `manor_story_places.v1.json`. The signed plan and door art are untouched.
- The four scenes are `runtime_approved` and their routes approved in this branch. The narrative document asks
  for a separate agreement before that: merging this PR by the owner is that agreement.

## Departure from the plan
`RELEASE_FINISH_PLAN_20261115_RU.md` lists more story Match-3 levels under "do not start". The restoration of
the kitchen needs 2 points and the first three levels give exactly what chapter one spends, so chapter two has
one level. With 12 random players the median win takes 13 moves of 22; no legal first move wins it.

## UPDS
The VN player, the Match-3 board, the cards and the buttons are the shared ones already taken from UPDS.
The order of map steps and the markers of people belong to the Raven manor map, which UPDS does not have.

## Not included
Chapter three (library, album, Lucas) is the next PR. The stove stays unchecked, as in the script.
