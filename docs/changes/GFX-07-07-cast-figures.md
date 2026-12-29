# GFX-07-07: Ada, Rowan and Lucas stand on the map at full height

Task IDs: GFX-07-07, GFX-07-08, CODE-08-01, VN-RUNTIME-01
Changes: Whoever waits for Evelyn on the map is now a full-height figure in her proportions instead of a portrait in a ring.
Verification: Godot 4.7.2 Linux headless suite 107/107, including the chapter smokes with a new check of figure size, foot line, overlap and reduced motion; every step with a person looked at in rendered 780x1688 screenshots; `check.ps1` on Windows and a physical phone NOT_RUN.
Owner QA: NOT_RUN. The owner asked for these figures on 2026-12-29; the drawn figures themselves are candidates until the owner accepts them.
Status impact: Evidence only; status, priority and approval are unchanged.

## What the player sees
| Person | Step | In their hands |
| --- | --- | --- |
| Ada | morning tea in the hall | tray |
| Rowan | at the front door | toolbox |
| Ada | household book, kitchen | keys |
| Ada | lunch, kitchen | teacup |
| Lucas | library door | folder |
| Lucas | library | folder, open hand |
| Ada | library, last morning | nothing |

- A figure breathes slightly and stops with reduced motion. A thin gold ring on the floor marks that it can be
  tapped. Whoever stands lower on the floor covers the other, Evelyn included.
- Lucas moved: at the door the scene button hid his feet, and in the library he stood too close to Evelyn.
- Only these three people appear in the staging of all chapters. Extra poses for later chapters are baked too:
  lantern, letters, thermos, garden gloves, childhood box, folder shown.

## How the figures are made
`assets/raven/chibi/cast/bake_cast.py` bakes them from the accepted VN portraits; `--check` compares the
committed pixels. The production bible forbids simply shrinking a portrait, because the head would vanish at
62 pixels. The script rebuilds the proportions: the head keeps its size, the body under it is narrower, the
torso and the legs are shorter, about four heads in all like Evelyn. Faces, clothes and hair stay the accepted
ones. They share Evelyn's 256x512 frame and foot point. The portraits themselves are unchanged.

Rowan's portrait tilts the head to one side, which looked broken on the small figure (owner's remark, 2026-12-29),
so the script turns it upright and centres it over the shoulders. The portrait in the scenes keeps its tilt.

Limits: one front view each and no walk clip, so nobody but Evelyn walks. A hand-drawn set may replace the
files later without code changes.

## UPDS
No donor: UPDS has no walkable house with standing characters.
