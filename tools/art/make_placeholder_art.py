"""Generate the prototype's placeholder pixel art, palette-locked and deterministic.

    python tools/art/make_placeholder_art.py

Writes art/generated/tiles.png (16x16 atlas, in the order tiles() returns them, which must match the tile
enum in scripts/session/world.gd and TILE_COLORS in hud.gd) and one 2-frame 32x16 sheet per sprite,
plus concept sprites for designed-but-unbuilt enemies in art/concept/.
Animated characters (four facings, walk, cast) live in tools/art/pixel_character.py.
"""
import math
import random

from PIL import Image

from palette import ROOT, load_palette

OUT = ROOT / "art" / "generated"
CONCEPT = ROOT / "art" / "concept"  # vision-only enemies; Godot ignores this folder (.gdignore)
P = load_palette()
T = 16

# char -> palette color for the ASCII sprites; '.' is transparent
KEY = {
    "k": "ink", "p": "fungus_purple", "m": "mauve", "w": "white", "f": "skin", "s": "soil_dark",
    "o": "orange", "y": "sun", "Y": "pale_sun", "r": "red", "g": "toxic", "l": "lime", "d": "sludge",
    "b": "blight", "P": "pink", "i": "ice", "c": "sky_blue", "a": "sand", "n": "soil", "G": "leaf",
    "e": "grey", "E": "grey_dark", "t": "rad_teal", "h": "ash", "B": "bark", "L": "leaf_dark",
    "H": "leaf_light", "q": "grey_light",
}

SPRITES = {
    # Keycard Run (Dust Wasteland special): the card lying in the open, and the switch it shuts a flamethrower down at
    "keycard": """
....kkkkkkkk
...kYYYYYYYYk
...kYkkkYYYYk
...kYkrkYeeYk
...kYkkkYYYYk
...kYeeeeeeYk
...kYYYYYYYYk
....kkkkkkkk
""",
    "switch": """
.....kkkkkk
....kEEEEEEk
....kEkkkkEk
....kEkYYkEk
....kEkkkkEk
....kErrrrEk
....kEEEEEEk
.....kkeekk
......keek
......keek
....kkkeekkk
...kEEEEEEEEk
...kkkkkkkkkk
""",
    "mycelia": """
.....kkkkkk
...kkmmmpppkk
..kmmwmmppwppk
.kmmmmmpppppppk
.kpppppppppppppk
.kkkkkkkkkkkkkk
....kffffffk
....kfkffkfk
....kffffffk
.....kkffkk
....kmmppmmk
...kfkmppmkfk
....kkmmmmkk
....kmmkkmmk
....kssk.kssk
....kkk...kkk
""",
    "solenne": """
...y...y...y
....yyyyyyy
...yyYYYYYyy
..yyYffffffYy
...yfkffffkfy
...yffffffffy
....yfffrffy
.....kffffk
....krroorrk
...kforrrrrofk
...kforooorofk
....krrrrrrrk
....koooooook
....kook.kook
....kssk.kssk
....kkk...kkk
""",
    "sludgeling": """




......kkkk
....kkggggkk
...kgglgggggk
..kggwkggwkggk
..kggggggggggk
.kgggkkkkggggk
.kgggggggggggggk
kggggggggggggggk
kddddddddddddddk
.kkkkkkkkkkkkkk
""",
    "blightmoth": """


..kk........kk
.kbbk......kbbk
kbPbbk.kk.kbbPbk
kbbbbbkrrkbbbbbk
.kbbbbkrrkbbbbk
..kbbbkrrkbbbk
...kkkkrrkkkk
..kbbbkrrkbbbk
.kbbPbkrrkbPbbk
.kbbbk.kk.kbbbk
..kkk......kkk
""",
    "frostwraith": """
.....kkkkk
....kiiiiik
...kiiiiiiik
...kikkiikkik
...kiiiiiiiik
...kiwwwwwwik
....kiiiiiik
...kiiiiiiiik
..kiiicciiiiik
..kiiiiiiiiiik
...kiiiiiiiik
...kikikikik
....k.k.k.k
""",
    "dusthusk": """
......kkkk
.....kaaaak
.....kakkak
.....kaaaak
......kaak
...kkkkaakkkk
..knnnnaannnnk
..k.kanaanak.k
....kaaaaaak
....kanaanak
....kaaaaaak
....ka.kk.ak
....kk....kk
""",
    "sprout": """






.......G
......GGG.G
.......GGG
.......G
.......G
""",
}


