---
name: forge
description: Forge (local Stable Diffusion) is ON HOLD - do not start it or generate art with it until the maintainer says otherwise; use the pixel-art skill for all art. Use this skill only to check whether Forge is running or to stop it and free the GPU.
---

# Forge: on hold

Since 2026-11-30 the game's art is hand-authored ASCII pixel art (see the `pixel-art` skill): faster overall and one
unified look. **Do not run `python tools/forge.py start` or `tools/art/forge_generate.py`** until the maintainer
explicitly says Forge is back.

Allowed, from the repo root:

```
python tools/forge.py status     # is it running?
python tools/forge.py stop       # kill it (and its watchdog) and free the 8 GB GPU
```

`docs/FORGE_SETUP.md` and the Forge tools are kept for reference only.
