"""Hand-drawn creature sprites: 4 frames per view (front; walkers add right and back), late-NES / early-SNES detail (docs/FORGE_SETUP.md §5).

    python tools/art/draw_creature.py              # writes every creature below
    python tools/art/draw_creature.py dust_husk    # just one

Each creature is ASCII pixel art (keys from make_placeholder_art.KEY, plus the extras below; '.' is transparent).
Writes art/creatures/<id>/<tag>.png + <tag>.json per animation (front, plus walk_right/walk_up and attack_right/down/up for walkers) (Aseprite format, read by scripts/sheet.gd and the Creature Lab).
creature.json (name, notes, sounds) is kept by hand beside them.
"""
import json
import sys

from PIL import Image

from forge_generate import sheet_json
from make_placeholder_art import KEY, P
from palette import ROOT

KEY = {**KEY, "S": "straw", "x": "grey_light", "O": "orange"}


def grid(rows: list[str], w: int, h: int, top: int = 0) -> Image.Image:
    """Rows pasted at y=top on a w x h canvas."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        assert len(row) == w, f"row {y} is {len(row)} wide, not {w}: {row!r}"
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x, top + y), P[KEY[ch]] + (255,))
    return img


def lines(art: str) -> list[str]:
    return art.strip("\n").split("\n")


def nudge(img: Image.Image, dx: int, dy: int) -> Image.Image:
    """The frame slid by (dx, dy) on the same canvas (what slides off is cut)."""
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (dx, dy))
    return out


def recolor(img: Image.Image, swap: dict[str, str]) -> Image.Image:
    """Palette letters swapped (e.g. {"b": "P"}): the creature's flash colour."""
    to = {P[KEY[a]]: P[KEY[b]] + (255,) for a, b in swap.items()}
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] and px[x, y][:3] in to:
                px[x, y] = to[px[x, y][:3]]
    return out


def attack(walk: list[Image.Image], flash: dict[str, str], dx: int = 0, dy: int = 0) -> list[Image.Image]:
    """Wind-up, then the hit on frame 3: stand, rise, rise flashing, strike lunging (dx, dy) still flashing.
    The flash is the warning (docs/vision/README.md: every threat warns before it hurts)."""
    base = next((f for f in walk if f.getbbox()[1] >= 1), walk[0])  # a frame with headroom to rise into
    up = nudge(base, 0, -1)
    return [base, up, recolor(up, flash), recolor(nudge(base, dx, dy), flash)]


def with_attacks(views: dict[str, list[Image.Image]], flash: dict[str, str]) -> dict[str, list[Image.Image]]:
    """A walker's views plus attack_right (lunges right; left is a flip), attack_down and attack_up."""
    return {**views, "attack_right": attack(views["walk_right"], flash, dx=2),
            "attack_down": attack(views["front"], flash), "attack_up": attack(views["walk_up"], flash, dy=-1)}


# --- Dust Husk: burlap scarecrow, straw hat, the right leg a rusted iron joint fitted backwards (it limps) ---
HUSK_TOP = lines("""
......kkkk......
.....kSSSSk.....
....kSSnSSSk....
.kkkkSSSSSSkkkk.
kSSSSSSSSSSSSSSk
.kkkkkkkkkkkkkk.
....kaaaaaak....
...kakaaaakak...
...kaaaaaaaak...
...kaskskskak...
....knaaaank....
.SS.kkkaakkk.SS.
SkBBBBnaanBBBBkS
.SkkkannnnakkkS.
....kanaanak....
....kaanaaak....
....kSkSSkSk....
""")
HUSK_LEGS = [lines(s) for s in ("""
.....kSk.kek....
.....kak.kEk....
.....kak..kek...
.....kak..kok...
.....kak.kek....
....kssk.kEEk...
....kkkk.kkkk...
""", """
.....kSk.kek....
.....kak.kEk....
....kssk..kek...
....kkkk..kok...
..........kek...
.........kEEk...
.........kkkk...
""", """
.....kSk.kek....
.....kak.kEk....
.....kak..kek...
.....kak..kok...
.....kak.kek....
....kssk.kEEk...
....kkkk.kkkk...
""", """
.....kSk.kek....
.....kak..kek...
.....kak..kok...
.....kak.kek....
.....kak.kEEk...
....kssk.kkkk...
....kkkk........
""")]


# Back view: no face, a seam down the sack; the legs are the front legs mirrored (the iron leg swaps sides).
HUSK_BACK = lines("""
......kkkk......
.....kSSSSk.....
....kSSnSSSk....
.kkkkSSSSSSkkkk.
kSSSSSSSSSSSSSSk
.kkkkkkkkkkkkkk.
....kaaaaaak....
...kaanaanaak...
...kaaanaaaak...
...kaaaaaaaak...
....kSaSSaSk....
.SS.kkkaakkk.SS.
SkBBBBnaanBBBBkS
.SkkkannnnakkkS.
....kanaanak....
....kaaSaaak....
....kSkSSkSk....
""")

