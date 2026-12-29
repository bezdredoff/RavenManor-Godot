# CHAPTER-06: staying, and the end of season one

Task IDs: CODE-08-01, VN-RUNTIME-01
Changes: Chapter six and the end of season one are playable on the map: the papers with Lucas, a Match-3 level, the archive, the plan of the house, the diary at night, the season card and an optional scene after the credits. The map also has a calm evening look. All 28 authored scenes can now be reached in the game.
Verification: Godot 4.7.2 Linux headless suite 110/110, including a new smoke that plays the whole chapter in RU/BE/EN with Continue between steps; the same smoke inside the exported Web package; the library, the hall and the bedroom looked at in rendered 780x1688 screenshots; `check.ps1` on Windows, a physical phone and sound NOT_RUN.
Owner QA: NOT_RUN. The chapter, its art and its level are candidates.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player does
| Step | Place | What happens |
| --- | --- | --- |
| `papers` | library, evening | RM-BEAT-06-01 with Lucas; Evelyn stays, without a branch, as the script asks |
| `level9` | library | RM-LVL-009 "Sort the archive"; 2 points |
| `archive` | cabinet by the library door | RM-REST-006 for 2 points, one hammer and one shuffle |
| `house-keys` | hall table, next day | RM-BEAT-06-02 with Ada and Rowan |
| `restoration-plan` | hall table | clue RM-CLUE-06-RESTORATION-PLAN: what must be repaired next; those places stay shut |
| `diary` | bedroom, night | RM-BEAT-06-03, then the card "End of season one" |
| `after-credits` | library | RM-BEAT-06-POST, optional: it waits at an untouched cup and never opens by itself |

Dialogue is unchanged.

## How it is built
- The night layer of chapter five has a second, calm kind: dimmer light, no rain and no flashes.
- 6.3 has two voices from outside the room, Ada behind the door and an unknown voice from memory. The shot in
  `vn_staging.json` names them in `offscreen`. The dispatcher accepts a speaker without a portrait only when the shot
  names them; any other unseen speaker still blocks a scene.
- A chapter card may follow a repair in any chapter, so the card of chapter five still comes after the window frame.
- A save from the end of chapter five continues without migration.

## For the owner to agree to by merging
- The four scenes become `runtime_approved`; RM-BEAT-06-POST was marked `optional` and stays optional in the game.
- The 25 lines of 6.1 were marked `manualReview: true`. They were read against the script in this PR and the mark was
  cleared. No separate animation review took place.
- Several planned portraits do not exist (Evelyn deciding with determination, Lucas showing the folder with worry,
  Rowan pointing with focus). Accepted portraits stand in for them.

## Departures from the plan
- RM-REST-006 does not wait for RM-REST-005 and needs no flag. RM-REST-007, 009 and 010 are not used by season one.
- The map does not mark the unsafe places; the plan lists them in words.

## Balance
With 12 random players the median win takes 15 moves of 24, the quickest 9, but one of the twelve did not win even in 40.
This is the hardest story level so far.

## UPDS
As before: the shared VN player, board, cards and buttons are reused; the manor map has no donor.
