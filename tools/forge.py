"""Check, start and stop the local Stable Diffusion WebUI Forge used by tools/art/forge_generate.py.

    python tools/forge.py status          # running / starting / stopped, model, GPU memory
    python tools/forge.py start           # start if needed and wait until the API answers
    python tools/forge.py stop            # shut Forge down and free the GPU

Forge's folder comes from FORGE_HOME, else the maintainer's path in CLAUDE.md. It must contain run.bat
(the one-click Windows package) with --api in webui/webui-user.bat. Exit code 0 = the command's goal holds.
"""
import argparse
import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

URL = os.environ.get("FORGE_URL", "http://127.0.0.1:7860")
DEFAULT_HOMES = [r"C:\bench\image-gen"]  # maintainer's machine (CLAUDE.md); others set FORGE_HOME
ROOT = Path(__file__).resolve().parents[1]
STYLE = json.loads((ROOT / "art" / "forge_style.json").read_text(encoding="utf-8"))


def home() -> Path:
    for h in [os.environ.get("FORGE_HOME"), *DEFAULT_HOMES]:
        if h and (Path(h) / "run.bat").exists():
            return Path(h)
    sys.exit("Forge not found: set FORGE_HOME to the folder that holds run.bat (see docs/FORGE_SETUP.md)")


def api(path: str, timeout: float = 3.0):
    """JSON from the Forge API, or None if it isn't answering."""
    try:
        with urllib.request.urlopen(URL + path, timeout=timeout) as r:
            return json.loads(r.read() or b"null")
    except Exception:
        return None


def forge_pids(h: Path) -> list[int]:
    """Python processes belonging to this Forge install."""
    if os.name != "nt":
        out = subprocess.run(["pgrep", "-f", str(h / "webui")], capture_output=True, text=True).stdout
        return [int(p) for p in out.split()]
    # Forge runs its bundled Python as plain `python launch.py`, so match the executable's folder, not the command line
    ps = (f"Get-CimInstance Win32_Process | Where-Object {{ $_.Name -eq 'python.exe' -and "
          f"($_.ExecutablePath -like '{h}*' -or $_.CommandLine -like '*{h}*') }} | ForEach-Object {{ $_.ProcessId }}")
    out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout
    return [int(p) for p in out.split() if p.strip().isdigit()]


def gpu() -> str:
    try:
        out = subprocess.run(["nvidia-smi", "--query-gpu=name,memory.used,memory.total", "--format=csv,noheader"],
                             capture_output=True, text=True, timeout=10).stdout.strip()
        return out or "unknown"
    except Exception:
        return "nvidia-smi not available"


def state(h: Path) -> str:
    if api("/sdapi/v1/options") is not None:
        return "running"
    return "starting" if forge_pids(h) else "stopped"


def status(h: Path) -> int:
    s = state(h)
    print(f"forge: {s}  ({URL}, {h})")
    if s == "running":
        opts = api("/sdapi/v1/options") or {}
        model = opts.get("sd_model_checkpoint", "?")
        want = STYLE["checkpoint"]
        print(f"model: {model}" + ("" if want.split('.')[0] in str(model) else f"  (style wants {want}; generation switches to it)"))
        prog = api("/sdapi/v1/progress?skip_current_image=true") or {}
        busy = (prog.get("state") or {}).get("job_count", 0)
        print("busy: generating" if busy else "busy: idle")
    elif s == "starting":
        print(f"processes: {forge_pids(h)}  (log: {h / 'forge_run.log'})")
    print(f"gpu: {gpu()}")
    return 0 if s == "running" else 1


def start(h: Path, timeout: float) -> int:
    if state(h) == "running":
        print("forge: already running")
        return 0
    proc = None
    if not forge_pids(h):
        log = open(h / "forge_run.log", "w", encoding="utf-8")
        flags = getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0) | getattr(subprocess, "CREATE_NO_WINDOW", 0)
        # stdin=DEVNULL: run.bat ends in `pause` when Forge crashes; with no console input it exits instead of hanging
        proc = subprocess.Popen(["cmd", "/c", "run.bat"], cwd=h, stdout=log, stderr=subprocess.STDOUT,
                         stdin=subprocess.DEVNULL, creationflags=flags)
        print(f"forge: starting (log: {h / 'forge_run.log'})")
    deadline = time.time() + timeout
    while time.time() < deadline:
        if api("/sdapi/v1/options") is not None:
            print(f"forge: running after {int(timeout - (deadline - time.time()))}s")
            return 0
        if (proc is None or proc.poll() is not None) and not forge_pids(h):  # launcher gone and no Forge Python
            tail = (h / "forge_run.log").read_text(encoding="utf-8", errors="replace").splitlines()[-15:]
            print("forge: exited during startup. Last log lines:\n  " + "\n  ".join(tail))
            return 1
        time.sleep(3)
    print(f"forge: not answering after {int(timeout)}s; still starting? check {h / 'forge_run.log'}")
    return 1


def stop(h: Path) -> int:
    pids = forge_pids(h)
    if not pids:
        print("forge: already stopped")
        return 0
    for pid in pids:
        if os.name == "nt":
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(pid)], capture_output=True)
        else:
            subprocess.run(["kill", str(pid)], capture_output=True)
    for _ in range(20):
        if not forge_pids(h):
            print(f"forge: stopped  (gpu: {gpu()})")
            return 0
        time.sleep(1)
    print(f"forge: still running: {forge_pids(h)}")
    return 1


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["status", "start", "stop"])
    ap.add_argument("--timeout", type=float, default=600, help="seconds start waits for the API (first launch is slow)")
    a = ap.parse_args()
    h = home()
    sys.exit({"status": lambda: status(h), "start": lambda: start(h, a.timeout), "stop": lambda: stop(h)}[a.command]())


if __name__ == "__main__":
    main()