# Side view, facing right (left is a flip): the crossbar arm points forward; the iron knee bends backwards.
HUSK_SIDE = lines("""
.....kkkk.......
....kSSSSk......
...kSSnSSSk.....
..kkSSSSSSkkkkk.
.kSSSSSSSSSSSSSk
..kkkkkkkkkkkkk.
....kaaaaaak....
....kaaaakak....
....kaaaaaaak...
....kaaaaksk....
....knaaaank....
.....kkaakk.....
....kannaanBBBSS
....kannnnakkkS.
....kanaanak....
....kaanaaak....
....kSkSSkSk....
""")
HUSK_SIDE_LEGS = [lines(s) for s in ("""
......kSak......
.....kekak......
....kek.kak.....
...kok...kak....
....kek...kak...
....kEEk..kssk..
....kkkk..kkkk..
""", """
......kSak......
.....kekak......
....kok.kak.....
...kek..kak.....
..kEEk..kak.....
..kkk..kssk.....
.......kkkk.....
""", """
......kaSk......
......kakek.....
.....kak.kek....
....kak.kok.....
...kak....kek...
..kssk....kEEk..
..kkkk....kkkk..
""", """
......kSak......
......kekak.....
......kokkak....
......kek.kak...
......kek.kssk..
.....kEEk.kkkk..
.....kkkk.......
""")]


def walk(top: list[str], legs: list[list[str]], bob: tuple[int, ...]) -> list[Image.Image]:
    """Body over each leg pose; on `bob` frames the body rises a pixel (the gap above the legs is filled)."""
    frames = []
    for i, leg in enumerate(legs):
        up = 1 if i in bob else 0
        f = grid(top, 16, 25, 1 - up)
        if up:
            f.alpha_composite(grid(top[-1:], 16, 25, 17))
        f.alpha_composite(grid(leg, 16, 25, 18))
        frames.append(f)
    return frames


def husk() -> dict[str, list[Image.Image]]:
    # front: the straw leg pushes off (frame 1 rises); the iron leg only drags
    return with_attacks({"front": walk(HUSK_TOP, HUSK_LEGS, (1,)),
                         "walk_right": walk(HUSK_SIDE, HUSK_SIDE_LEGS, (1, 3)),
                         "walk_up": walk(HUSK_BACK, [[r[::-1] for r in leg] for leg in HUSK_LEGS], (1,))},
                        {"n": "r", "a": "O"})  # the shove: its stitching and sacking flush rust-red


# --- Spotter Drone: two rotors, red lens that flares when it marks you ---
DRONE_ROTOR = ["kEEEEk....kEEEEk", ".xeex......xeex."]
DRONE_BODY = lines("""
..kk........kk..
..kek......kek..
...kekkkkkkek...
....keeeeeek....
...keeEEEEeek...
...keEkrrkEek...
...keEkrPkEek...
...keEkkkkEek...
....keeeeeek....
.....kEEEEk.....
......kEEk......
.......kk.......
""")


def drone() -> dict[str, list[Image.Image]]:
    frames = []
    for i, y in enumerate((1, 0, 1, 2)):  # hover bob
        body = list(DRONE_BODY)
        if i == 2:  # lens flare
            body[5], body[6] = "...keEkPwkEek...", "...keEkwPkEek..."
        frames.append(grid([DRONE_ROTOR[i % 2]] + body, 16, 15, y))
    return {"front": frames}


# --- Mortar pit: tube in a sandbag ring; a warning light blinks, then it fires ---
MORTAR_TUBE = lines("""
..........kkkk..........
..........kEEk..........
..........kxEk..........
.........kkEEkk.........
..........keek..........
..........kEEk..........
""")
MORTAR_BASE = lines("""
........kkkEEkkk........
.......kEEEEEEEEk.......
...kkkkkkkkkkkkkkkkkk...
..kaaakaaaakaaaakaaak...
..knnakannnakannnaknnk..
.kkkkkkkkkkkkkkkkkkkkkk.
kaaaakaaaakaaaakaaaakaak
knnnakannnakannnakannnak
kkkkkkkkkkkkkkkkkkkkkkkk
""")
MORTAR_FX = {  # rows drawn above the muzzle (y 0-3)
    2: lines("""
.........y.YY.y.........
..........yYYy..........
.........yOyyOy.........
"""),
    3: lines("""
..........h.hh..........
.........hhhhhh.........
..........hhhh..........
"""),
}


def mortar() -> dict[str, list[Image.Image]]:
    frames = []
    for i in range(4):
        base = list(MORTAR_BASE)
        if i == 1:  # the warning light: it is about to fire
            base[1] = ".......kEEErrEEEk......."
        f = grid(MORTAR_TUBE, 24, 18, 3 + (i == 2))  # recoil
        f.alpha_composite(grid(base, 24, 18, 9))
        if i in MORTAR_FX:
            f.alpha_composite(grid(MORTAR_FX[i], 24, 18, 0))
        frames.append(f)
    return {"front": frames}


