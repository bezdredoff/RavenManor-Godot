# VN-RUNTIME-03: closer characters who blink, talk and react

Task IDs: VN-RUNTIME-03, CODE-03-02, GFX-06-04
Changes: Characters in story scenes stand closer (cut at the thigh), blink, move the mouth while speaking, react to what is said and change expression on every line. 23 new expressions, closed eyes and an open mouth for all 51 faces, 6 new poses. Text, scene order, choices, saves and the 62 accepted portraits are unchanged.
Verification: Godot 4.7.2 Linux headless, after merging main: `check_data.sh` and all 118 smokes of `check.sh`, run in four parts. The first run had one failure, `vn_studio_backgrounds_smoke.gd`, which expected the old portrait size; it now asks the shared layout and passes. New `vn_living_portraits_smoke.gd` checks every directed line, face, pose and reaction. Looked at: one line of each of the 28 scenes at 390x844, two scenes at 320x568 and 1280x720, a film of seven lines. After the owner's remarks on breathing and on Rowan's mouth: the change measured on rendered frames at 60 per second (at most 0.2 px a frame, one rise and one fall per breath), all 18 talking smiles looked at enlarged, a new film, and again `check_data.sh` and all 118 smokes. Two Studio export smokes failed in that run on exports left by the previous one and passed with a clean data folder. Web export, `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: NOT_RUN. All new art is a candidate until the owner accepts it.
Status impact: Evidence only; status, priority and approval are unchanged.

## Why
The owner asked to look again at the micro-animations and at the framing of the novel, to compare with UPDS, to go through what the backlog still had for emotions and movements, to make a list of drawings for ComfyUI and to draw what was missing.

## Framing
`raven_vn_portrait_layout.gd`. One character is drawn 1.12 of the screen high, two 1.03, three 0.90, so the dialogue panel cuts them at the thigh. Before, they stood almost at full height. The layer is clipped at the lower edge of the panel, or the legs would show under it. The speaker stands in front.

## Movement
`raven_vn_portrait_rig.gd` and `raven_vn_portrait.gdshader`.
- Breathing is the one of UPDS: the whole figure rises by 1.8 % of its height and sinks again in 2.8 s, CSS ease-in-out each way, everybody in step. A first version moved the chest and the head apart by a few tenths of a percent; the owner saw it as twitching (2026-12-31), so it was removed.
- Blinking every few seconds, sometimes twice. The mouth moves for about as long as it takes to say the page. A smiling face talks with a smiling mouth: 18 smiles have a talking mouth of their own (17 drawings), because the common one was a small round mouth on top of the smile (seen by the owner on Rowan, 2026-12-31). Lips take 0.05 s to open.
- The listener is a little darker and smaller.
- Twelve reactions: hop, shake, lean, nod, recoil, sigh, droop, glance, straighten, tilt, sway, long blink.
- Three gestures of `character_performance.json` change the drawing for 1.9 s and return: hair tuck, glasses, sleeve; reaching into the apron is the fourth. The others are played as a reaction.
- Reduced motion switches all of it off; expressions and poses stay.

## Direction
`data/raven/production/vn_direction.json` gives 279 lines an expression, and where it helps a pose and a reaction. It is a separate layer: the checked staging and cue catalogs stay as they are. The only line without it is spoken off screen (`RM-BEAT-06-03-L004`).

## Art
`tools/vn-faces/README.md` is the list for ComfyUI with prompts, settings and how to run it. Heads of the accepted poses are pixel-identical to the neutral portrait, so one small patch of a face fits every pose of that character. Evelyn has four more heads on her story drawings and got her own patches for them.
`evelyn/arms_folded` shows one hand holding the other arm, not folded arms. It was kept because it suits her.

## Web package
Portraits are now imported there with the longest side 1536 px instead of 1024, because they are shown larger. By estimate this adds about 10 MB.

## Known flaws of the drawings
Enlarged, Ada keeps a dark outer corner of the eye while blinking. In the game this lasts a fraction of a second.

## UPDS
`UPDS-godot@01834af5d72c8d9d121b2dfe4638236becdfc6b9`: `scripts/vn/portrait_motion_rig.gd` (blob `566980b6586e45da8a8efbc651ab7532c0a0ccbd`), `data/eyelids.json` (blob `772511722e89eacd0ad8312ba7ae229bc0ef8672`). Decision: adapter. Taken: the framing, the blink as an overlay, dimming of the listener, hop, shake and lean. Different: the overlay also carries the whole expression and the mouth, so a face is not drawn again for each pose. No UPDS art or text is used. Not taken: insert cards with close-ups; Raven has no such drawings.

## Not covered
`hall_tea_vn.gd`, the old pilot in the Prototype Lab. Real frame-by-frame animation of hands.

## Rollback
Revert the merge. Saves and preferences are unaffected.
