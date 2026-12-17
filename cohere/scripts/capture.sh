#!/usr/bin/env bash
# Usage: bash scripts/capture.sh <phase-number>
set -uo pipefail
PHASE="${1:?phase number}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
GODOT="${GODOT_BIN:-$(command -v godot || command -v godot4 || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
OUT="docs/captures/phase-$PHASE"; mkdir -p "$OUT"
for size in 375x667 390x844 430x932 1024x1366; do
  "$GODOT" --path . --resolution "$size" -s res://tools/capture/capture_runner.gd -- --out="$OUT" --size="$size" \
    > ".verify/capture-$size.log" 2>&1 || { echo "❌ capture failed for $size"; exit 1; }
done
echo "✅ Captures in $OUT"