def shift(row: str, n: int) -> str:
    """Row slid n pixels right (negative: left), padding with transparency."""
    return ("." * n + row[:len(row) - n]) if n >= 0 else (row[-n:] + "." * -n)


# --- Sludgeling: a squat, glossy blob of sludge with two white eyes; crawls by squash and stretch ---
SLUDGE_BASE = lines("""
kggggggggggggggk
kgggggggggggggdk
kdgggggggggggddk
kddddddddddddddk
.kkkkkkkkkkkkkk.
""")
SLUDGE_FRONT = lines("""
.....kkkkkk.....
...kkgllgggkk...
..kgllgggggggk..
.kglggggggggggk.
.kggwwggggwwggk.
.kggwkggggwkggk.
""") + SLUDGE_BASE
SLUDGE_SIDE = lines("""
.......kkkkk....
.....kkgllggk...
....kgllgggggk..
...kglggggwwggk.
..kgggggggwkggk.
.kggggggggggggk.
""") + SLUDGE_BASE
SLUDGE_BACK = SLUDGE_FRONT[:4] + [SLUDGE_FRONT[3], SLUDGE_FRONT[3].replace("l", "g")] + SLUDGE_BASE


def crawl(body: list[str]) -> list[Image.Image]:
    """Rest, stretch (a body row doubled), rest, squash (a row dropped); the base stays on the ground."""
    stretch = body[:3] + body[2:]
    squash = body[:3] + body[4:]
    return [grid(b, 16, 13, 13 - len(b)) for b in (body, stretch, body, squash)]


def sludgeling() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": crawl(SLUDGE_FRONT), "walk_right": crawl(SLUDGE_SIDE), "walk_up": crawl(SLUDGE_BACK)},
                        {"g": "l"})  # the splash: the sludge glows lime


# --- Blight Moth: crimson moth with pink-spotted wings; flutters (wings open, then raised) ---
MOTH_OPEN = lines("""
.....k....k.....
......k..k......
.kkk..kkkk..kkk.
kbbbk.krrk.kbbbk
kbPbbkkrrkkbbPbk
kbbbbbkrrkbbbbbk
.kbbbbkrrkbbbbk.
..kkkkkrrkkkkk..
..kbbbkrrkbbbk..
.kbPbbkrrkbbPbk.
.kbbbk.kk.kbbbk.
..kkk......kkk..
""")
MOTH_RAISED = lines("""
.kk..k....k..kk.
kbPk..k..k..kPbk
kbbbk.kkkk.kbbbk
.kbbbkkrrkkbbbk.
..kbbbkrrkbbbk..
...kkkkrrkkkk...
....kbkrrkbk....
...kbPkrrkPbk...
..kbbk.kk.kbbk..
...kk......kk...
""")
MOTH_BODY_SIDE = lines("""
...kkkkkkkk..k..
..krrrrrrrrkk...
.krrrrrrrrrrrk..
..kkkkkkkkkkk...
""")
MOTH_WING_UP = lines("""
..kk............
..kbk...........
..kbbk..........
..kbPbk.........
..kbbbbk........
...kbPbbk.......
...kbbbbbk......
....kbbbbbk.....
""")
MOTH_WING_DOWN = lines("""
...kbbbbbbk.....
....kbPbbk......
.....kbbk.......
......kk........
""")


def flutter(open_: list[str], raised: list[str]) -> list[Image.Image]:
    return [grid(open_, 16, 16, 2), grid(raised, 16, 16, 2), grid(open_, 16, 16, 3), grid(raised, 16, 16, 3)]


def moth_side(up: bool, y: int) -> Image.Image:
    """The wing's root row sits under the body's top edge, so the body is drawn over it."""
    f = grid(MOTH_WING_UP, 16, 16, y) if up else grid(MOTH_WING_DOWN, 16, 16, 11 + y)
    f.alpha_composite(grid(MOTH_BODY_SIDE, 16, 16, 7 + y))
    return f


def blightmoth() -> dict[str, list[Image.Image]]:
    no_antennae = ["." * 16] * 2
    return with_attacks({"front": flutter(MOTH_OPEN, MOTH_RAISED),
                         "walk_right": [moth_side(True, 1), moth_side(False, 0), moth_side(True, 0), moth_side(False, 1)],
                         "walk_up": flutter(no_antennae + MOTH_OPEN[2:], MOTH_RAISED)},
                        {"b": "P", "r": "P"})  # the swoop: it pulses pink (the blight's warning colour)


