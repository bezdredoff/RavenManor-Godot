# CHAPTER-05: the night of the storm

Task IDs: CODE-08-01, VN-RUNTIME-01
Changes: Chapter five is playable on the map: the storm in the hall, a Match-3 level, the wet letters by the library window, a second level, the old correspondence, the talk about it, the morning with Rowan and the carpenter's new frame. During that night the map is dark, lit by lanterns, with rain outside and rare soft flashes.
Verification: Godot 4.7.2 Linux headless suite 109/109, including a new smoke that plays the whole chapter in RU/BE/EN with Continue between steps; the same smoke inside the exported Web package; the hall, the library and the garden looked at in rendered 780x1688 screenshots; `check.ps1` on Windows, a physical phone, frame rate on a phone and sound NOT_RUN.
Owner QA: NOT_RUN. The chapter, its art and its levels are candidates.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player does
| Step | Place | What happens |
| --- | --- | --- |
| `storm` | hall | RM-BEAT-05-01, Ada with a lantern |
| `level7` | hall | RM-LVL-007 "Ready for the storm"; 2 points |
| `wet-letters` | library window | RM-BEAT-05-02 |
| `level8` | library | RM-LVL-008 "Save the archive"; 2 points |
| `old-letters` | desk | clue RM-CLUE-05-OLD-CORRESPONDENCE |
| `other-story` | library | RM-BEAT-05-03; the storm ends |
| `storm-morning` | hall | RM-BEAT-05-04, Rowan and Ada |
| `window-frame` | library window | RM-REST-005 for 4 points, one hammer and one shuffle, then the card "End of chapter five" |

Dialogue is unchanged. As the script asks, the storm has no survival mode, new currency or own mechanic.

## How it is built
- `raven_map_storm.gd` draws the night over the map and under every button. It is on only between RM-BEAT-04-04 and
  RM-BEAT-05-03, read from the save. A prop or a person with `light` in the places file is a lantern.
- Rain falls outside an outline of the house. A flash is one slow pulse every eleven seconds. Reduced motion
  stops both the rain and the flashes.
- The routes name times of day (`storm_night`, `storm_morning`) and a letter (`old_correspondence_read`). The
  dispatcher maps them to a finished scene and a clue. The device clock is never read.
- The library window could not be reached: two signed no-go boxes, around the desk and the globe, were wider than the
  painted things. `noGoReplacements` puts tighter boxes in their place, as was done for the bathroom wall. The signed
  plan itself is unchanged and the merged plan passes the same clearance checks.
- The chapter ends with a piece of work, not a scene, so the chapter card may now follow the card of that work.

## For the owner to agree to by merging
- The four scenes become `runtime_approved`.
- The 13 lines of 5.2 were marked `manualReview: true`. They were read against the script in this PR and
  the mark was cleared. No separate animation review took place.
- Some planned portraits do not exist: Ada reaching into the apron with regret or serving with a dry smile, Evelyn
  investigating with worry, Rowan resting a tool with a smile. Accepted portraits stand in for them.

## Departures from the plan
- RM-REST-005 was planned as the archive shelf. The shelf was already secured in chapter three (RM-REST-004), so 005 is
  the library window frame.
- Rowan's wet jacket and the falling glass exist only in the script; there is no art or sound for them.

## Balance
With 12 random players the median win takes 17 moves of 24 in both levels, the quickest 10 and 11.

## UPDS
As before: the shared VN player, board, cards and buttons are reused; the manor map has no donor.