## Concept art for designed-but-unbuilt enemies (docs/vision/areas/). Written to art/concept/, which Godot ignores;
## the vision site shows them. When an enemy is built, move its art into SPRITES above.
CONCEPT_SPRITES = {
    # Chemical Sludge
    "leaking_vat": """
.....kkkkkk.
....keeeeeek
....kEEEEEEk
....koEoEoEk
....kEEEEEEk
....kEeEgEEk
....kEEEgEEk
....koEoEgEk
....kEEEEgEk
....kkkkkgkk
...dddddgddd
..dddggddddd
""",
    "drum_slinger": """
.....kkkkkk
....keoeoeek
....kEEEEEEk
....kkkkkkkk
.....kd..dk
...kkddddddkk
..kddgddddgddk
..kdwkddddwkdk
..kddddddddddk
.kdddddggdddddk
.kddgddddddgddk
..kkkkkkkkkkkk
.dddd.....dddd
""",
    # Nuclear Winter
    "rad_tick": """
....k.....k
.....k...k
....kkkkkkk
...ktttttttk
..kttwtttwttk
..kttttttttttk
...ktttttttk
..k.k.k.k.k.k
""",
    "fallout_hulk": """
....kkkkkkkk
...khhhhhhhhk
..khhkhhhhkhhk
..khhwhhhhwhhk
..khhhhhhhhhhk
.kkkkkkkkkkkkkk
kheeeeettteeeehk
kheeeeetwteeeehk
kheeeeettteeeehk
kh.keeeeeeeek.hk
kk.keeeeeeeek.kk
...keeekkeeek
...keeek.keeek
...kEEk...kEEk
...kkkk...kkkk
""",
    # Dust Wasteland
    "mortar_pit": """
.......kkk
......kEEEk
......kEkEk
.......kEk
.......kEk
......kEEEk
....kkkEEEkkk
...kaaakEEkaaak
..kaanaaaaaanaak
..kaaaaaaaaaaaak
..kkkkkkkkkkkkkk
""",
    "sweep_gun": """
....kkkkkk
...keeeeeek
...keEEEEekkkkkk
...keErEEeeeeeek
...keEEEEekkkkkk
...keeeeeek
..kkkkkkkkkk
..kEEEEEEEEk
.kEEEEEEEEEEk
.kkkkkkkkkkkk
""",
    "flame_tractor": """
....kkkkkk
....kBccBk
....kBccBk
..kkkkkkkkkkk.kk
..kooooooooookyk
..kooooooooookkk
..kkkkkkkkkkkk
.kEEEk....kEEEk
kEkkkEk..kEkkkEk
kEkkkEk..kEkkkEk
.kEEEk....kEEEk
""",
    "mine": """
.......kk
......krk
....kkkkkkk
...keeeeeeek
..kaaaaaaaaak
""",
    "spotter_drone": """
.kkk.......kkk
kEEEk.....kEEEk
.kkk.......kkk
...k.......k
...kkkkkkkkk
..keeeeeeeeek
..keeEkrkEeek
...keeeeeeek
....kkkkkkk
.......r
......r.r
""",
    # Engineered Blight
    "spore_bloater": """
......kkkk
....kkbbbbkk
...kbbPbbbbbk
..kbbbbbbPbbbk
..kbPbwbbwbbbk
.kbbbbkbbkbbbbk
.kbbbbbbbbbbPbk
.kbPbbbbbbbbbbk
..kbbbbPbbbbbk
...kbbbbbbbbk
....kkkkkkkk
....kbk..kbk
....kkk..kkk
""",
    "hedge_crawler": """
....k.k..k.k
...kLkLkkLkLk
..kLLLLLLLLLLk
.kLLbLLLLLbLLLk
.kLLwkLLLLwkLLk
.kLLLLLLLLLLLLk
..kLLbLLLLbLLk
...kkLkkkkLkk
...kLk....kLk
.LLLk......kLLL
""",
}