# --- Frost Wraith: a pale hooded wisp of frozen breath with dark eyes; its tail sways as it drifts ---
WRAITH_HOOD = lines("""
.....kkkkkk.....
...kkwwiiiikk...
..kwwiiiiiiiik..
""")
WRAITH_FACE = lines("""
.kwiiikkkkiiiik.
.kiikcccccckiik.
.kiikckcckckiik.
.kiikcccccckiik.
.kiiikkkkkkiiik.
""")
WRAITH_NAPE = lines("""
.kwiiiiiiiiiiik.
.kiiiiiiiiiiiik.
.kwiiiiiiiiiiik.
.kiiiiiiiiiiiik.
.kiiiiiiiiiiiik.
""")
WRAITH_ROBE = lines("""
.kiiiiiiiiiiiik.
..kciiiiiiiick..
..kcciiiiiicck..
""")
WRAITH_TAIL = lines("""
...kcciiiicck...
....kcciicck....
.....kcicck.....
......kcck......
.......kk.......
""")
WRAITH_SIDE = lines("""
....kkkkkk......
...kwwiiiikk....
..kwiiiiiiiik...
.kwiiiiiiikkk...
.kiiiiiiikcck...
.kiiiiiiikkcck..
.kiiiiiiikccck..
.kiiiiiiiikkk...
.kiiiiiiiiiik...
..kciiiiiiick...
..kcciiiiicck...
""")
WRAITH_SIDE_TAILS = [lines(s) for s in ("""
..kcciiiicck....
.kcciicck.......
kccck...........
kck.............
.k..............
""", """
..kcciiiicck....
.kcciicck.......
.kccck..........
..kck...........
...k............
""")]


