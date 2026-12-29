#!/usr/bin/env bash
# Install the game on the connected Android device, start it, press Back in play
# and take a picture after every step.
# Usage: android_launch_check.sh <game.apk> <folder for pictures>
set -euo pipefail
APK="$1"; OUT="$2"
PACKAGE=com.bezdredoff.ravenmanor
export PATH="$PATH:${ANDROID_HOME:-}/platform-tools"
mkdir -p "$OUT"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# After a failure the job log must be enough to see why.
finish() {
  local code=$?
  adb logcat -d > "$OUT/logcat.txt" || true
  if [ "$code" -ne 0 ]; then
    # Who closed the game: the game itself (finish) or Android (relaunch).
    adb logcat -b events -d | grep -E 'configuration_changed|wm_(relaunch|destroy|finish|create|set_resumed)' | tail -40 || true
    adb shell dumpsys window | grep -E 'mCurrentFocus|mFocusedApp|mDisplayRotation' || true
    grep -iE 'godot|raven|AndroidRuntime|DEBUG  ' "$OUT/logcat.txt" | grep -v app_time_stats | head -150 || true
  fi
}
trap finish EXIT

shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
running() { adb shell pidof "$PACKAGE" > /dev/null; }
fail() { shot failed || true; echo "::error::$1"; exit 1; }
# Tap a place given in percent of the screen.
tap() { adb shell input tap $((WIDTH * $1 / 100)) $((HEIGHT * $2 / 100)); }

# A phone that has just started is still finding its network and theme. Each
# such change makes Android restart open apps, so wait until nothing changes.
phone_state() { adb shell dumpsys window | grep -m1 mGlobalConfiguration | sed 's/ s\.[0-9]*.*//'; }
before=""
for attempt in $(seq 1 12); do
  sleep 10
  now="$(phone_state)"
  if [ "$attempt" -ge 4 ] && [ "$now" = "$before" ]; then break; fi
  before="$now"
done
echo "Phone settled after $((attempt * 10)) s"
# The phone's own screen first: if this picture is blank too, the emulator is
# at fault and not the game.
adb shell input keyevent KEYCODE_HOME
sleep 5
shot 0-phone
python3 "$HERE/compare_shots.py" "$OUT/0-phone.png" || true
adb install -r "$APK"
read -r WIDTH HEIGHT < <(adb shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+' | tr x ' ')
adb logcat -c
# Android's own hint about full-screen apps would cover the game.
adb shell settings put secure immersive_mode_confirmations confirmed
# A phone that lies on its side must still show the game upright.
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1
adb shell am start -W -n "$PACKAGE/com.godot.game.GodotAppLauncher" || adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1
# The emulator draws without a graphics card, so the first start can be slow.
for attempt in $(seq 1 12); do
  sleep 10
  running || fail "The game did not stay open after the start"
  shot 1-menu
  if python3 "$HERE/compare_shots.py" "$OUT/1-menu.png"; then break; fi
done
echo "Waited for the menu: $((attempt * 10)) s"
size="$(python3 -c 'from PIL import Image; import sys; print(*Image.open(sys.argv[1]).size)' "$OUT/1-menu.png")"
[ "${size% *}" -lt "${size#* }" ] || fail "The game is not upright: $size"
python3 "$HERE/compare_shots.py" "$OUT/1-menu.png"
# "New game" is the big button on a first start; the guide opens over the menu.
tap 50 75
sleep 6
shot 2-guide
python3 "$HERE/compare_shots.py" "$OUT/2-guide.png" "$OUT/1-menu.png"
# Back closes the guide, and the first scene starts. The next Back is the pause.
adb shell input keyevent KEYCODE_BACK
sleep 12
running || fail "Back closed the game on the guide"
shot 3-first-scene
python3 "$HERE/compare_shots.py" "$OUT/3-first-scene.png" "$OUT/2-guide.png"
adb shell input keyevent KEYCODE_BACK
sleep 4
running || fail "Back closed the game in the middle of play"
shot 4-pause
python3 "$HERE/compare_shots.py" "$OUT/4-pause.png" "$OUT/3-first-scene.png"
if adb logcat -d | grep -E 'SCRIPT ERROR|ShaderGLES3|Parse Error|FATAL EXCEPTION|Fatal signal' | grep -v 'GoogleApi'; then
  fail "Errors in the device log"
fi
echo "PASS on Android: started upright, Back did not close the game"
