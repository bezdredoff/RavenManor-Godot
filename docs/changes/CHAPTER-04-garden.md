# CHAPTER-04: the fourth chapter in the garden and the conservatory

Task IDs: CODE-08-01, VN-RUNTIME-01
Changes: The garden and the conservatory open on the map: Rowan at the fence, a Match-3 level of a new shape on the path, the glazier, the conservatory from inside, the old box, the child's map and the rainy evening.
Verification: Godot 4.7.2 Linux headless suite 108 checks: 107 passed in the full run, the new chapter IV smoke passed after its own helper was corrected; the same smoke inside the exported Web package; every step looked at in rendered 780x1688 screenshots; `check.ps1` on Windows, a physical phone and sound NOT_RUN.
Owner QA: NOT_RUN. The owner asked for this chapter on 2026-12-29; the chapter, its art and its level are candidates.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player does
| Step | Place | What happens |
| --- | --- | --- |
| `garden` | garden, by the fence | RM-BEAT-04-01; the garden door opens when chapter three ends |
| `level6` | garden | RM-LVL-006 "The conservatory path", an eight-sided board; 2 points |
| `glazier` | conservatory steps | RM-REST-008 for 2 points, one hammer and one shuffle; the conservatory opens |
| `conservatory` | conservatory | RM-BEAT-04-02 |
| `box` | bench | RM-BEAT-04-03 |
| `child-map` | bench | clue RM-CLUE-04-CHILD-MAP; the old service wing stays closed |
| `evening` | conservatory | RM-BEAT-04-04, then the card "End of chapter four" |

Dialogue is unchanged.

## How it is built
- The signed painting already has the garden, its paths and the closed conservatory, so both rooms are places
  in `manor_story_places.v1.json`. The merged plan passes the same clearance checks.
- `assets/raven/map/tools/compose_garden.py` makes the two missing pieces out of the same painting: a short
  flagstone link between two paths and the inside of the conservatory (kitchen tiles, garden flowers, hall
  plants, new frame lines). The painting itself is unchanged.
- The conservatory roof is painted shut. A prop with `inside` is shown only while Evelyn is in its room, so
  the roof opens around her and closes when she leaves.
- The garden is at the top edge of the painting, where the card with the objective covered it. The view may now
  go up by the height of that card; the strip behind the card is the mirrored edge of the painting.
- Both doors follow from the save (RM-BEAT-03-04 and RM-REST-008), so an older save needs no migration.
- The level uses `boardHoles`, which the shared engine and board already supported.
- Rowan's portraits "resting tool, focused" and "pointing, focused" do not exist. Staging and cues of 4.1 and
  4.3 use the accepted neutral ones, as GFX-05-08 did for earlier chapters.
- The four scenes are `runtime_approved` in this branch. Merging the PR is the owner's agreement to that.

## Departures from the plan
- The planning data put the conservatory behind the kitchen. The painting has it in the garden; the map follows
  the painting.
- RM-REST-008 does not wait for RM-REST-007, which no chapter uses yet.
- The script has day and evening. Only the scene backgrounds change; the map has one light.

## Balance
With 12 random players the median win takes 17 moves of 24, the quickest 12; no legal first move wins it.

## UPDS
As before: the shared VN player, board, cards and buttons are reused; the manor map has no donor.