def sway(body: list[str], tail: list[str]) -> list[Image.Image]:
    """Hover bob; the tail tip swings right, back, left (each row further down swings further)."""
    frames = []
    for i, (lean, y) in enumerate(((0, 0), (1, 1), (0, 1), (-1, 0))):
        t = [tail[0]] + [shift(r, lean * ((j + 1) // 2)) for j, r in enumerate(tail[1:], 1)]
        frames.append(grid(body + t, 16, 17, y))
    return frames


def frostwraith() -> dict[str, list[Image.Image]]:
    side = [grid(WRAITH_SIDE + WRAITH_SIDE_TAILS[i % 2], 16, 17, y) for i, y in enumerate((0, 1, 1, 0))]
    return with_attacks({"front": sway(WRAITH_HOOD + WRAITH_FACE + WRAITH_ROBE, WRAITH_TAIL),
                         "walk_right": side,
                         "walk_up": sway(WRAITH_HOOD + WRAITH_NAPE + WRAITH_ROBE, WRAITH_TAIL)},
                        {"i": "w", "c": "i"})  # the chill: it frosts white



def stack(top: list[str], legs: list[str], w: int, h: int, up: int = 0) -> Image.Image:
    """Body over legs, feet on the bottom row; `up` lifts the body (the gap above the legs is filled)."""
    f = grid(legs, w, h, h - len(legs))
    y = h - len(legs) - len(top) - up
    f.alpha_composite(grid(top, w, h, y))
    for k in range(up):
        f.alpha_composite(grid(top[-1:], w, h, y + len(top) + k))
    return f


def mirror(rows: list[str]) -> list[str]:
    return [r[::-1] for r in rows]


# --- Leaking vat: a squat grey vat with orange hazard bands and a green dribble; it pulses, then surges ---
VAT = lines("""
.....kkkkkkkkkk.....
....kxxxxxxxxxxk....
...kkkkkkkkkkkkkk...
...kEeeeeeeeeeeEk...
...kooEoooEoooEok...
...kEeeegeeeeeeEk...
...kEeeegeeeeeeEk...
...kooEogoEoooEok...
...kEeeegeeeeeeEk...
...kEeeeegeeeeeEk...
...kkkkkkgkkkkkkk...
""")
VAT_PUDDLE = {0: ["......ddggdd........"], 1: [".....dddgggddd......"], 2: [".....dddgggddd......"],
              3: ["..ddddgglggdddd.....", "....ddd.....ddd....."]}
VAT_BUBBLES = lines("""
......g..l..g.......
........lgl.........
""")


def vat() -> dict[str, list[Image.Image]]:
    frames = []
    for i in range(4):
        body = [r.replace("o", "l") for r in VAT] if i == 3 else VAT  # the surge: its bands glow
        f = grid(body, 20, 15, 2)
        f.alpha_composite(grid(VAT_PUDDLE[i], 20, 15, 13))
        if i == 2:  # the warning: bubbles boil out of the lid
            f.alpha_composite(grid(VAT_BUBBLES, 20, 15, 0))
        frames.append(f)
    return {"front": frames}


# --- Moth nest: a lumpy blight cocoon on a dead stump, pocked with holes; it swells and a moth wing pokes out ---
NEST = lines("""
.......kkkkkk.......
.....kkbbbbbbkk.....
....kbbmbbbbmbbk....
...kbbkkbbbbbkkbk...
...kbbkPkbbbkPkbk...
...kbbbkkbbbbkkbk...
...kbmbbbbmbbbbbk...
...kbbbkkbbbbmbbk...
....kbkPkbbbbbbk....
....kbbkkbbmbbbk....
.....kkbbbbbbkk.....
.......kkBBkk.......
......kBBBBBBk......
.....kBBkBBkBBk.....
""")
NEST_WING = lines("""
.............kk.....
............kPPk....
.............kk.....
""")


def moth_nest() -> dict[str, list[Image.Image]]:
    frames = []
    for i in range(4):
        body = NEST
        if i == 1:  # it breathes: the holes glow
            body = [r.replace("P", "Y") for r in NEST]
        if i == 2:  # it swells a pixel taller
            body = body[:7] + body[6:]
        f = grid(body, 20, 16, 16 - len(body))
        if i == 3:  # a wing pokes out of the top hole
            f.alpha_composite(grid(NEST_WING, 20, 16, 1))
        frames.append(f)
    return {"front": frames}


# --- Drum Slinger: a big dark sludge creature holding a dented drum overhead; the drum bobs as it crawls ---
SLING_DRUM = lines("""
....kkkkkkkk....
...keoeoeoeok...
...kEEEEEEEEk...
...kEEEgEEEEk...
....kkkkkkkk....
....kd....dk....
""")
SLING_FRONT = lines("""
...kkkkkkkkkk...
..kddddddddddk..
.kddgddddddgddk.
.kdwkddddddwkdk.
.kddddddddddddk.
kddddgddddgddddk
kdgddddddddddgdk
.kkkkkkkkkkkkkk.
""")
SLING_SIDE = lines("""
....kkkkkkkkk...
..kkddddddddk...
.kdddgdddddddk..
.kddddddddwkdk..
.kdddddddddddk..
kddgdddddddddddk
kddddddddddgdddk
.kkkkkkkkkkkkkk.
""")
SLING_BACK = SLING_FRONT[:3] + [".kddddddddddddk."] + SLING_FRONT[4:]


def slinger_walk(body: list[str]) -> list[Image.Image]:
    """Rest, stretch, rest, squash, with the drum riding on top."""
    stretch, squash = body[:3] + body[2:], body[:2] + body[3:]
    return [grid(SLING_DRUM + b, 16, 16, 16 - len(SLING_DRUM) - len(b)) for b in (body, stretch, body, squash)]


def drum_slinger() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": slinger_walk(SLING_FRONT), "walk_right": slinger_walk(SLING_SIDE),
                         "walk_up": slinger_walk(SLING_BACK)}, {"d": "g", "E": "l"})  # the throw: drum and body glow


# --- Spore Bloater: a fat, spotted pink pod on stubby legs; it waddles, and swells pink before it pops ---
BLOAT_FRONT = lines("""
......kkkk......
....kkbbbbkk....
...kbbPbbbbbk...
..kbbbbbbbPbbk..
..kbPbwkbbwkbk..
.kbbbbbbbbbbbbk.
.kbPbbbbbbbbPbk.
.kbbbbbPbbbbbbk.
..kbbbbbbbbbbk..
...kkkkkkkkkk...
""")
BLOAT_SIDE = BLOAT_FRONT[:4] + ["..kbbbbbPbwkbk.."] + BLOAT_FRONT[5:]
BLOAT_BACK = BLOAT_FRONT[:4] + ["..kbPbbbbbbbbk.."] + BLOAT_FRONT[5:]
BLOAT_LEGS = [["...kbk....kbk...", "...kkk....kkk..."], ["...kbk....kbk...", "..........kkk..."],
              ["...kbk....kbk...", "...kkk....kkk..."], ["...kbk....kbk...", "...kkk.........."]]
BLOAT_SIDE_LEGS = [["....kbk.kbk.....", "....kkk.kkk....."], ["....kbk..kbk....", "....kkk..kkk...."]] * 2


def waddle(body: list[str], legs: list[list[str]]) -> list[Image.Image]:
    """The body sways a pixel toward the planted foot and lifts on the step frames."""
    sway = (0, 1, 0, -1)
    return [stack([shift(r, sway[i]) for r in body], leg, 16, 13, i % 2) for i, leg in enumerate(legs)]


def spore_bloater() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": waddle(BLOAT_FRONT, BLOAT_LEGS), "walk_right": waddle(BLOAT_SIDE, BLOAT_SIDE_LEGS),
                         "walk_up": waddle(BLOAT_BACK, BLOAT_LEGS)}, {"b": "P", "P": "w"})  # the swell before the pop


# --- Hedge Crawler: a creeping thorn bush with pink barbs and root feet ---
HEDGE_FRONT = lines("""
....k.k..k.k....
...kPkLkkLkPk...
..kLLLLLLLLLLk..
.kLLPLLLLLLPLLk.
.kLLwkLLLLwkLLk.
PkLLLLLLLLLLLLkP
.kLLPLLLLLLPLLk.
..kkLkkkkkkLkk..
..LLk......kLL..
""")
HEDGE_SIDE = HEDGE_FRONT[:4] + [".kLLPLLLLLLwkLk."] + HEDGE_FRONT[5:]
HEDGE_BACK = HEDGE_FRONT[:4] + [".kLLLLLLLLLLLLk."] + HEDGE_FRONT[5:]


