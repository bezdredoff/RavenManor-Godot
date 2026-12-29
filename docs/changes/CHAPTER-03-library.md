# CHAPTER-03: the third chapter in the library

Task IDs: CODE-08-01, VN-RUNTIME-01
Changes: The library opens on the map: Lucas at the door, a Match-3 level at the desk, the leaning shelf, the family album, the unsent postcards, a talk with Lucas and the desk drawer.
Verification: Godot 4.7.2 Linux headless suite 107/107, including a new smoke that plays the whole chapter in RU/BE/EN with Continue and re-entry between steps; the same smoke inside the exported Web package; `check.ps1` on Windows, a physical phone and sound NOT_RUN.
Owner QA: NOT_RUN. The owner asked to go on with chapters two and three on 2026-12-29 and merged chapter two the same day; this chapter, its props and its level are candidates.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player does
| Step | Place | What happens |
| --- | --- | --- |
| `library` | hall, library door | RM-BEAT-03-01; the door opens after it |
| `level5` | library | RM-LVL-005 "The library desk" opens when Evelyn walks in; 2 points |
| `shelf` | west shelves | RM-REST-004 for 2 points, one hammer and one shuffle |
| `album` | desk | RM-BEAT-03-02 |
| `postcards` | desk | clue RM-CLUE-03-UNSENT-POSTCARDS |
| `lucas` | by the armchair | RM-BEAT-03-03 |
| `drawer` | desk, east side | RM-BEAT-03-04, then the card "End of chapter three" |

Dialogue is unchanged. The order follows the script: the desk is cleared and the shelf secured before the
documents are studied, and the postcards become a clue after the album.

## How it is built
- Steps, gates and people use what chapter two added (`CHAPTER-02-kitchen.md`). A step may now also be a clue.
- `RM-ROOM-ARCHIVE` and `RM-DOOR-HALL-ARCHIVE` are in the save catalog. The door follows from RM-BEAT-03-01,
  so an older save needs no migration.
- The room was already painted and its furniture already measured in the signed plan. The new points and the
  two sills are in `manor_story_places.v1.json`; the merged plan passes the same clearance checks.
- The scene at the door starts on arrival in front of it, in the hall. The gate contract suggested the far
  side; the script has the three of them open the door together.
- The script calls for evening and then day. Only the scene backgrounds change; the map has one light.
- The four scenes are `runtime_approved` in this branch. Merging the PR is the owner's agreement to that.

## Departure from the plan
One more story level, for the same reason as in chapter two: it pays for the shelf. With 12 random players
the median win takes 16 moves of 24; no legal first move wins it.

## UPDS
As in chapter two: the shared VN player, board, cards and buttons are reused; the manor map has no donor.

## Not included
The journal with separate tabs from the script of scene 3.3. Chapter four (garden, conservatory).
