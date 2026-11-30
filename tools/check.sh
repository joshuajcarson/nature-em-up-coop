#!/usr/bin/env bash
# One-shot project check: palette compliance, GDScript parse, UI end-to-end tests (keyboard + gamepad input,
# everything visible at common resolutions), solo bot run, 2-peer co-op bot run.
#   GODOT=/path/to/godot tools/check.sh          (defaults to `godot` on PATH)
#   tools/check.sh --quick                        (skip the co-op run)
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
fail=0
step() { echo; echo "== $*"; }
# pass only if the run printed a winning RESULT and no script errors
judge() { echo "$1" | grep -E "RESULT|SCRIPT ERROR|NET"; echo "$1" | grep -q "SCRIPT ERROR" && return 1; echo "$1" | grep -q '"won":true'; }

step "palette"
python tools/art/check_palette.py || fail=1

step "import + parse"
# --import alone never compiles the game scripts; booting the main scene for one frame does
out=$("$GODOT" --headless --path . --import 2>&1; timeout 60 "$GODOT" --headless --path . --quit 2>&1)
if echo "$out" | grep -E "SCRIPT ERROR|Parse Error|Failed to load" ; then fail=1; else echo ok; fi

step "GDScript self-checks (tests/test_*.gd)"
for t in tests/test_*.gd; do
  out=$(timeout 60 "$GODOT" --headless --path . -s "res://$t" 2>&1) || fail=1
  echo "$out" | grep -E "^test_|SCRIPT ERROR|Failed to load" || true
  echo "$out" | grep -qE "SCRIPT ERROR|Failed to load" && fail=1  # a script that doesn't compile runs no checks
done

# end-to-end UI tests (tests/e2e.gd): must print "E2E PASS <suite>" and no script errors
e2e() { out=$(timeout 300 "$GODOT" --headless --path . --fixed-fps 60 -- --e2e="$1" 2>&1); echo "$out" | grep -E "E2E|  - |SCRIPT ERROR"; echo "$out" | grep -q "E2E PASS $1" && ! echo "$out" | grep -q "SCRIPT ERROR"; }
step "e2e: menus and gameplay with keyboard and gamepad"
e2e input || fail=1
step "e2e: everything visible at common resolutions"
e2e visible || fail=1

step "site build (docs/vision + game data; every class and area has a page, no broken links)"
site=$(mktemp -d)
python tools/site/build.py --out "$site" || fail=1
rm -rf "$site"

step "solo bot run"
judge "$(timeout 300 "$GODOT" --headless --path . --fixed-fps 60 -- --autotest --seed=${SEED:-3} --bot_seconds=${BOT_SECONDS:-600} 2>&1)" || fail=1

if [ "${1:-}" != "--quick" ]; then
  step "co-op bot run (host + 1 client on localhost)"
  log=$(mktemp)
  timeout 150 "$GODOT" --headless --path . -- --host --seed=${SEED:-3} --class=mycelia --bot_seconds=120 > "$log" 2>&1 &
  hp=$!
  sleep 2
  judge "$(timeout 150 "$GODOT" --headless --path . -- --join=127.0.0.1 --class=solenne --bot_seconds=110 2>&1)" || fail=1
  wait $hp
  judge "$(cat "$log")" || fail=1
  rm -f "$log"
fi

echo; [ $fail = 0 ] && echo "CHECK: ok" || echo "CHECK: FAILED"
exit $fail
