#!/usr/bin/env bash
# Runs every check headless. Set GODOT if the binary isn't found.
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-}"
if [ -z "$godot" ]; then
  godot="$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)"
fi

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

run() {
  echo "== $1"
  shift
  "$godot" --headless --path . "$@" 2>&1 | tee "$log"
  # Godot exits 0 after many script errors, so look for them too.
  if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load|^ERROR:' "$log"; then
    echo "Errors in the log above." >&2
    exit 1
  fi
}

run "Import" --import
run "Unit tests" --script res://tests/unit.gd
run "Touch controls" --fixed-fps 60 --script res://tests/touch.gd -- --touch
run "Controller" --fixed-fps 60 --script res://tests/gamepad.gd -- --touch
run "Bot playthrough" --fixed-fps 60 --script res://tests/playthrough.gd
echo "All checks passed."