def hedge_crawler() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": crawl(HEDGE_FRONT), "walk_right": crawl(HEDGE_SIDE), "walk_up": crawl(HEDGE_BACK)},
                        {"L": "G", "P": "w"})  # the lash: fresh green and bright barbs


# --- Rad Tick: a fingernail-sized teal bug; it hops, and glows brighter before it leaps ---
TICK_FRONT = lines("""
..k......k..
...k....k...
..kkkkkkkk..
.kttttttttk.
kttwkttwkttk
kttttttttttk
.kttttttttk.
""")
TICK_SIDE = lines("""
........k...
.......k....
..kkkkkkk...
.ktttttttk..
ktttttttwkk.
kttttttttttk
.kttttttttk.
""")
TICK_BACK = TICK_FRONT[:4] + ["kttttttttttk"] + TICK_FRONT[5:]
TICK_LEGS = ["k.k.k..k.k.k", ".k.k.kk.k.k."]
TICK_SIDE_LEGS = [".k.k.k.k.k..", "k.k.k.k.k..."]


def hop(body: list[str], legs: list[str]) -> list[Image.Image]:
    """Scuttle on alternate legs; the body hops a pixel on frame 1."""
    return [stack(body, [legs[i % 2]], 12, 9, 1 if i == 1 else 0) for i in range(4)]


def rad_tick() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": hop(TICK_FRONT, TICK_LEGS), "walk_right": hop(TICK_SIDE, TICK_SIDE_LEGS),
                         "walk_up": hop(TICK_BACK, TICK_LEGS)}, {"t": "i"})  # glows brighter before the leap


# --- Fallout Hulk: a hulking figure in ash-caked armour with a glowing teal core; heavy, stomping steps ---
HULK_FRONT = lines("""
.....kkkkkkkkkk.....
....khhhhhhhhhhk....
....khkkhhhhkkhk....
....khtthhhhtthk....
....khhhhhhhhhhk....
..kkkkkkkkkkkkkkkk..
.khhheeeeeeeeeehhhk.
.khhheeeettteeehhhk.
.khhheeeetwteeehhhk.
.khhheeeettteeehhhk.
.khhkeeeeeeeeeekhhk.
.kkk.keeeeeeeeek.kkk
....kEEEEEEEEEEk....
""")
HULK_BACK = HULK_FRONT[:2] + ["....khhhhhhhhhhk...."] * 2 + HULK_FRONT[4:7] + \
    [".khhheeeeeeeeeehhhk."] * 3 + HULK_FRONT[10:]
HULK_SIDE = lines("""
......kkkkkkkk......
.....khhhhhhhhk.....
.....khhhhhkkhk.....
.....khhhhhhtthk....
.....khhhhhhhhk.....
....kkkkkkkkkkkk....
...khhheeeeeteek....
...khhheeeeettek....
...khhheeeeeteek....
...khhkeeeeeeeek....
...kkk.keeeeeek.....
......kEEEEEEk......
......kEEEEEEk......
""")
HULK_LEGS = [lines(s) for s in ("""
....keeek..keeek....
....keeek..keeek....
....kEEEk..kEEEk....
...kkkkkk..kkkkkk...
""", """
....keeek..keeek....
....kEEEk..keeek....
...kkkkkk..kEEEk....
...........kkkkkk...
""")]
HULK_LEGS.append(HULK_LEGS[0])
HULK_LEGS.append(mirror(HULK_LEGS[1]))
HULK_SIDE_LEGS = [lines(s) for s in ("""
......keekkeek......
......keekkeek......
......kEEkkEEk......
.....kkkkkkkkkk.....
""", """
......keek.keek.....
.....keek...keek....
.....kEEk...kEEk....
....kkkkk...kkkkk...
""")] * 2


def hulk_walk(top: list[str], legs: list[list[str]]) -> list[Image.Image]:
    return [stack(top, leg, 20, 18, 0 if i % 2 else 1) for i, leg in enumerate(legs)]


def fallout_hulk() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": hulk_walk(HULK_FRONT, HULK_LEGS), "walk_right": hulk_walk(HULK_SIDE, HULK_SIDE_LEGS),
                         "walk_up": hulk_walk(HULK_BACK, [mirror(leg) for leg in HULK_LEGS])},
                        {"t": "w", "h": "t"})  # the stomp: its armour flushes teal from the core


# --- Sweep gun: a turret on a plinth; a red light, then the barrel flashes as the beam fires ---
SWEEP = lines("""
........kkkkkkkk........
.......keeeeeeeek.......
.......keEEEEEEek.......
.......keEEEEEEekkkkkkkk
.......keEEEEEEeeeeeeeek
.......keEEEEEEekkkkkkkk
.......keeeeeeeek.......
......kkkkkkkkkkkk......
.....kEEEEEEEEEEEEk.....
....kEEEEEEEEEEEEEEk....
....kkkkkkkkkkkkkkkk....
""")