# The portal home from a cleansed site (session.gd _add_portal); frame 2 swaps the swirl colours.
PORTAL = """
.....kkkkkk
...kkGGGGGGkk
..kGGllllllGGk
.kGllYYYYYYllGk
.kGlYYLLLLYYlGk
kGlYLLwwwwLLYlGk
kGlYLwYYYYwLYlGk
kGlYLwYkkYwLYlGk
kGlYLwYkkYwLYlGk
kGlYLwYYYYwLYlGk
kGlYLLwwwwLLYlGk
.kGlYYLLLLYYlGk
.kGllYYYYYYllGk
..kGGllllllGGk
...kkGGGGGGkk
.....kkkkkk
"""
PORTAL_SWAP = {"G": "l", "l": "Y", "Y": "w", "w": "G"}


def parse(art: str) -> Image.Image:
    rows = art.strip("\n").split("\n")
    rows = [""] * (T - len(rows)) + rows  # bottom-align: feet on the ground
    assert len(rows) == T, f"sprite has {len(rows)} rows"
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        assert len(row) <= T, f"row too wide: {row!r}"
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x, y), P[KEY[ch]] + (255,))
    return img


def walk_frame(img: Image.Image) -> Image.Image:
    """Second animation frame: bob the body up one pixel, keep the feet."""
    w, h = img.size
    f = Image.new("RGBA", img.size, (0, 0, 0, 0))
    f.paste(img.crop((0, 1, w, h - 2)), (0, 0))
    f.paste(img.crop((0, h - 2, w, h)), (0, h - 2))
    return f


def speckle(base: str, dots: list[tuple[str, float]], seed: int) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGBA", (T, T), P[base] + (255,))
    for x in range(T):
        for y in range(T):
            r = rng.random()
            acc = 0.0
            for name, chance in dots:
                acc += chance
                if r < acc:
                    img.putpixel((x, y), P[name] + (255,))
                    break
    return img


def blob(img: Image.Image, cx: float, cy: float, rad: float, color: str, rng=None, rough=0.0):
    for x in range(T):
        for y in range(T):
            d = ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5
            if d <= rad + (rng.uniform(-rough, rough) if rng else 0):
                img.putpixel((x, y), P[color] + (255,))


