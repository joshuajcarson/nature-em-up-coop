"""ON HOLD (2026-11-30): the maintainer chose hand-drawn ASCII pixel art; do not use until they say otherwise.

Generate a game asset with a local Stable Diffusion WebUI Forge (started with --api; see tools/forge.py),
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
- --pose skeleton.png (from tools/art/pose.py) guides poses with the pose ControlNet; --ref image.png keeps the
  subject matching a reference with IP-Adapter. Both models are named in art/forge_style.json.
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

from cleanup import creature_palette, halve, make_seamless, outline as add_outline, snap_to
from make_placeholder_art import walk_frame
from palette import ROOT
from quantize import native_frames, remove_white_bg, to_frames, to_sprite

STYLE = json.loads((ROOT / "art" / "forge_style.json").read_text())


def _b64(img: Image.Image) -> str:
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return base64.b64encode(buf.getvalue()).decode()


def controlnet_model(url: str, stem: str) -> str:
    """Forge lists ControlNet models as 'name [hash]'; find ours by file name."""
    for attempt in range(20):  # the ControlNet routes register a little after Forge's core API answers
        try:
            with urllib.request.urlopen(f"{url}/controlnet/model_list", timeout=30) as r:
                names = json.loads(r.read()).get("model_list", [])
            break
        except urllib.error.HTTPError as e:
            if e.code != 404 or attempt == 19:
                raise
            time.sleep(3)
    match = [n for n in names if n.split(" [")[0] == stem]
    if not match:
        raise SystemExit(f"ControlNet model '{stem}' isn't installed in Forge (have: {names}); see docs/FORGE_SETUP.md")
    return match[0]


def sheet_dims(cols: int, rows: int, w: int, h: int) -> tuple[int, int]:
    """Render size for a COLSxROWS sheet of w x h frames: the strip's shape at about one megapixel (SDXL's
    native area), multiples of 64. tools/art/pose.py uses the same numbers so skeletons line up."""
    ratio = (cols * w) / (rows * h)
    width = min(2048, max(512, round((1024 * 1024 * ratio) ** 0.5 / 64) * 64))
    return width, min(2048, max(512, round(width / ratio / 64) * 64))


def generate(url: str, subject: str, seed: int, init: Image.Image | None = None, strength: float = 0.55,
             pose: Image.Image | None = None, ref: Image.Image | None = None, ref_weight: float = 0.7,
             dims: tuple[int, int] | None = None) -> tuple[Image.Image, int]:
    prompt = f"{STYLE['prompt_prefix']}, {subject}"
    if STYLE.get("lora"):
        prompt += f" <lora:{STYLE['lora']}:{STYLE['lora_weight']}>"
    width, height = dims or (STYLE["width"], STYLE["height"])
    body = {
        "prompt": prompt, "negative_prompt": STYLE["negative"], "seed": seed,
        "sampler_name": STYLE["sampler"], "scheduler": STYLE["scheduler"], "steps": STYLE["steps"],
        "cfg_scale": STYLE["cfg_scale"], "width": width, "height": height,
        "override_settings": {"sd_model_checkpoint": STYLE["checkpoint"], **({"sd_vae": STYLE["vae"]} if STYLE.get("vae") else {})},
    }
    units = []
    if pose is not None:  # our own skeleton image (tools/art/pose.py), so module "None": no detector runs
        units.append({"enabled": True, "image": _b64(pose.convert("RGB")), "module": "None",
                      "model": controlnet_model(url, STYLE["pose_controlnet"]), "weight": 1.0,
                      "resize_mode": "Crop and Resize", "control_mode": "Balanced", "pixel_perfect": True})
    if ref is not None:  # keeps the subject's identity across separately generated frames
        units.append({"enabled": True, "image": _b64(ref.convert("RGB")), "module": "CLIP-ViT-H (IPAdapter)",
                      "model": controlnet_model(url, STYLE["ref_ipadapter"]), "weight": ref_weight,
                      "resize_mode": "Crop and Resize", "control_mode": "Balanced"})
    if units:
        body["alwayson_scripts"] = {"ControlNet": {"args": units}}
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
    ap.add_argument("--pose", help="pose skeleton image from tools/art/pose.py (pose ControlNet)")
    ap.add_argument("--ref", help="reference image whose subject every frame should match (IP-Adapter)")
    ap.add_argument("--ref-weight", type=float, default=0.7, help="how strongly to match --ref")
    ap.add_argument("--tile", action="store_true", help="make the texture seamless (ground tiles)")
    ap.add_argument("--outline", action="store_true", help="give sprites a 1px ink outline")
    ap.add_argument("--palette-from", help="lock every frame to the colours this reference image uses most (see --colors)")
    ap.add_argument("--colors", type=int, default=12, help="how many colours --palette-from keeps")
    ap.add_argument("--halve", action="store_true", help="after --native, halve by majority vote (72 px native -> 36 px)")
    ap.add_argument("--native", type=int, default=0,
                    help="shrink by exactly this factor with nearest-neighbour (8 for Pixel Art XL) instead of fitting --size")
    ap.add_argument("--out-dir", default="art/generated")
    ap.add_argument("--negative", default="", help="extra things to keep out of this asset, e.g. 'person, soldier, floor'")
    ap.add_argument("--style", help="try another style file instead of the locked art/forge_style.json")
    ap.add_argument("--url", default="http://127.0.0.1:7860")
    a = ap.parse_args()
    if a.style:  # evaluate a style change before adopting it; the log records which style file was used
        STYLE.clear()
        STYLE.update(json.loads(Path(a.style).read_text(encoding="utf-8")))
    if a.negative:
        STYLE["negative"] = f"{STYLE['negative']}, {a.negative}"
    w, h = (int(v) for v in a.size.lower().split("x"))
    out_dir = ROOT / a.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)
    raw_dir = ROOT / "art" / "forge_raw"
    raw_dir.mkdir(parents=True, exist_ok=True)
    init = Image.open(a.init) if a.init else None
    pose = Image.open(a.pose) if a.pose else None
    ref = Image.open(a.ref) if a.ref else None
    lock = creature_palette(remove_white_bg(Image.open(a.palette_from)).resize((96, 128)), a.colors) if a.palette_from else None
    dims = None
    if a.sheet:  # render the strip at its own shape so each frame gets a full-size cell
        cols, rows = (int(n) for n in a.sheet.lower().split("x"))
        dims = sheet_dims(cols, rows, w, h)
        if pose is not None and abs(pose.width / pose.height - dims[0] / dims[1]) > 0.02:
            print(f"warning: pose image is {pose.width}x{pose.height}, sheet renders at {dims[0]}x{dims[1]};"
                  f" draw it with tools/art/pose.py --sheet {a.sheet} --cell {a.size}")
    for v in range(a.variants):
        seed = a.seed + v if a.seed >= 0 else -1
        img, used = generate(a.url, a.subject, seed, init, a.strength, pose, ref, a.ref_weight, dims)
        img.save(raw_dir / f"{a.name}_{time.strftime('%Y%m%d-%H%M%S')}_{used}.png")
        stem = a.name if a.variants == 1 else f"{a.name}_v{v + 1}"
        if a.native and not a.tile:  # the LoRA's own pixel grid: sharpest result; --size then only sets the sheet shape
            cols, rows = (int(n) for n in a.sheet.lower().split("x")) if a.sheet else (1, 1)
            frames = native_frames(slice_grid(img, cols, rows), a.native, outline=a.outline and not a.halve)
            if a.halve:
                frames = [halve(f) for f in frames]
            if lock:  # one creature palette for every frame and animation
                frames = [snap_to(f, lock) for f in frames]
            if a.halve and a.outline:  # outline after halving, or the shrink thins it out
                frames = [add_outline(f) for f in frames]
            w, h = frames[0].size
        elif a.tile:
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
                                  "sheet": a.sheet, "tile": a.tile, "pose": a.pose, "ref": a.ref,
                                  "style_file": a.style or "art/forge_style.json",
                                  "style": {k: STYLE.get(k) for k in ("checkpoint", "lora", "lora_weight", "vae", "prompt_prefix")}}) + "\n")
        print(f"{a.out_dir}/{stem}.png  ({len(frames)} frame(s), seed {used})")


if __name__ == "__main__":
    main()
