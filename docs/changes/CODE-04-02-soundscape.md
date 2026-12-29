# CODE-04-02: sound and atmosphere in all six chapters

Task IDs: CODE-04-02
Changes: Eight pieces of music, ten loops of house, garden and weather, and about forty single sounds replace the two synthesized 12-second loops and the beeps. Every room, scene and level has its own sound; the storm of chapter five has rain, wind and thunder.
Verification: Godot 4.7.2 Linux headless suite 155/155 and the data checks; the audio, licences and chapter five smokes inside the exported Web package; the Web build played in Chromium with its audio output measured; menu, hall, kitchen, library, garden, storm, a level and the ending recorded with sound from the running game. A physical phone and `check.ps1` on Windows NOT_RUN.
Owner QA: NOT_RUN. Nobody has listened to the music yet; it was checked by measurement and in a recorded playthrough.
Status impact: Evidence only; status, priority and approval are unchanged.

## What was wrong
- The map, the scenes and the levels of all chapters shared one loop, at about -49 LUFS with the default settings. That is practically silence.
- Walking, doors, map buttons, cards and the storm had no sound of their own. A new effect cut off the last one.
- UPDS plays "swap" and "reshuffle" on the board; Raven did not.

## How it works
- `data/raven/raven_soundscape.json` says what is heard: rooms, dark hours, scenes, single lines (a stage direction such as the knock in 2.1 or the glass in 5.1), cards and effects with their vibration.
- `raven_audio_runtime.gd` is told where Evelyn is (`enter_room`, `enter_scene`, `enter_level`) and what happened. It decides and saves nothing about the story.
- `raven_audio_layer.gd` fades one track into another. A track heard before goes on from its last place.
- Music has its slider; effects and surroundings share the other one. No new setting, no change of saved preferences.
- In the storm the walls dampen the rain and the garden does not. Thunder follows a flash of the map by one to two seconds, at most every 16 seconds. With reduced motion there are no flashes, and thunder still comes on its own.
- The hall clock stays silent on purpose: in scene 2.1 Ada says that it stopped long ago.
- Every button clicks. A button with a sound of its own does not click as well.
- Chains of cascades climb a scale.

## Web
- Music and surroundings are streamed (`playback_type`), effects stay samples. As a sample a long track was unpacked at once, which stopped the game for 0.3 s on a desktop, and it had a gap where it repeats.
- `audio/driver/output_latency.web` is 200 ms, so a slow frame does not interrupt the music. Effects do not go through that buffer. While a new screen loads, the music can still pause.

## Sources and rights
- The music was written for this game in `scripts/raven/tools/sound/score.py`; no borrowed tunes. It is played with the FluidR3 GM sound font by Frank Wen, MIT licence, shown on the licences screen.
- Weather, steps, doors, paper and glass are computed in `nature.py`. There are no recordings and no other rights.
- `python3 scripts/raven/tools/sound/make.py` builds all files again. The files add about 8 MB to the packages.

## UPDS
`UPDS-godot@738bdd1`: `scripts/ui/menu_audio.gd` (blob `1f98497`) remains the source of the activation, focus and vibration rules; adapter. Cue names, vibration patterns and the notes of the Match-3 cues are those of `data/menu_audio.json`; other instruments play them. `scripts/audio_synthesis.gd` is no longer used here: it makes 12-second loops of plain tones, which cannot carry weather or a theme for each chapter. The clear, swap and reshuffle cues follow `match3_screen.gd`.

## Not checked
Loudness and taste on a physical phone and in headphones, Safari on iPhone, vibration, `check.ps1` on Windows.

## Rollback
Revert the merge. Saves and preferences are unaffected.
