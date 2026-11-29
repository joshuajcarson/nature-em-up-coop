#!/usr/bin/env bash
# Balance sweep: solo bot runs over seeds x classes, accelerated (--fixed-fps). One RESULT line each.
#   GODOT=<path> tools/sweep.sh [seeds=1..6] [classes="mycelia solenne"] [game_seconds=600]
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
SEEDS="${1:-1 2 3 4 5 6}"
CLASSES="${2:-mycelia solenne}"
SECS="${3:-600}"
wins=0; runs=0
for s in $SEEDS; do
  for c in $CLASSES; do
    line=$(timeout 300 "$GODOT" --headless --path . --fixed-fps 60 -- --autotest --seed="$s" --class="$c" --bot_seconds="$SECS" 2>&1 | grep -m1 -E "RESULT|SCRIPT ERROR")
    echo "seed=$s class=$c $line"
    runs=$((runs + 1))
    case "$line" in *'"won":true'*) wins=$((wins + 1));; esac
  done
done
echo "wins: $wins/$runs"
[ "$wins" = "$runs" ]
