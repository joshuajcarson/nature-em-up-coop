"""ON HOLD (2026-11-30): the maintainer chose hand-drawn ASCII pixel art; do not use until they say otherwise.

Check, start and stop the local Stable Diffusion WebUI Forge used by tools/art/forge_generate.py.

    python tools/forge.py status          # running / starting / stopped, model, GPU memory
    python tools/forge.py start           # start if needed, wait until the API answers, arm the idle auto-stop
    python tools/forge.py start --idle 0  # same, but never auto-stop
    python tools/forge.py stop            # shut Forge (and its watchdog) down and free the GPU

Idle auto-stop: start launches a small detached watchdog that asks Forge every 15 s whether it is generating.
After --idle minutes (default 30, or FORGE_IDLE_MINUTES) with no generation from anyone, it stops Forge,
so a lull in a session or switching to other things on the PC frees the GPU without anyone remembering to.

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
    out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, **QUIET, text=True).stdout
    return [int(p) for p in out.split() if p.strip().isdigit()]


WATCHDOG_POLL = 15  # seconds
# helper commands (PowerShell, taskkill, nvidia-smi) must not flash a console window, which they do when
# started from the windowless watchdog
QUIET = {"creationflags": 0x08000000} if os.name == "nt" else {}  # CREATE_NO_WINDOW


def alive(pid: int) -> bool:
    if os.name != "nt":
        try:
            os.kill(pid, 0)
            return True
        except OSError:
            return False
    import ctypes  # os.kill(pid, 0) on Windows terminates the process, so ask the kernel instead
    k = ctypes.windll.kernel32
    handle = k.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
    if not handle:
        return False
    code = ctypes.c_ulong()
    k.GetExitCodeProcess(handle, ctypes.byref(code))
    k.CloseHandle(handle)
    return code.value == 259  # STILL_ACTIVE


def wd_file(h: Path) -> Path:
    return h / ".forge_watchdog.json"


def wd_state(h: Path) -> dict:
    try:
        st = json.loads(wd_file(h).read_text(encoding="utf-8"))
        return st if alive(int(st.get("pid", 0))) else {}
    except (OSError, ValueError):
        return {}


def mark_active(h: Path) -> None:
    """Restart the idle clock (start does this; the watchdog does it whenever Forge is generating)."""
    st = wd_state(h)
    if st:
        st["last_active"] = time.time()
        wd_file(h).write_text(json.dumps(st), encoding="utf-8")


def ensure_watchdog(h: Path, idle_min: float) -> None:
    if idle_min <= 0:
        print("auto-stop: off")
        return
    if wd_state(h):
        mark_active(h)
        print(f"auto-stop: armed, after {wd_state(h).get('idle_min')} idle minutes")
        return
    flags = 0
    if os.name == "nt":  # fully detached so it outlives this terminal and the agent session
        flags = 0x00000008 | 0x00000200  # DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP
    subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "watchdog", "--idle", str(idle_min)],
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     creationflags=flags, close_fds=True)
    print(f"auto-stop: armed, after {idle_min:g} idle minutes")


def watchdog(h: Path, idle_min: float) -> int:
    st = {"pid": os.getpid(), "idle_min": idle_min, "last_active": time.time()}
    wd_file(h).write_text(json.dumps(st), encoding="utf-8")
    def log(msg: str) -> None:
        with open(h / "forge_watchdog.log", "a", encoding="utf-8") as f:
            print(time.strftime("%Y-%m-%d %H:%M:%S"), msg, file=f)
    log(f"watching, auto-stop after {idle_min:g} idle minutes")
    try:
        while True:
            time.sleep(WATCHDOG_POLL)
            if not forge_pids(h):
                log("forge is gone; watchdog exiting")
                return 0
            prog = api("/sdapi/v1/progress?skip_current_image=true") or {}
            busy = (prog.get("state") or {}).get("job_count", 0) or prog.get("progress", 0)
            try:
                st = json.loads(wd_file(h).read_text(encoding="utf-8"))
            except (OSError, ValueError):
                st = {"pid": os.getpid(), "idle_min": idle_min, "last_active": time.time()}
            if busy:
                st["last_active"] = time.time()
                wd_file(h).write_text(json.dumps(st), encoding="utf-8")
            if time.time() - float(st["last_active"]) > idle_min * 60:
                log(f"idle for {idle_min:g} minutes; stopping forge")
                stop(h)
                return 0
    finally:
        try:
            if json.loads(wd_file(h).read_text(encoding="utf-8")).get("pid") == os.getpid():
                wd_file(h).unlink()
        except (OSError, ValueError):
            pass


def gpu() -> str:
    try:
        out = subprocess.run(["nvidia-smi", "--query-gpu=name,memory.used,memory.total", "--format=csv,noheader"],
                             capture_output=True, **QUIET, text=True, timeout=10).stdout.strip()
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
    st = wd_state(h)
    if st:
        idle = (time.time() - float(st["last_active"])) / 60
        print(f"auto-stop: idle {idle:.0f} min, stops after {st['idle_min']:g} (in about {max(0.0, st['idle_min'] - idle):.0f} min)")
    elif s != "stopped":
        print("auto-stop: off (run `start` to arm it)")
    print(f"gpu: {gpu()}")
    return 0 if s == "running" else 1


def start(h: Path, timeout: float, idle_min: float) -> int:
    if state(h) == "running":
        print("forge: already running")
        ensure_watchdog(h, idle_min)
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
            ensure_watchdog(h, idle_min)
            return 0
        if (proc is None or proc.poll() is not None) and not forge_pids(h):  # launcher gone and no Forge Python
            tail = (h / "forge_run.log").read_text(encoding="utf-8", errors="replace").splitlines()[-15:]
            print("forge: exited during startup. Last log lines:\n  " + "\n  ".join(tail))
            return 1
        time.sleep(3)
    print(f"forge: not answering after {int(timeout)}s; still starting? check {h / 'forge_run.log'}")
    return 1


def stop(h: Path) -> int:
    st = wd_state(h)
    if st and int(st["pid"]) != os.getpid():  # stop the watchdog too, unless it is the one calling
        subprocess.run(["taskkill", "/F", "/PID", str(st["pid"])] if os.name == "nt" else ["kill", str(st["pid"])],
                       capture_output=True, **QUIET)
        wd_file(h).unlink(missing_ok=True)
    pids = forge_pids(h)
    if not pids:
        print("forge: already stopped")
        return 0
    for pid in pids:
        if os.name == "nt":
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(pid)], capture_output=True, **QUIET)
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
    ap.add_argument("command", choices=["status", "start", "stop", "watchdog"])
    ap.add_argument("--timeout", type=float, default=600, help="seconds start waits for the API (first launch is slow)")
    ap.add_argument("--idle", type=float, default=float(os.environ.get("FORGE_IDLE_MINUTES", 30)),
                    help="auto-stop after this many minutes without a generation (0 = never)")
    a = ap.parse_args()
    h = home()
    sys.exit({"status": lambda: status(h), "start": lambda: start(h, a.timeout, a.idle), "stop": lambda: stop(h),
              "watchdog": lambda: watchdog(h, a.idle)}[a.command]())


if __name__ == "__main__":
    main()
