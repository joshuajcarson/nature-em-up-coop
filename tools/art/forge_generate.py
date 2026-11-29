"""Generate a game asset with a local Stable Diffusion WebUI Forge (started with --api),
then snap it to the game's pixel grid and palette.

    python tools/art/forge_generate.py mycelia "small mushroom-capped druid child, purple cap" --size 16x16
    python tools/art/forge_generate.py sludgeling "toxic green slime blob creature" --seed 1234 --variants 4

Raw renders go to art/forge_raw/ (gitignored). The chosen result goes to art/generated/<name>.png
(or <name>_v<n>.png for variants: pick one and rename). Every generation is appended to
art/forge_log.jsonl (prompt, seed, model) so assets are reproducible and AI use can be disclosed.
"""
import argparse
import base64
import io
import json
import time
import urllib.request

from PIL import Image

from palette import ROOT
from make_placeholder_art import walk_frame
from quantize import to_sprite

STYLE = json.loads((ROOT / "art" / "forge_style.json").read_text())


def txt2img(url: str, subject: str, seed: int) -> tuple[Image.Image, int]:
    prompt = f"{STYLE['prompt_prefix']}, {subject}"
    if STYLE.get("lora"):
        prompt += f" <lora:{STYLE['lora']}:{STYLE['lora_weight']}>"
    body = {
        "prompt": prompt, "negative_prompt": STYLE["negative"], "seed": seed,
        "sampler_name": STYLE["sampler"], "scheduler": STYLE["scheduler"], "steps": STYLE["steps"],
        "cfg_scale": STYLE["cfg_scale"], "width": STYLE["width"], "height": STYLE["height"],
        "override_settings": {"sd_model_checkpoint": STYLE["checkpoint"]},
    }
    req = urllib.request.Request(f"{url}/sdapi/v1/txt2img", json.dumps(body).encode(), {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        data = json.loads(r.read())
    used_seed = json.loads(data.get("info", "{}")).get("seed", seed)
    return Image.open(io.BytesIO(base64.b64decode(data["images"][0]))), used_seed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("name", help="asset file name without extension, e.g. mycelia")
    ap.add_argument("subject", help="what to draw; the locked style prefix is added automatically")
    ap.add_argument("--size", default="16x16", help="final pixel size, e.g. 16x16 or 32x32")
    ap.add_argument("--seed", type=int, default=-1)
    ap.add_argument("--variants", type=int, default=1)
    ap.add_argument("--frames", type=int, default=2, help="2 = character/enemy sheet (adds a bob frame), 1 = single image")
    ap.add_argument("--url", default="http://127.0.0.1:7860")
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    raw_dir = ROOT / "art" / "forge_raw"
    raw_dir.mkdir(parents=True, exist_ok=True)
    for v in range(a.variants):
        seed = a.seed + v if a.seed >= 0 else -1
        img, used = txt2img(a.url, a.subject, seed)
        stamp = time.strftime("%Y%m%d-%H%M%S")
        img.save(raw_dir / f"{a.name}_{stamp}_{used}.png")
        out_name = f"{a.name}.png" if a.variants == 1 else f"{a.name}_v{v + 1}.png"
        sprite = to_sprite(img, (w, h), key_white=True)
        if a.frames == 2:  # same layout as the placeholder sheets: [idle | bob]
            sheet = Image.new("RGBA", (w * 2, h), (0, 0, 0, 0))
            sheet.paste(sprite, (0, 0))
            sheet.paste(walk_frame(sprite), (w, 0))
            sprite = sheet
        sprite.save(ROOT / "art" / "generated" / out_name)
        with open(ROOT / "art" / "forge_log.jsonl", "a") as log:
            log.write(json.dumps({"asset": out_name, "subject": a.subject, "seed": used, "size": a.size,
                                  "style": {k: STYLE[k] for k in ("checkpoint", "lora", "prompt_prefix")}}) + "\n")
        print(f"{out_name}  (seed {used})")


if __name__ == "__main__":
    main()
