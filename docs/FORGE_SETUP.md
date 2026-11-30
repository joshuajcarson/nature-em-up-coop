# Generating art with Forge

> **On hold (2026-11-30).** The game's art is hand-authored ASCII pixel art (`tools/art/pixel_character.py`,
> `tools/art/make_placeholder_art.py`, see `.claude/skills/pixel-art/`): much faster than Forge and one unified look.
> Don't use Forge until the maintainer says otherwise; this page is kept for reference.

The game's art can be generated locally with **Stable Diffusion WebUI Forge**, then forced
into the game's look by a script: fixed style prompt, fixed model, pixel-grid downscale and
snapping to the locked palette in `art/palette.json`. Anyone with a capable GPU can produce
art that matches; anyone without one can draw by hand using the same palette.

## 1. Requirements

- An NVIDIA GPU with 8 GB VRAM or more is the comfortable minimum for SDXL (the maintainer uses an RTX 4060 8 GB). 6 GB can work with offloading.
- Python 3.10+ with Pillow (`pip install pillow`) for the repo scripts.
- AMD / Apple Silicon: Forge support is weaker. AUTOMATIC1111's WebUI exposes the **same API**, so `forge_generate.py` works against it too, just slower. Or draw by hand (section 6).

## 2. Install Forge (Windows)

1. Download the one-click package from the Forge GitHub releases (`lllyasviel/stable-diffusion-webui-forge`), e.g. `webui_forge_cu121_torch231.7z`.
2. Extract it somewhere with ~30 GB free, run `update.bat`, then `run.bat` once so it finishes installing.
3. Turn on the API: edit `webui/webui-user.bat` so it contains

   ```
   set COMMANDLINE_ARGS=--api
   ```

   (On 6 GB cards add `--always-offload-from-vram`.)
4. Linux / macOS: clone the repo and run `./webui.sh --api`.

## 3. Install the locked model

Download **SDXL base 1.0** (`sd_xl_base_1.0.safetensors`, from `stabilityai/stable-diffusion-xl-base-1.0` on Hugging Face,
CreativeML Open RAIL++-M license) into `webui/models/Stable-diffusion/`.

The project's style lives in [`art/forge_style.json`](../art/forge_style.json): checkpoint, optional LoRA,
prompt prefix, negative prompt, sampler, steps, CFG. **Do not change it in a feature PR.** Every
contributor's output depends on it, so changes are a separate, discussed PR that also regenerates affected assets.

Optional pixel-art LoRA: base SDXL is not a pixel-art model, and a pixel-art LoRA (for example
`nerijs/pixel-art-xl` on Hugging Face) makes renders far cleaner. Adopting one is a project decision:
check its license against the rules below, put it in `webui/models/Lora/`, and set
`"lora"` (file name without extension) in `forge_style.json`.

### Model licenses: what may be used

The game's code is MIT and its art is CC BY 4.0, so anything generated must be free for anyone to reuse,
**commercially included**, with credit. Model weights never ship with the game, so what matters is what each
license says about *outputs* and about *how the model may be used*.

- **Allowed:** Apache-2.0, MIT, and the OpenRAIL family (CreativeML OpenRAIL-M, OpenRAIL++-M). OpenRAIL licensors
  claim no rights in outputs; the license only forbids harmful *uses* of the model (its Attachment A), which a game
  doesn't touch. Note OpenRAIL is not an OSI open-source license, but it doesn't limit the CC BY 4.0 art we make.
- **Not allowed:** anything non-commercial (CC BY-NC, "research only"), "other" or no stated license, and model-site
  permissions such as "no selling of images". These would contradict CC BY 4.0, which allows commercial reuse.

Checked 2026-11-30 against each Hugging Face model card (the license field and the license text):

| Model | Use | License | Verdict |
|---|---|---|---|
| `stabilityai/stable-diffusion-xl-base-1.0` | Base checkpoint (locked) | OpenRAIL++-M | Allowed |
| `nerijs/pixel-art-xl` | Pixel-art LoRA | CreativeML OpenRAIL-M | Allowed (recommended) |
| `artificialguybr/PixelArtRedmond` | Pixel-art LoRA (alternative) | CreativeML OpenRAIL-M | Allowed |
| `madebyollin/sdxl-vae-fp16-fix` | Fixed VAE pixel-art-xl asks for | MIT | Allowed |
| `xinsir/controlnet-openpose-sdxl-1.0`, `xinsir/controlnet-union-sdxl-1.0` | Pose-guided frames | Apache-2.0 | Allowed |
| `h94/IP-Adapter` (+ `laion/CLIP-ViT-H-14-laion2B-s32B-b79K` encoder) | Same character across frames | Apache-2.0 (encoder MIT) | Allowed |
| `thibaud/controlnet-openpose-sdxl-1.0` | Pose ControlNet | "other" | Avoid |
| `lllyasviel/sd_control_collection` | Bundled ControlNets | none stated | Avoid |
| OpenPose / `lllyasviel/Annotators` pose *detectors* | Extracting poses from photos | CMU: non-commercial research only | **Avoid**: draw pose skeletons instead; the ControlNet needs no detector |

All of these models were trained on large scraped datasets, whose legal status is unsettled everywhere. Hand
clean-up of every kept asset (and the provenance log) is what keeps our art defensible.

## 4. Generate an asset

Start Forge and wait until its API answers, then generate from the repo root:

```
python tools/forge.py start      # or status / stop; set FORGE_HOME to the folder with run.bat
```