def tiles() -> list[Image.Image]:
    rng = random.Random(7)
    dormant = speckle("soil", [("soil_dark", 0.12), ("sand", 0.05), ("moss", 0.03)], 1)
    dormant2 = speckle("soil", [("soil_dark", 0.08), ("ash", 0.06), ("straw", 0.03)], 2)
    grass = speckle("leaf", [("leaf_dark", 0.12), ("leaf_light", 0.10)], 3)
    flowers = speckle("leaf", [("leaf_dark", 0.1), ("leaf_light", 0.1)], 4)
    for fx, fy, c in [(3, 4, "pink"), (11, 3, "sun"), (7, 10, "white"), (13, 12, "mauve"), (2, 13, "sun")]:
        for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            flowers.putpixel((fx + dx, fy + dy), P[c if (dx, dy) != (0, 0) else "straw"] + (255,))
    water = speckle("water", [("sky_blue", 0.15), ("ice", 0.04)], 5)
    tree = Image.new("RGBA", (T, T), (0, 0, 0, 0))  # objects are transparent: the blended ground shows round them
    blob(tree, 8, 7, 7, "leaf_dark")
    blob(tree, 7, 6, 5.5, "leaf")
    blob(tree, 6, 4.5, 2.5, "leaf_light")
    for y in range(12, 16):
        for x in (7, 8):
            tree.putpixel((x, y), P["bark"] + (255,))
    rock = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    blob(rock, 8, 9, 6, "grey_dark")
    blob(rock, 7.5, 8, 5, "grey")
    blob(rock, 6, 6.5, 2, "grey_light")
    toxic = speckle("soil_dark", [("grey_dark", 0.15), ("sludge", 0.12)], 9)
    blob(toxic, 9, 9, 4.5, "sludge", rng, 0.8)
    for _ in range(3):  # glowing bubbles with a highlight
        bx, by = rng.uniform(3, 13), rng.uniform(3, 13)
        blob(toxic, bx, by, 1.3, "toxic")
        toxic.putpixel((int(bx) - 1 if bx >= 1 else 0, int(by) - 1 if by >= 1 else 0), P["white"] + (255,))
    blight = speckle("deep_purple", [("blight", 0.25), ("fungus_purple", 0.05)], 10)
    for x in range(T):  # vein
        y = int(8 + 4 * ((x * 37 % 11) / 11 - 0.5))
        blight.putpixel((x, y), P["pink"] + (255,))
    frost = speckle("frost", [("ice", 0.18), ("white", 0.12), ("grey_light", 0.04)], 11)
    barren = speckle("sand", [("ash", 0.2), ("straw", 0.06)], 12)
    for x, y in [(2, 3), (3, 4), (4, 4), (5, 5), (9, 9), (10, 10), (10, 11), (11, 12), (12, 12)]:
        barren.putpixel((x, y), P["soil_dark"] + (255,))
    grove = speckle("leaf", [("leaf_light", 0.2), ("lime", 0.08), ("pale_sun", 0.04)], 13)
    hedge = speckle("leaf_dark", [("bark", 0.18), ("leaf", 0.08)], 14)  # a Hedge Crawler's thorn wall
    for x, y in [(3, 3), (10, 2), (6, 8), (13, 9), (2, 12), (9, 13), (14, 4)]:
        hedge.putpixel((x, y), P["pink"] + (255,))
    cliff = speckle("grey_dark", [("grey", 0.08), ("ink", 0.05)], 15)  # sheer rock face
    for y in (4, 10):  # strata ledges with a lit lip
        for x in range(T):
            cliff.putpixel((x, y), P["ink"] + (255,))
            cliff.putpixel((x, y - 1), P["grey"] + (255,))
    junk = speckle("soil_dark", [("grey_dark", 0.1)], 16)  # rusted junkyard heap
    blob(junk, 5, 10, 4.5, "grey_dark")
    blob(junk, 11, 9, 4, "red")
    blob(junk, 11, 8, 2.5, "orange")
    blob(junk, 8, 5, 3.5, "grey")
    for x in range(3, 13):  # a bent pipe across the heap
        junk.putpixel((x, 12 - x // 3), P["ink"] + (255,))
    global GROUND_TEX
    GROUND_TEX = {"grass": grass, "toxic": toxic, "blight": blight, "frost": frost, "barren": barren, "grove": grove}
    return [dormant, dormant2, grass, flowers, water, tree, rock, toxic, blight, frost, barren, grove, hedge,
            cliff, junk]


def flower_deco() -> Image.Image:
    """Atlas row 0, column 15: just the FLOWERS blossoms, drawn over the blended grass."""
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    for fx, fy, c in [(3, 4, "pink"), (11, 3, "sun"), (7, 10, "white"), (13, 12, "mauve"), (2, 13, "sun")]:
        for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            img.putpixel((fx + dx, fy + dy), P[c if (dx, dy) != (0, 0) else "straw"] + (255,))
    return img


# Dual-grid blend sets: atlas rows 1.. (BLENDS order must match world.gd BLENDS), column = corner mask.
# A blend tile sits half a cell up-left of the grid, so its four corners are four cell centres:
# bit 1 top-left, 2 top-right, 4 bottom-left, 8 bottom-right set = that cell is the region's type.
# Each region type: top-surface texture, outline, (face texture rows top->bottom or None), edge scallop depth.
BLENDS = ["water", "tree", "cliff", "junk"]
# Ground blend sets follow in the next atlas rows (world.gd GROUND): flat, no face, texture = the row-0 tile.
GROUND = ["grass", "toxic", "blight", "frost", "barren", "grove"]
GROUND_EDGE = {"grass": "leaf_dark", "toxic": "sludge", "blight": "deep_purple", "frost": "ice", "barren": "ash",
               "grove": "leaf"}
GROUND_TEX = {}  # filled by tiles()
FACE = 5  # px of 3/4 front face where a region's south edge meets open ground
ROUND = 7  # convex corner radius, px


# one tree crown; the forest top tiles it in staggered rows
CROWN = """
LLGGGGLL
LGHHGGGL
GHHGGGGG
GHGGGGGG
GGGGGGGL
GGGGGGLL
LGGGGLLL
LLLLLLLL
""".split()
# junkyard heap top: tyres, rusted plates, pipe ends (wraps at 16 px)
SCRAP = """
EEsEkkkEEsrroEEE
EkkkeeekEsrroksE
kEEkeqekEEkkkEEE
EEsEkkkEssEEEkEE
sEEEEsEEEoorrEEs
EEkkkkEEEoorrkEE
EkeeeekEsEkkkEEs
EkeqkekEEEEEsEEE
EkeeeekEsEEkkkkE
EEkkkkEEEEkrrrok
EsEEEsEEkEkrrrok
EEoorEEkekEkkkkE
rEoorEEkqkEEsEEE
rEkkkEEEkEEEEssE
EEEEsEEsEEeeeeEE
sEEEEEEEEEkkkkEs
""".split()
assert all(len(r) == 8 for r in CROWN) and all(len(r) == 16 for r in SCRAP)


def _top(kind: str, x: int, y: int) -> str:
    """Top-surface colour at tile pixel (x, y); period 16 so neighbouring tiles join seamlessly."""
    if kind == "water":
        return "sky_blue" if (y % 8 == 3 and (x + y // 8 * 5) % 16 < 4) else "water"
    if kind == "tree":
        return KEY[CROWN[y % 8][(x + (4 if y % 16 >= 8 else 0)) % 8]]
    if kind == "cliff":  # plateau: lighter rock, a few cracks
        h = (x * 7 + y * 13 + (x * y) % 5) % 23
        return "ink" if (x + 2 * y) % 16 == 0 and y % 8 < 3 else "grey_light" if h == 0 else "grey"
    return KEY[SCRAP[y][x]]


def _face(kind: str, x: int, depth: int) -> str:
    """Front face colour, `depth` px down from the lip (0..FACE-1)."""
    if kind == "cliff":
        if depth == 0:
            return "grey_light"
        return "ink" if depth == FACE - 1 or x % 6 == 2 else "grey_dark"
    if kind == "junk":
        if depth == FACE - 1:
            return "ink"
        return "orange" if depth == 0 else "red" if (x + depth) % 5 == 0 else "grey_dark"
    # tree: shaded canopy underside with trunks between the crowns
    if x % 8 in (3, 4) and depth >= 2:
        return "bark"
    return "ink" if depth == FACE - 1 else "leaf_dark"


def _inside(mask: int, x: int, y: int, scallop: int) -> bool:
    if not (0 <= y < 16):  # outside the tile: assume the corner's cell carries on unrounded
        y = min(max(y, 0), 15)
        cx = int(min(max(x, 0), 15) >= 8)
        return bool(mask & (1 << (cx + 2 * int(y >= 8))))
    if not (0 <= x < 16):
        return bool(mask & (1 << (int(x >= 8) + 2 * int(y >= 8))))
    cx, cy = int(x >= 8), int(y >= 8)
    on = lambda a, b: bool(mask & (1 << (a + 2 * b)))
    ax, ay = abs(x + 0.5 - 8), abs(y + 0.5 - 8)  # distance from the tile centre (where four cells meet)
    bump = lambda t: round(scallop * (1 - abs(math.sin(math.pi * (t + 0.5) / 8))))  # rounded bumps, notches at cell corners and mid-edges
    if on(cx, cy):
        ex = ax - (0 if on(1 - cx, cy) else bump(y))
        ey = ay - (0 if on(cx, 1 - cy) else bump(x))
        if ex < 0 or ey < 0:
            return False
        if not on(1 - cx, cy) and not on(cx, 1 - cy) and ex < ROUND and ey < ROUND:
            return math.hypot(ROUND - ex, ROUND - ey) <= ROUND
        return True
    if on(1 - cx, cy) and on(cx, 1 - cy):  # concave corner: fillet into the open quadrant
        r = ROUND - 3
        return ax < r and ay < r and math.hypot(r - ax, r - ay) > r
    return False


def blend_tile(kind: str, mask: int) -> Image.Image:
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    scallop = {"tree": 2, "water": 1}.get(kind, 1)
    edge = "soil_dark" if kind == "water" else "leaf_dark" if kind == "tree" else "ink"
    for y in range(T):
        for x in range(T):
            if not _inside(mask, x, y, scallop):
                continue
            if kind in GROUND:  # ground: tile texture, rim on every edge
                rim = any(not _inside(mask, x + dx, y + dy, scallop) for dx, dy in ((1, 0), (-1, 0), (0, -1), (0, 1)))
                img.putpixel((x, y), P[GROUND_EDGE[kind]] + (255,) if rim else GROUND_TEX[kind].getpixel((x, y)))
                continue
            c = _top(kind, x, y)
            if any(not _inside(mask, x + dx, y + dy, scallop) for dx, dy in ((1, 0), (-1, 0), (0, -1))):
                c = edge
            if kind != "water":  # 3/4 view: open ground within FACE px below -> this pixel is the front face
                drop = next((d for d in range(1, FACE + 1) if not _inside(mask, x, y + d, scallop)), 0)
                if drop:
                    c = _face(kind, x, FACE - drop)
            elif not _inside(mask, x, y + 1, scallop):
                c = edge
            img.putpixel((x, y), P[c] + (255,))
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tl = tiles()
    atlas = Image.new("RGBA", (T * 16, T * (1 + len(BLENDS) + len(GROUND))), (0, 0, 0, 0))
    assert len(tl) < 16
    for i, t in enumerate(tl):
        atlas.paste(t, (i * T, 0))
    atlas.paste(flower_deco(), (15 * T, 0))
    for row, kind in enumerate(BLENDS + GROUND, 1):
        for mask in range(1, 16):
            atlas.paste(blend_tile(kind, mask), (mask * T, row * T))
    atlas.save(OUT / "tiles.png")
    for out, sprites in ((OUT, SPRITES), (CONCEPT, CONCEPT_SPRITES)):
        out.mkdir(parents=True, exist_ok=True)
        for name, art in sprites.items():
            f0 = parse(art)
            sheet = Image.new("RGBA", (T * 2, T), (0, 0, 0, 0))
            sheet.paste(f0, (0, 0))
            sheet.paste(walk_frame(f0), (T, 0))
            sheet.save(out / f"{name}.png")
    f0 = parse(PORTAL)
    swap = PORTAL.translate(str.maketrans(PORTAL_SWAP))
    sheet = Image.new("RGBA", (T * 2, T), (0, 0, 0, 0))
    sheet.paste(f0, (0, 0))
    sheet.paste(parse(swap), (T, 0))
    sheet.save(OUT / "portal.png")
    print("wrote", len(SPRITES), "sprites + tiles.png to", OUT, "and", len(CONCEPT_SPRITES), "concept sprites to", CONCEPT)


if __name__ == "__main__":
    main()
