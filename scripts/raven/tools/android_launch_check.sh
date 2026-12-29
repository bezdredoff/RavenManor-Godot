#!/usr/bin/env bash
# Install the game on the connected Android device, start it, press Back in play
# and take a picture after every step.
# Usage: android_launch_check.sh <game.apk> <folder for pictures>
set -euo pipefail
APK="$1"; OUT="$2"
PACKAGE=com.bezdredoff.ravenmanor
export PATH="$PATH:${ANDROID_HOME:-}/platform-tools"
mkdir -p "$OUT"
trap 'adb logcat -d > "$OUT/logcat.txt" || true' EXIT

shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
running() { adb shell pidof "$PACKAGE" > /dev/null; }
fail() { shot failed || true; echo "::error::$1"; exit 1; }
# Tap a place given in percent of the screen.
tap() { adb shell input tap $((WIDTH * $1 / 100)) $((HEIGHT * $2 / 100)); }

adb install -r "$APK"
read -r WIDTH HEIGHT < <(adb shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+' | tr x ' ')
adb logcat -c
# A phone that lies on its side must still show the game upright.
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1
adb shell am start -W -n "$PACKAGE/com.godot.game.GodotAppLauncher" || adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1
sleep 25
running || fail "The game did not stay open after the start"
shot 1-menu
size="$(python3 -c 'import struct,sys; d=open(sys.argv[1],"rb").read(24); print(*struct.unpack(">II", d[16:24]))' "$OUT/1-menu.png")"
[ "${size% *}" -lt "${size#* }" ] || fail "The game is not upright: $size"
# "New game" is the first of the buttons below the portraits.
tap 50 "${NEW_GAME_Y:-60}"
sleep 10
shot 2-after-new-game
adb shell input keyevent KEYCODE_BACK
sleep 4
running || fail "Back closed the game in the middle of play"
shot 3-after-back
if adb logcat -d | grep -E 'SCRIPT ERROR|Parse Error|FATAL EXCEPTION|Fatal signal' | grep -v 'GoogleApi'; then
  fail "Errors in the device log"
fi
echo "PASS on Android: started upright, Back did not close the game"
