#!/usr/bin/env bash
# Run smokes from tests/raven inside an exported package. Tests started from the
# sources cannot notice files that an export leaves out or converts.
# Usage: run_smoke_in_package.sh <godot> <index.pck> <smoke.gd> [<smoke.gd>...]
set -euo pipefail
GODOT="$1"; PACK="$(realpath "$2")"; shift 2
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export XDG_DATA_HOME="$WORK/user"
# The package has no tests, so they are read from a copy next to it.
cp -r "$ROOT/tests" "$WORK/tests"
find "$WORK/tests" -name '*.gd' -exec sed -i "s#res://tests/#$WORK/tests/#g" {} +
cd "$WORK"
for smoke in "$@"; do
  expected="$(grep -oE 'print\("[^"%]+' "$ROOT/tests/raven/$smoke" | tail -1 | cut -c8-)"
  test -n "$expected"
  timeout 240 "$GODOT" --headless --main-pack "$PACK" --script "$WORK/tests/raven/$smoke" > log.txt 2>&1 || { cat log.txt; exit 1; }
  if grep -qE 'SCRIPT ERROR|Parse Error' log.txt || ! grep -qF "$expected" log.txt; then
    cat log.txt; echo "::error::$smoke failed inside the exported package"; exit 1
  fi
  echo "PASS in package: $smoke"
done
