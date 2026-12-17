#!/usr/bin/env bash
# Word Ark verify gate. Usage: bash scripts/verify.sh [quick|full]   (RELEASE=1 adds release gate)
set -uo pipefail
MODE="${1:-quick}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
LOG_DIR="$ROOT/.verify"; mkdir -p "$LOG_DIR"
FAIL=0

find_godot() {
  if [ -n "${GODOT_BIN:-}" ] && [ -x "$GODOT_BIN" ]; then echo "$GODOT_BIN"; return; fi
  for p in \
    "/c/Users/rushank/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" \
    "/Applications/Godot.app/Contents/MacOS/Godot" \
    "/Applications/Godot_mono.app/Contents/MacOS/Godot"; do
    [ -x "$p" ] && { echo "$p"; return; }
  done
  for c in godot godot4 godot3; do command -v "$c" >/dev/null 2>&1 && { command -v "$c"; return; }; done
  echo ""
}
GODOT="$(find_godot)"
if [ -z "$GODOT" ]; then echo "❌ Godot binary not found. Set GODOT_BIN."; exit 1; fi
VER="$("$GODOT" --version 2>/dev/null | head -n1)"
MAJOR="${VER%%.*}"
echo "▶ Godot $VER ($MODE)"
if [ "$MAJOR" -ge 4 ] 2>/dev/null; then HEADLESS="--headless"; else HEADLESS="--no-window"; fi

scan_errors() { # $1 = log file
  if grep -E "SCRIPT ERROR|Parse Error|ERROR: Failed to load|Invalid call|Nonexistent function|Cannot call method|Attempt to call|res://[^ ]+ not found|Identifier .* not declared" "$1" >/dev/null; then
    echo "❌ Engine errors in $1:"; grep -nE "SCRIPT ERROR|Parse Error|ERROR:|Invalid call|Nonexistent function|not found|not declared" "$1" | head -n 40; return 1; fi
  return 0
}

# 0) locked tests unchanged
if [ -f .phase-lock ]; then
  while read -r path sum; do
    [ -z "$path" ] && continue
    if command -v shasum >/dev/null 2>&1; then
      now="$(shasum -a 256 "$path" 2>/dev/null | awk '{print $1}')"
    else
      now="$(sha256sum "$path" 2>/dev/null | awk '{print $1}')"
    fi
    if [ "$now" != "$sum" ]; then echo "❌ Locked test changed: $path"; FAIL=1; fi
  done < .phase-lock
fi

# 1) import / parse
if [ "$MAJOR" -ge 4 ] 2>/dev/null; then
  "$GODOT" $HEADLESS --path . --import > "$LOG_DIR/import.log" 2>&1
else
  "$GODOT" $HEADLESS --path . --editor --quit > "$LOG_DIR/import.log" 2>&1
fi
scan_errors "$LOG_DIR/import.log" || FAIL=1

# 2) forbidden strings / symbols (exported paths only)
FORBIDDEN='Merge Bubbles|MERGE BUBBLES|[Cc]ohere|COH-|GADApplicationIdentifier|GoogleMobileAds|AdMob|admob|StoreKit|SKProduct|SKPayment|RevenueCat|InAppStore|in_app_store|watch ad|Watch Ad|Watch ad'
if grep -RInE "$FORBIDDEN" --include=*.gd --include=*.tscn --include=*.tres --include=*.cfg --include=*.json --include=*.csv --include=*.translation --include=*.po --include=*.plist --include=*.gdip \
   --exclude-dir=.git --exclude-dir=docs --exclude-dir=tests --exclude-dir=tools --exclude-dir=addons --exclude-dir=.godot --exclude-dir=.import --exclude-dir=.verify . ; then
  if git tag -l | grep -qx "phase-1-done" || [ "$(git describe --tags --abbrev=0 2>/dev/null)" = "phase-1-start" ]; then echo "❌ Forbidden strings found"; FAIL=1; else echo "⚠️  Forbidden strings present (allowed only during Phase 0)"; fi
fi

# 3) placeholders in new code
if grep -RInE "TODO|FIXME|lorem|coming soon|Coming soon|placeholder" ark 2>/dev/null | grep -vE "TODO_FROM_JJ|placeholder_text" ; then
  echo "❌ Placeholder markers in res://ark"; FAIL=1
fi

# 4) tests
run_tests() { # $1 dirs
  if [ -f addons/gut/gut_cmdln.gd ]; then
    "$GODOT" $HEADLESS --path . -s addons/gut/gut_cmdln.gd -gdir="$1" -ginclude_subdirs -gexit > "$LOG_DIR/tests.log" 2>&1
  else
    "$GODOT" $HEADLESS --path . -s res://tests/runner/run_tests.gd -- --dirs="$1" > "$LOG_DIR/tests.log" 2>&1
  fi
  local rc=$?
  tail -n 30 "$LOG_DIR/tests.log"
  scan_errors "$LOG_DIR/tests.log" || rc=1
  return $rc
}
if [ "$MODE" = "quick" ]; then
  run_tests "res://tests/unit,res://tests/lint" || FAIL=1
else
  run_tests "res://tests/unit,res://tests/lint,res://tests/characterization,res://tests/scene,res://tests/perf" || FAIL=1
fi

# 5) release gate
if [ "${RELEASE:-0}" = "1" ]; then
  if grep -RInE "TODO_FROM_JJ_[A-Z_]+\s*(:?=)\s*(\"\"|\"TODO_FROM_JJ|false)" ark 2>/dev/null ; then
    echo "❌ Release gate: unresolved TODO_FROM_JJ values"; FAIL=1; fi
fi

if [ $FAIL -ne 0 ]; then echo "❌ VERIFY FAILED ($MODE)"; exit 1; fi
echo "✅ VERIFY PASSED ($MODE)"