def sweep_gun() -> dict[str, list[Image.Image]]:
    frames = []
    for i in range(4):
        rows = list(SWEEP)
        if i == 1:  # the warning light
            rows[2] = ".......keEErrEEek......."
        if i == 2:  # firing: the barrel glows and flashes at the muzzle
            rows[3:6] = [".......keEEEEEEekkkkkkky", ".......keEEEEEEeYYYYYYYy", ".......keEEEEEEekkkkkkky"]
        f = grid(rows, 24, 14, 3)
        if i == 3:  # smoke
            f.alpha_composite(grid(["....................h.h.", ".....................h.."], 24, 14, 1))
        frames.append(f)
    return {"front": frames}


# --- Flamethrower: a fuel-tank turret bolted to a plinth (Keycard Run); pilot light, then the nozzle roars ---
FLAMER = lines("""
....kkkk....kkkk....
...kooook..koooook..
...koyook..kooyook..
...koooookkkooooook.
...kooookEEkoooook..
...kkkkkkEEkkkkkkk..
.......keEEek.......
.......keEEek.......
......kkkeekkk......
.....kEEEEEEEEk.....
....kEEEEEEEEEEk....
....kkkkkkkkkkkk....
""")


def flamethrower() -> dict[str, list[Image.Image]]:
    frames = []
    for i in range(4):
        rows = list(FLAMER)
        if i == 1:  # pilot light at the nozzle
            rows[8] = "......kkkYYkkk......"
        if i == 2:  # firing: the nozzle glows and the tanks flash
            rows[6:9] = [".......kyYYyk.......", ".......kyYYyk.......", "......kkkyykkk......"]
            rows[2] = "...kryyok..kooyrok.."
        f = grid(rows, 20, 14, 2)
        if i == 3:  # smoke
            f.alpha_composite(grid([".........h.h........", "..........h........."], 20, 14, 0))
        frames.append(f)
    return {"front": frames}


# --- Flame tractor: an orange farm tractor with a flame nozzle bolted to the front; treads roll as it drives ---
TRACTOR_FRONT = lines("""
......kkkkkkkk......
......kEccccEk......
......kEccccEk......
..kkkkkkkkkkkkkkkk..
.kEEkoooooooookEEk..
.kEEkoooooooookEEk..
.kEEkoyoooooyokEEk..
.kEEkoooooooookEEk..
.kkkkkkkkekkkkkkkk..
........kek.........
........kyk.........
""")
TRACTOR_BACK = ["........kk..........", "........kk.........."] + TRACTOR_FRONT[:6] + \
    [".kEEkorooooorokEEk..", TRACTOR_FRONT[7], ".kkkkkkkkkkkkkkkkk.."]
TRACTOR_SIDE = lines("""
....kkkkkkk.........
....kEcccEk.........
....kEcccEk.........
..kkkkkkkkkkkkkkk...
..kooooooooooooook..
..kooooooooooooyok..
..kooooooooooooookkk
..kkkkkkkkkkkkkkkk..
.kEEEEk....kEEEk....
.kEkkEk....kEkEk....
.kEEEEk....kEEEk....
..kkkk......kkk.....
""")
TRACTOR_SPOKES = (".kEkkEk....kEkEk....", ".kkEEkk....kkEkk....")


def treads(rows: list[str], i: int) -> list[str]:
    """Tread stripes that roll a row per frame: the wheels' pixels on alternate rows go dark."""
    return ["".join("k" if (y + i) % 2 == 0 and x in (2, 3, 15, 16) and ch == "E" else ch for x, ch in enumerate(r))
            for y, r in enumerate(rows)]


def flame_tractor() -> dict[str, list[Image.Image]]:
    side = [grid(TRACTOR_SIDE[:9] + [TRACTOR_SPOKES[i % 2]] + TRACTOR_SIDE[10:], 20, 13, 1) for i in range(4)]
    return with_attacks({"front": [grid(treads(TRACTOR_FRONT, i), 20, 13, 2) for i in range(4)], "walk_right": side,
                         "walk_up": [grid(treads(TRACTOR_BACK, i), 20, 13, 2) for i in range(4)]},
                        {"o": "y", "y": "w"})  # it flares before the burst


# --- Mine: a small grey dome half-buried in the dirt; its light blinks when you step near ---
def mine() -> dict[str, list[Image.Image]]:
    return {"front": [grid(["....kk....", f"...k{light}k...", ".kkkkkkkk.", "keeeeeeeek", "kaaaaaaaak"], 10, 8, 3)
                      for light in ("EE", "rr", "EE", "yy")]}



