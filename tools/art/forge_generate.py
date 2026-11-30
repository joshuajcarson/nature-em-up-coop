"""Generate a game asset with a local Stable Diffusion WebUI Forge (started with --api; see tools/forge.py),
then snap it to the game's pixel grid and palette.

    python tools/art/forge_generate.py mycelia "small mushroom-capped druid child, purple cap" --size 16x16
    python tools/art/forge_generate.py sludgeling "toxic green slime blob creature" --seed 1234 --variants 4
    python tools/art/forge_generate.py mortar_pit "rusted mortar in sandbags" --init rough.png --strength 0.55 --size 32x32
    python tools/art/forge_generate.py husk_walk "scarecrow walk cycle, 4 poses in a row" --sheet 4x1 --size 24x32 --tag walk
    python tools/art/forge_generate.py hardpan "cracked dry farmland soil texture" --tile --size 16x16 --frames 1

Modes:
- txt2img (default), or img2img over a rough drawing with --init (the rough sets silhouette and pose,
  --strength sets how much Forge may change it: 0.3 subtle, 0.7 loose).
- --sheet COLSxROWS slices the render into animation frames that share one crop and scale.
- --tile makes the render seamless before downscaling (ground textures).
Every sheet also gets a <name>.json in Aseprite's export format (frames, durations, tags), the same
format scripts/sheet.gd loads, so generated and hand-drawn animations import the same way.

Raw renders go to art/forge_raw/ (gitignored). Results go to --out-dir (default art/generated; use
art/concept for vision-only art). Every generation is appended to art/forge_log.jsonl (prompt, seed,
model, mode) so assets are reproducible and AI use can be disclosed.
"""
import argparse
import base64
import io
import json
import time
import urllib.request
from pathlib import Path

from PIL import Image, ImageFilter

from cleanup import make_seamless
from make_placeholder_art import walk_frame
from palette import ROOT
from quantize import to_frames, to_sprite

STYLE = json.loads((ROOT / "art" / "forge_style.json").read_text())


def _b64(img: Image.Image) -> str:
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return base64.b64encode(buf.getvalue()).decode()


def generate(url: str, subject: str, seed: int, init: Image.Image | None = None, strength: float = 0.55) -> tuple[Image.Image, int]:
    prompt = f"{STYLE['prompt_prefix']}, {subject}"
    if STYLE.get("lora"):
        prompt += f" <lora:{STYLE['lora']}:{STYLE['lora_weight']}>"
    body = {
        "prompt": prompt, "negative_prompt": STYLE["negative"], "seed": seed,
        "sampler_name": STYLE["sampler"], "scheduler": STYLE["scheduler"], "steps": STYLE["steps"],
        "cfg_scale": STYLE["cfg_scale"], "width": STYLE["width"], "height": STYLE["height"],
        "override_settings": {"sd_model_checkpoint": STYLE["checkpoint"]},
    }
    endpoint = "txt2img"
    if init is not None:
        # put the rough on the plain white background the style asks for (transparency would turn black and
        # survive background removal), scale it up, then soften the pixel blocks so Forge treats it as a sketch
        flat = Image.new("RGBA", init.size, (255, 255, 255, 255))
        flat.alpha_composite(init.convert("RGBA"))
        big = flat.convert("RGB").resize((STYLE["width"], STYLE["height"]), Image.Resampling.NEAREST)
        big = big.filter(ImageFilter.GaussianBlur(STYLE["width"] / max(init.size) / 3))
        body.update({"init_images": [_b64(big)], "denoising_strength": strength})
        endpoint = "img2img"
    req = urllib.request.Request(f"{url}/sdapi/v1/{endpoint}", json.dumps(body).encode(), {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=900) as r:
        data = json.loads(r.read())
    used_seed = json.loads(data.get("info", "{}")).get("seed", seed)
    return Image.open(io.BytesIO(base64.b64decode(data["images"][0]))), used_seed


def slice_grid(img: Image.Image, cols: int, rows: int) -> list[Image.Image]:
    cw, ch = img.width // cols, img.height // rows
    return [img.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)) for r in range(rows) for c in range(cols)]


