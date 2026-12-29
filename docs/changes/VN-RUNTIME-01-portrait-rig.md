# VN-RUNTIME-01: characters in story scenes no longer twitch

Task IDs: VN-RUNTIME-01
Changes: New `raven_vn_portrait_rig.gd` gives every character in every story scene the UPDS breathing, entrance and change of pose. The two old `breathe` cues of scene 2.1 are removed.
Verification: Rendered frames of scene 2.1 measured before and after (below); new `vn_portrait_rig_smoke.gd` goes through all 28 scenes; Godot 4.7.2 Linux headless suite. Phone, Web and Windows NOT_RUN.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## What was wrong
Scene 2.1 was the only one with breathing. It scaled the whole drawing around its centre by about 1 % every 1.6 s. Godot rounds the position of a `Control` to whole pixels but does not round its scale, so the drawing grew smoothly and was thrown back a pixel again and again.

Skirt of Ada, frames at 780x1688 and 60 frames per second:

| | largest step in one frame | changes of direction |
|---|---|---|
| before | 1.75 px | 36 in 2.3 s |
| after | 0.48 px | 2 in 3 s (one breath in, one out) |

Two more jumps: the characters were created anew on every line, and a new pose replaced the old one in a single frame.

## How it works
- The view keeps position and size. All idle motion is on a `Node2D` inside the rig, which keeps fractions of a pixel.
- A breath lifts the drawing by 1.8 % of its height in 2.8 s and never stretches it.
- A character who stays on stage keeps the node between lines. A new pose fades over 0.18 s, an entrance takes 0.24 s, a leaving character fades out.
- Reduced motion puts everyone at rest at once.
- The entrance slides of scene 2.1 stay as reviewed. The FX runtime still supports looped breath from Studio; do not add such a cue to a game scene, it would come on top of the rig.
- While FX are active only the background and the characters are laid out each frame, not the whole screen.

## UPDS
`UPDS-godot@237609e`: `scripts/vn/portrait_motion_rig.gd` (blob `3564643`), adapter. Same cycle, amplitude and durations. Differences: a cosine instead of a baked `AnimationPlayer` curve, the `Node2D` against rounding, and nodes kept between lines instead of a snapshot. Not taken: blinking (Raven has no drawings with closed eyes), dimming of the listener, hop, shake and lean (Raven staging has no such data).

## Not covered
`hall_tea_vn.gd`, the old pilot of 2.1 in the Prototype Lab, has no breathing now.

## Rollback
Revert the merge. Saves and preferences are unaffected.
