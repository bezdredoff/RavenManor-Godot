# MAP-WEB-01: the manor map opens in the published build

Task IDs: GAME-LOOP-01
Changes: The manor map can be entered in an exported build; service codes are gone from the story step texts; CI plays the first chapter inside the exported package.
Verification: Godot 4.7.2 Linux headless suite, two smokes inside the exported Web package, and the exported Web build played in Chromium at 390x844 and 1893x931 from New game to the map; `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. The published site and a physical phone are not checked.
Status impact: Evidence only; status, priority and approval are unchanged.

## Cause

The owner started a new game, read the prologue and got "Карта поместья сейчас не открывается".

`manor_navigation_source.gd` compares the SHA-256 of the manor picture and of the door art script with the owner's acceptance receipt. An export replaces the picture with an imported texture and the script with compiled code, so both hashes were empty and the accepted map was refused in every exported build. Tests ran from the sources, where the files exist, and stayed green.

## Fix

- A source file that exists is still compared with its pinned hash. When it is absent in an exported package (no `project.godot`) and the imported resource is present, the check is skipped. A source checkout with a missing file still refuses the map. The signed plan is included in the package as is and its hash is always compared. The plan, the receipt and their hashes are not changed.
- If the map is refused for another reason, the player sees the same objective as on the map, not the notes from the slice director. The notes themselves have no codes now.
- `scripts/raven/tools/run_smoke_in_package.sh` runs smokes inside an exported package. The `web-package` job uses it before publication. The previous package fails this check.

## Save and migration

No change.