# --- Spill Colossus (Chemical Sludge boss): a sludgeling grown huge, rusted drums sunk in its back, four eyes, a slack mouth ---
def centred(rows: list[str], w: int) -> list[str]:
    return [r.center(w, ".") for r in rows]


COLOSSUS_DRUMS = lines("""
.kkkkkk............kkkkkk.
.kEEEEk............kEEEEk.
.koooEk....kkkk....kEoook.
.kEEEEkkkkkgllgkkkkkEEEEk.
""")
COLOSSUS_BASE = lines("""
kggggggggggggggggggggggggggggggk
kgggggggggggggggggggggggggggggdk
kdgggggggggggggggggggggggggggddk
kddddddddddddddddddddddddddddddk
.kkkkkkkkkkkkkkkkkkkkkkkkkkkkkk.
""")
COLOSSUS_FRONT = centred(COLOSSUS_DRUMS + lines("""
kkgEEEEggglllggggggggEEEEgkk
kgglgEEgglllggggggggggEEgggk
kglggggglllggggggggggggggggggk
kgggwwgggggwwggggwwgggggwwgggk
kgggwkgggggwkggggwkgggggwkgggk
kggggggggggggggggggggggggggggk
kgggggggkkkkkkkkkkkkkkgggggggk
kggggggkddddddddddddddkggggggk
kgggggggkkkkkkkkkkkkkkgggggggk
"""), 32) + COLOSSUS_BASE
COLOSSUS_SIDE = centred(COLOSSUS_DRUMS + lines("""
kkgEEEEggglllggggggggEEEEgkk
kgglgEEgglllggggggggggEEgggk
kglggggglllggggggggggggggggggk
kggggggggggggggwwgggggwwggggkk
kggggggggggggggwkgggggwkgggggk
kgggggggggggggggggggggggggggggk
kggggggggggggggggggggkkkkkkgggk
kgggggggggggggggggggkddddddkgk
kggggggggggggggggggggkkkkkkgggk
"""), 32) + COLOSSUS_BASE
COLOSSUS_BACK = centred(COLOSSUS_DRUMS + lines("""
kkgEEEEggglllggggggggEEEEgkk
kgglgEEgglllggggggggggEEgggk
kglggggglllggggggggggggggggggk
kggggggggggggggggggggggggggggk
kgggggdggggggggggggggggdgggggk
kggggggggggggggggggggggggggggk
kgggggggggggdggggdgggggggggggk
kggggggggggggggggggggggggggggk
kggggggggggggggggggggggggggggk
"""), 32) + COLOSSUS_BASE


def heave(body: list[str]) -> list[Image.Image]:
    """The Sludgeling's crawl at boss size: rest, stretch, rest, squash; the base stays on the ground."""
    stretch = body[:6] + body[5:]
    squash = body[:6] + body[7:]
    return [grid(b, 32, 24, 24 - len(b)) for b in (body, stretch, body, squash)]


def spill_colossus() -> dict[str, list[Image.Image]]:
    return with_attacks({"front": heave(COLOSSUS_FRONT), "walk_right": heave(COLOSSUS_SIDE),
                         "walk_up": heave(COLOSSUS_BACK)}, {"g": "l", "d": "g"})  # the slam: the whole body glows


CREATURES = {"dust_husk": (husk, 6), "sludgeling": (sludgeling, 5), "blightmoth": (blightmoth, 10),
             "frostwraith": (frostwraith, 6), "spotter_drone": (drone, 8), "mortar_pit": (mortar, 4),
             "leaking_vat": (vat, 4), "drum_slinger": (drum_slinger, 5), "spore_bloater": (spore_bloater, 6),
             "hedge_crawler": (hedge_crawler, 5), "rad_tick": (rad_tick, 12), "fallout_hulk": (fallout_hulk, 4),
             "sweep_gun": (sweep_gun, 6), "flame_tractor": (flame_tractor, 8), "mine": (mine, 6), "spill_colossus": (spill_colossus, 4),
             "moth_nest": (moth_nest, 4), "flamethrower": (flamethrower, 6)}  # id: (frames, fps)
ATTACK_FPS = 10  # attack_* play in 0.4 s: Roster.ATTACK_WINDUP


def write(cid: str) -> None:
    make, fps = CREATURES[cid]
    out = ROOT / "art" / "creatures" / cid
    out.mkdir(parents=True, exist_ok=True)
    for tag, frames in make().items():
        assert len(frames) == 4, "creature animations have 4 frames"
        w, h = frames[0].size
        sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            sheet.paste(f, (i * w, 0))
        sheet.save(out / f"{tag}.png")
        meta = sheet_json(f"{tag}.png", frames, ATTACK_FPS if tag.startswith("attack") else fps, tag)
        meta["meta"]["app"] = "tools/art/draw_creature.py"
        (out / f"{tag}.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
        print("wrote", out / f"{tag}.png", f"{w}x{h} x{len(frames)}")


if __name__ == "__main__":
    for cid in sys.argv[1:] or CREATURES:
        write(cid)
