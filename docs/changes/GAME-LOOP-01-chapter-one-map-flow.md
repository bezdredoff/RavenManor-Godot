# GAME-LOOP-01: Chapter I can be finished on the manor map

Task IDs: GAME-LOOP-01
Changes: Bathroom repair and childhood object become map actions; off-screen map targets are pinned inside the view; objective line, result cards and chapter ending; one new smoke in both runners.
Verification: Godot 4.7.2 Linux headless, see "Tests" below; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. Physical phone, touch and the new RU/BE/EN copy need owner review.
Status impact: GAME-LOOP-01 evidence only; status, priority and approval are unchanged.

## What was broken

1. After `RM-LVL-003` the repair (`restore2`) and the childhood object (`clue`) existed only inside the embedded QA screen. Leaving at either step and choosing Continue opened the map with nothing to do, so the save could not progress.
2. A portrait view is narrower than the corridor and the camera cannot be panned. On entering the corridor, the bedroom door button was off screen, and only the way back to the hall was visible.
3. The door foreground (z 12) was drawn over map buttons (z 10).
4. The repair, the keepsake and the chapter ending showed `RM-VS-01` QA text with Save, Reload and Reset buttons.

## How it works now

- `raven_slice_director.gd` lists `MAP_ACTION_STEPS`. In the normal game only the map completes them, after a confirmed physical arrival and one atomic save, through the existing `raven_hotspot_gameplay_bridge.gd` and reducer events. The Prototype Lab flow keeps its QA screen.
- `RM-HS-003` uses its existing corridor anchor. The signed world plan has no `RM-HS-004` anchor, so `PRODUCTION_STORY_BINDINGS` in `raven_gameplay_host.gd` inspects the object from the approved bedroom work point `RM-HS-002`. The plan and its SHA receipt are untouched. If a dedicated anchor is approved later, remove that binding.
- `raven_player_map.gd::_layout_targets` keeps every target between the two HUD panels and apart from the others.
- `raven_map_guidance.gd` holds the RU/BE/EN objective and card copy. `raven_map_notice.gd` draws the card. Cards appear after the save, so closing the game on one loses nothing.

## Reuse decision

New Raven-only code: map navigation and restoration are Raven-specific under `AGENTS.md`. Story, reducer, store, VN and Match-3 are reused as is. `UPDS-godot` was not accessible in this session, so a donor comparison for the result card is NOT_DONE.

## Save and migration

No schema, ID or catalog change. Saves already stuck at `restore2` or `clue` continue from that step.

## Tests

- New `tests/raven/chapter_one_map_flow_smoke.gd`: real map, host, actor, VN and all three story boards in RU/BE/EN at 320x568, 430x932 and 390x844. It reopens the map on every step, checks that buttons are on screen and apart, and rejects a failed write.
- `game_loop_01a_hotspot_bridge_smoke.gd`: `RM-HS-004` is now a known but locked hotspot; `RM-HS-001` covers the unmapped case.

## Rollback

Revert the PR. Saves remain valid because only existing events are written.
