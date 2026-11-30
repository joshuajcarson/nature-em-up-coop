"""Hand-authored pixel art for the playable characters: four facings plus a power-cast animation, palette-locked
and deterministic (the same ASCII method as make_placeholder_art.py, which proved more reliable than Forge for
small sprites).

    python tools/art/pixel_character.py            # writes art/creatures/<class>/ for every character below

Each facing (side = right, mirrored in game for left; front = down; back = up) is one ASCII head-and-torso; legs
and arms are drawn per frame from a few joint positions, so walk and cast cycles stay on model. Writes walk_<dir>
and cast_<dir> sheets (4 frames each, Aseprite JSON) that scripts/sheet.gd loads.
"""
import json

from PIL import Image

from forge_generate import sheet_json
from make_placeholder_art import KEY, P
from palette import ROOT

W, H = 20, 22          # frame size; the 16-wide body sits centred so flip_h mirrors cleanly
BX, BY = 2, 1          # where the 16x16 body art goes in the frame
LEG_TOP = BY + 16      # legs fill the rows under the body, feet on the last row

CHARACTERS = {
    "mycelia": {
        "sleeve": "G", "hand": "f", "leg": "s", "glow": ["m", "l"],
        "side": """
....kkkkkkk.....
..kkmmmppppkk...
.kmmwmmppwpppk..
kmmmmmmppppppmk.
kppppppppppppppk
.kkkkkkkkkkkkkk.
.....kpffffk....
.....kpfffkfk...
.....kpffffffk..
......kkfffkk...
.....kGmmmmGk...
....kGmmmmmmGk..
....kGmmmmmmGk..
....kGmmmmmmGk..
....kGGmmmmGGk..
.....kkkkkkkk...
""",
        "front": """
....kkkkkkkk....
..kkmmmpppppkk..
.kmmwmmppwpppmk.
kmmmmmpppppppppk
kpppppppppppppmk
.kkkkkkkkkkkkkk.
...kffffffffk...
...kfkffffkfk...
...kffffffffk...
....kkffffkk....
...kGGmmmmGGk...
..kGGmmmmmmGGk..
..kGmmmmmmmmGk..
..kGmmmmmmmmGk..
..kGGmmmmmmGGk..
...kkkkkkkkkk...
""",
        "back": """
....kkkkkkkk....
..kkpppmmmppkk..
.kmppwpppmmwpmk.
kmmmpppppppppmmk
kpppppppppppppmk
.kkkkkkkkkkkkkk.
...kppppppppk...
...kpppppppppk..
...kppppppppk...
....kkppppkk....
...kGGGGGGGGk...
..kGGGGGGGGGGk..
..kGGGLLLLGGGk..
..kGGLLGGLLGGk..
..kGGGGGGGGGGk..
...kkkkkkkkkk...
""",
    },
    "solenne": {
        "sleeve": "w", "hand": "f", "leg": "o", "glow": ["Y", "y"],
        "side": """
.y..y...y.......
..yyyyyyyy......
.yyyYYYYYyy.....
yyyYYYYffffk....
.yyYYYffkfffk...
yyyYYYffffffk...
.yyYYYfffrfk....
..yy..kffffk....
.....kwwwwwk....
....kwwoowwwk...
....kwwyyyywk...
....kwwwwwwwk...
....kwwowwowk...
....kowwwwwok...
....kowwwwwok...
.....kkkkkkk....
""",
        "front": """
..y...y..y...y..
...yyyyyyyyyy...
..yyYYYYYYYYyy..
.yyYffffffffYyy.
..yfkffffffkfy..
..yyffffffffyy..
...yfffrrfffy...
....kffffffk....
...kwwwwwwwwk...
..kwwwooowwwwk..
..kwwyyyyyywwk..
..kwwwwwwwwwwk..
..kwwwowwowwwk..
..kowwowwowwok..
..kowwwwwwwwok..
...kkkkkkkkkk...
""",
        "back": """
..y...y..y...y..
...yyyyyyyyyy...
..yyYYYYYYYYyy..
.yyYYYYYYYYYYyy.
..yYYYYYYYYYYy..
..yyYYYYYYYYyy..
...yyYYYYYYyy...
....yyyyyyyy....
...kwwwwwwwwk...
..kwwwwwwwwwwk..
..kwwyyyyyywwk..
..kwwwwwwwwwwk..
..kwwwwwwwwwwk..
..kowwwwwwwwok..
..kowwwwwwwwok..
...kkkkkkkkkk...
""",
    },
}

# shoulder positions in body coordinates; side view shows only the near arm
SHOULDERS = {"side": [(8, 11)], "front": [(3, 11), (12, 11)], "back": [(3, 11), (12, 11)]}
# hips (left x of a 2-px leg) per facing
HIPS = {"side": [6, 8], "front": [5, 9], "back": [5, 9]}
CAST_KEYS = [-0.4, 0.4, 1.0, 0.6]  # wind up, reach, release, recover (matches pose.py cast)


