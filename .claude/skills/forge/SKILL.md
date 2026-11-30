---
name: forge
description: Check, start or stop the local Stable Diffusion WebUI Forge used for art generation (tools/art/forge_generate.py). Use before any Forge or art-generation work, when asked whether Forge is running, and when Forge work is finished so the GPU is freed.
---

# Forge: status, start, stop

All three go through one script; run it from the repo root.

```
python tools/forge.py status     # exit 0 = running and answering; also shows model, busy/idle, GPU memory
python tools/forge.py start      # no-op if running; otherwise launches it and waits for the API (~30 s warm)
python tools/forge.py stop       # kills Forge's process tree and frees the GPU
```

## Rules

1. **Check first.** Run `status` before starting; never launch a second copy.
2. **Start only when generating.** `start` waits until `http://127.0.0.1:7860` answers, so the next command can call the API.
3. **Stop when done.** The maintainer's GPU has 8 GB and is shared with games and Godot; Forge holds VRAM while idle.
   Stop it at the end of an art session unless the user says to keep it running.
4. **If start fails,** it prints the last log lines (`<FORGE_HOME>/forge_run.log`). CUDA out-of-memory usually means something
   else is using the GPU: report it rather than retrying in a loop.

## Where Forge lives

`FORGE_HOME` (the folder with `run.bat`), else the maintainer's `C:\bench\image-gen`. Install and model setup:
`docs/FORGE_SETUP.md`. The locked style, including the checkpoint every generation uses, is `art/forge_style.json`.