`tools/forge.py stop` shuts it down and frees the GPU when you're done. Starting `run.bat` by hand also works.

```
python tools/art/forge_generate.py sludgeling "toxic green slime blob creature with two eyes" --variants 4 --seed 100
```

- The locked style prefix is added for you; describe only the subject.
- `--size 16x16` (default) for characters and enemies; `--frames 2` (default) writes the `[idle | bob]` sheet the game expects; `--frames 1` for single images.
- `--init rough.png --strength 0.6`: img2img over a rough drawing that fixes silhouette and pose. Draw roughs at the
  target size (24x32 or 32x32); a 16 px rough gives the model too little to work with.
- `--sheet 4x1 --tag walk --fps 8`: slice a render into animation frames with one shared crop and scale, and write
  `<name>.json` (Aseprite's sheet format), which `scripts/sheet.gd` turns into Godot animations.
- `--tile`: seamless ground texture. `--outline`: 1px ink outline. `--out-dir art/concept`: vision-only art.
- Every result is snapped to the palette by perceived colour (OKLab) and stray pixels are dropped (`tools/art/cleanup.py`).
- Output: `art/generated/sludgeling_v1.png` ... `_v4.png`. Pick the best, rename it to `sludgeling.png` (replacing the placeholder), delete the rest.
- Raw 1024 px renders go to `art/forge_raw/` (gitignored). Every generation is appended to `art/forge_log.jsonl`:
  keep those lines in your commit. They make assets reproducible and back up the AI-content disclosure Steam requires.

Then check and look at it in game:

```
python tools/art/check_palette.py
godot --path .
```

## Creature prototypes and the Creature Lab

A creature in progress lives in `art/creatures/<id>/`: a `creature.json` (name, area, status, notes, and which
frames of which animation play which sounds) plus one sheet per animation (`<tag>.png` + `<tag>.json`, Aseprite format).
Every creature has a `front` animation; walking creatures add `walk_right` and `walk_up` (see §5). The quickest route at this quality level is
hand-drawn ASCII pixel art in `tools/art/draw_creature.py`, which writes `front.png` + `front.json`:

```
python tools/art/draw_creature.py dust_husk
```

Forge is on hold (see the top of this page); the Forge commands below are for reference only.

```
python tools/art/pose.py walk pose.png --sheet 4x1 --cell 24x32   # or idle, or cast (wind up, reach, release, recover); --facing side|front|back
python tools/art/forge_generate.py walk "<creature>, side view facing right" --sheet 4x1 --size 24x32 --native 8 --halve --outline --pose pose.png --ref ref.png --ref-weight 0.35 --tag walk --out-dir art/creatures/<id>
python tools/lab.py        # rebuilds the site and opens the Creature Lab at http://localhost:8765/lab/
```

The lab plays every animation with its real frame timings, zoom, speed, facing, frame stepping, the area's ground
as backdrop, and the step sounds. After merging to `main` it is also on GitHub Pages (`/lab/`), phones included.

## 5. Asset rules

| Asset | Size | Notes |
|---|---|---|
| Characters, enemies | 16×16, 2-frame sheet (32×16) | Feet on the bottom row, facing right/down |
| Creatures (`art/creatures/<id>/`) | 16–24 px wide, up to ~32 tall | 4 frames per animation: `front` always; walkers add `walk_right` (left is a flip) and `walk_up` (back). Draw every view from the same body rows so they stay consistent |
| Tiles | 16×16 cells in `art/generated/tiles.png` | Order is fixed; it must match the enum in `scripts/session/world.gd` |
| Everything | palette only | `check_palette.py` must pass; `tools/check.sh` runs it |

**Quality target: late NES / early SNES.** Few colours per sprite (about 4–8 from the palette), a 1 px ink
outline, flat fills with at most one shade, no dithering or noise, readable in silhouette at 1×. Clean and
chunky beats detailed: a stray pixel is a bug, a missing highlight is not.

Downscaling a 1024 px render to 16 px loses detail. **Expect to hand-clean** in a pixel editor
(Aseprite, LibreSprite, Pixelorama) using `art/palette.gpl`. Generation gets you a draft; the palette and grid keep it on-style.

## 6. No GPU? Draw by hand

Load `art/palette.gpl` (generate it with `python tools/art/palette.py`) into Aseprite, LibreSprite or Pixelorama,
draw at 1×, export PNG, and run `python tools/art/quantize.py in.png art/generated/name.png --size 16x16`
to snap stray colours. Hand-drawn art is just as welcome.

## Troubleshooting

| Problem | Fix |
|---|---|
| `HTTP 404` on `/sdapi/v1/txt2img` | Forge was started without `--api` |
| `--pose`/`--ref` crash in Forge (`TypeError: '<' not supported between instances of 'dict' and 'int'` in `sd_forge_controlnet/scripts/controlnet.py`) | Bug in the Forge build from Aug 2024: API ControlNet images arrive as `{"image", "mask"}` dicts. In `get_input_data`, unwrap them: `unit_image = unit.image["image"] if isinstance(unit.image, dict) else unit.image`, the same for `unit.mask_image`, and guard the foreground check with `unit_image_fg is not None and`. Back up the file first; re-apply after a Forge update if the bug is still there. |
| CUDA out of memory | Add `--always-offload-from-vram`, or lower `width`/`height` in a *local* copy of the style |
| Background not removed | The render's corners weren't white. Regenerate, or erase manually |
| Mushy 16 px result | Simplify the subject, try `--size 32x32` for big enemies, or hand-clean |