def put(img, x, y, ch):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), P[KEY[ch]] + (255,))


def line(img, a, b, ch):
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
    for i in range(n + 1):
        put(img, round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n), ch)


def body(art: str, bob: int) -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rows = art.strip("\n").split("\n")
    assert len(rows) == 16, f"body has {len(rows)} rows"
    for y, row in enumerate(rows):
        assert len(row) <= 16, f"row too wide: {row!r}"
        for x, ch in enumerate(row):
            if ch != ".":
                put(img, BX + x, BY + y - bob, ch)
    return img


def legs(img, facing, c, strides, bob=0):
    """strides: per leg (dx, lift) in pixels; legs reach up to the body when it bobs."""
    for hx, (dx, lift) in zip(HIPS[facing], strides):
        x = BX + hx
        foot = H - 1 - lift
        line(img, (x, LEG_TOP - bob), (x + dx, foot - 1), c["leg"])
        line(img, (x + 1, LEG_TOP - bob), (x + 1 + dx, foot - 1), c["leg"])
        for fx in range(x + dx - (1 if facing == "side" else 0), x + dx + 2 + (1 if facing == "side" else 0)):
            put(img, fx, foot, "k")


def arms(img, facing, c, hands, bob):
    for (sx, sy), (hx, hy) in zip(SHOULDERS[facing], hands):
        s = (BX + sx, BY + sy - bob)
        h = (s[0] + hx, s[1] + hy)
        line(img, s, h, c["sleeve"])
        put(img, h[0], h[1], c["hand"])


def glow(img, c, points, big):
    for x, y in points:
        put(img, x, y, c["glow"][0])
        if big:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                put(img, x + dx, y + dy, c["glow"][1])


def walk(c, facing, f):
    s = [0, 1, 0, -1][f]  # stride: passing (frame 0 doubles as standing), near leg forward, passing, far leg forward
    bob = f % 2
    img = body(c[facing], bob)
    if facing == "side":
        legs(img, facing, c, [(-s, 1 if f == 2 else 0), (s, 0)], bob)
        arms(img, facing, c, [(-s, 3)], bob)  # arm swings against the near leg
    else:
        legs(img, facing, c, [(0, 1 if f == 1 else 0), (0, 1 if f == 3 else 0)], bob)
        arms(img, facing, c, [(-1, 3 - (f == 1)), (1, 3 - (f == 3))], bob)
    return img


def cast(c, facing, f):
    e = CAST_KEYS[f]
    img = body(c[facing], 0)
    legs(img, facing, c, [(-1, 0), (1, 0)] if facing == "side" else [(0, 0), (0, 0)])
    if facing == "side":
        hand = (round(1 + 4 * e), round(3 - 3 * max(e, 0)))
        arms(img, facing, c, [hand], 0)
        tips = [(BX + 8 + hand[0] + 1, BY + 11 + hand[1])]
    else:  # arms out and up as the power releases
        hx, hy = round(1 + 2 * max(e, 0)), round(3 - 6 * max(e, 0))
        hands = [(-hx, hy), (hx, hy)]
        arms(img, facing, c, hands, 0)
        tips = [(BX + sx + h[0], BY + sy + h[1] - 1) for (sx, sy), h in zip(SHOULDERS[facing], hands)]
    if e > 0.5:
        glow(img, c, tips, big=e == 1.0)
    return img


def main():
    for cid, c in CHARACTERS.items():
        out = ROOT / "art" / "creatures" / cid
        out.mkdir(parents=True, exist_ok=True)
        for kind, make, fps in (("walk", walk, 8), ("cast", cast, 12)):
            for facing, d in (("side", "right"), ("front", "down"), ("back", "up")):
                tag = f"{kind}_{d}"
                frames = [make(c, facing, f) for f in range(4)]
                sheet = Image.new("RGBA", (W * 4, H), (0, 0, 0, 0))
                for i, fr in enumerate(frames):
                    sheet.paste(fr, (i * W, 0))
                sheet.save(out / f"{tag}.png")
                data = sheet_json(f"{tag}.png", frames, fps, tag)
                data["meta"]["app"] = "tools/art/pixel_character.py"
                (out / f"{tag}.json").write_text(json.dumps(data, indent=1), encoding="utf-8")
        tags = [f"{k}_{d}" for k in ("walk", "cast") for d in ("right", "down", "up")]
        (out / "creature.json").write_text(json.dumps({
            "name": cid.title(), "kind": "character", "status": "built",
            "notes": "Playable character. Hand-authored ASCII pixel art from tools/art/pixel_character.py: right (mirror for "
                     "left), down, up; walk and power-cast.",
            "animations": {t: {} for t in tags}}, indent=1), encoding="utf-8")
        print("wrote", out)


if __name__ == "__main__":
    main()
