# CODE-10-01: Windows and Android builds

Task IDs: CODE-10-01, GAME-QA-01
Changes: Export presets for Windows (one `.exe`), Android (`.apk`) and Google Play (`.aab`); upright screen on phones; the Android Back button no longer closes the game in the middle of play; an Android launcher icon cut from the approved app icon; a licences screen in the settings; the temporary Onoe sheets left out of the Windows and Android packages; a GitHub workflow that builds everything and starts the game on Windows and on an Android emulator.
Verification: See "Checked" below; a physical phone, a physical Windows PC, sound and speed NOT_RUN.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## What was wrong for a phone
- The project had no screen orientation, so Android would have opened the 390x844 game lying on its side. It is now
  upright, as in UPDS.
- Godot closes a game on Back by default. `raven_back_button.gd` closes the top dialog first, then asks the open
  screen (`go_back()`), and leaves the game only from the main menu. In a scene or a level Back opens the pause.
- 64-bit Android needs `import_etc2_astc`. No picture of the game uses that format, so the art does not change.

## Licences and placeholder art
- Settings, "Licences": the three fonts (OFL), Godot and its parts, in the GAME-UI-03 style. The texts come from the font
  files in the package and from the engine itself, so an engine update keeps them right. Export presets now include
  `*-OFL.txt`; before that no package had them.
- RM-DEC-016: Onoe may not ship. `assets/prototypes/` stays out of the Windows and Android packages, and the workflow
  fails if the sheets come back. They remain in the repository and in the Web package, where the Prototype Lab
  (`?lab`) still draws them. The Lab button does not exist in release builds for Windows and Android.
- `onoe_visual.gd` loads the sheets only when it draws them, because Evelyn reuses its direction helper.

## Decisions that are hard to change after the first publication
- `package/unique_name` is `com.bezdredoff.ravenmanor`, approved by the owner on 2026-12-29. Never change it after the first upload.
- `config/version` is `0.9.0`, `version/code` is 1. Every later upload needs a larger `version/code`.

## How to build
- GitHub: Actions, "Windows and Android test builds", Run workflow. Files are kept for 14 days.
- For now builds are only installed directly; Google Play is on hold by the owner's decision.
- Files are signed with a throwaway key. A store needs the owner's own key; it must never be committed.
- Keep the root painting `a_detailed_top_down_...png` in every package: the map doors use it.

## Checked
- `tests/raven/back_button_smoke.gd`, in `check.sh` and `check.ps1` (`check.ps1` itself NOT_RUN).
- All six chapters, the player screens, Back and the licences inside the exported Windows and Android packages.
- The workflow result is in the pull request.

## UPDS
`UPDS-godot@774faeb`: `window/handheld/orientation=1` reused as is. It has no Android or Windows preset and does not
handle Back, so `raven_back_button.gd` is new. Its dialogs close on Escape (`ui_cancel`), one dialog at a time; the same
order is kept here.