def sheet_json(image_name: str, frames: list[Image.Image], fps: float, tag: str) -> dict:
    """Aseprite 'array' JSON: one row of frames plus one tag covering them."""
    w, h = frames[0].size
    return {
        "frames": [{"filename": f"{tag} {i}", "frame": {"x": i * w, "y": 0, "w": w, "h": h},
                    "duration": round(1000 / fps)} for i in range(len(frames))],
        "meta": {"app": "tools/art/forge_generate.py", "image": image_name, "size": {"w": w * len(frames), "h": h},
                 "frameTags": [{"name": tag, "from": 0, "to": len(frames) - 1, "direction": "forward"}]},
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("name", help="asset file name without extension, e.g. mycelia")
    ap.add_argument("subject", help="what to draw; the locked style prefix is added automatically")
    ap.add_argument("--size", default="16x16", help="final pixel size of one frame, e.g. 16x16 or 24x32")
    ap.add_argument("--seed", type=int, default=-1)
    ap.add_argument("--variants", type=int, default=1)
    ap.add_argument("--frames", type=int, default=2, help="without --sheet: 2 = idle + bob sheet, 1 = single image")
    ap.add_argument("--sheet", help="COLSxROWS: slice the render into animation frames")
    ap.add_argument("--fps", type=float, default=8.0, help="frame rate written to the sheet's JSON")
    ap.add_argument("--tag", default="idle", help="animation name written to the sheet's JSON")
    ap.add_argument("--init", help="rough image for img2img (sets silhouette and pose)")
    ap.add_argument("--strength", type=float, default=0.55, help="img2img denoising strength")
    ap.add_argument("--tile", action="store_true", help="make the texture seamless (ground tiles)")
    ap.add_argument("--outline", action="store_true", help="give sprites a 1px ink outline")
    ap.add_argument("--out-dir", default="art/generated")
    ap.add_argument("--url", default="http://127.0.0.1:7860")
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    out_dir = ROOT / a.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)
    raw_dir = ROOT / "art" / "forge_raw"
    raw_dir.mkdir(parents=True, exist_ok=True)
    init = Image.open(a.init) if a.init else None
    for v in range(a.variants):
        seed = a.seed + v if a.seed >= 0 else -1
        img, used = generate(a.url, a.subject, seed, init, a.strength)
        img.save(raw_dir / f"{a.name}_{time.strftime('%Y%m%d-%H%M%S')}_{used}.png")
        stem = a.name if a.variants == 1 else f"{a.name}_v{v + 1}"
        if a.tile:
            frames = [to_sprite(make_seamless(img), (w, h), key_white=False)]
        elif a.sheet:
            cols, rows = (int(n) for n in a.sheet.lower().split("x"))
            frames = to_frames(slice_grid(img, cols, rows), (w, h), key_white=True, outline=a.outline)
        else:
            sprite = to_sprite(img, (w, h), key_white=True, outline=a.outline)
            frames = [sprite, walk_frame(sprite)] if a.frames == 2 else [sprite]  # [idle | bob], like the placeholders
        sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            sheet.paste(f, (i * w, 0))
        sheet.save(out_dir / f"{stem}.png")
        if len(frames) > 1:
            (out_dir / f"{stem}.json").write_text(json.dumps(sheet_json(f"{stem}.png", frames, a.fps, a.tag), indent=1), encoding="utf-8")
        with open(ROOT / "art" / "forge_log.jsonl", "a") as log:
            log.write(json.dumps({"asset": f"{a.out_dir}/{stem}.png", "subject": a.subject, "seed": used, "size": a.size,
                                  "mode": "img2img" if init else "txt2img", "init": a.init, "strength": a.strength if init else None,
                                  "sheet": a.sheet, "tile": a.tile,
                                  "style": {k: STYLE[k] for k in ("checkpoint", "lora", "prompt_prefix")}}) + "\n")
        print(f"{a.out_dir}/{stem}.png  ({len(frames)} frame(s), seed {used})")


if __name__ == "__main__":
    main()
