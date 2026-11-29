#!/usr/bin/env bash
# Export the Windows and Linux builds, smoke-test the one this machine can run, and zip both into dist/.
#   GODOT=<godot> tools/ci/export.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
rm -rf build dist
mkdir -p build/windows build/linux dist
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Windows Desktop" build/windows/NatureEmUp.exe
"$GODOT" --headless --path . --export-release "Linux" build/linux/NatureEmUp.x86_64
test -s build/windows/NatureEmUp.exe && test -s build/linux/NatureEmUp.x86_64
chmod +x build/linux/NatureEmUp.x86_64

# the exported game itself must play a solo bot run to a win (catches missing files, e.g. the palette)
bin=build/linux/NatureEmUp.x86_64
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) bin=build/windows/NatureEmUp.exe;; esac
out=$(timeout 300 "$bin" --headless --fixed-fps 60 -- --autotest --seed=3 --bot_seconds=600 2>&1 || true)
echo "$out" | grep -E "RESULT|SCRIPT ERROR|ERROR" || true
echo "$out" | grep -q '"won":true' && ! echo "$out" | grep -q "SCRIPT ERROR" || { echo "smoke test failed: $bin"; exit 1; }

(cd build/windows && zip -qr ../../dist/NatureEmUp-windows.zip .)
(cd build/linux && zip -qr ../../dist/NatureEmUp-linux.zip .)
ls -la dist
