"""Draw OpenPose-format pose skeletons for the pose ControlNet, from keypoints we define, so no pose
*detector* is needed (the common OpenPose detectors are licensed for non-commercial research only).

    python tools/art/pose.py walk out.png --sheet 4x1 --cell 24x32   # 4 walk poses, same canvas as the sheet render
    python tools/art/pose.py walk out.png --sheet 4x2 --cell 24x32 --figure 36   # 8 poses, ~36 px tall after --native 8

The canvas matches tools/art/forge_generate.py's render size for that --sheet/--size, so pass the same values.
Keypoints use the OpenPose body-18 order and limb colours SDXL pose ControlNets were trained on. Poses are a
side view facing right (shoulders and hips overlap; profile head), and each figure fills its cell's height.
"""
import argparse
import math

from PIL import Image, ImageDraw

from forge_generate import sheet_dims

# OpenPose body-18: nose, neck, r-shoulder, r-elbow, r-wrist, l-shoulder, l-elbow, l-wrist,
# r-hip, r-knee, r-ankle, l-hip, l-knee, l-ankle, r-eye, l-eye, r-ear, l-ear
LIMBS = [(1, 2), (1, 5), (2, 3), (3, 4), (5, 6), (6, 7), (1, 8), (8, 9), (9, 10), (1, 11), (11, 12), (12, 13),
         (1, 0), (0, 14), (14, 16), (0, 15), (15, 17)]
COLORS = [(255, 0, 0), (255, 85, 0), (255, 170, 0), (255, 255, 0), (170, 255, 0), (85, 255, 0), (0, 255, 0),
          (0, 255, 85), (0, 255, 170), (0, 255, 255), (0, 170, 255), (0, 85, 255), (0, 0, 255), (85, 0, 255),
          (170, 0, 255), (255, 0, 255), (255, 0, 170), (255, 0, 85)]

# side view facing right, in a 0..1 box (y down): near (left) side slightly forward, far side hidden behind;
# profile head shows the near eye and ear only
STAND = {0: (.58, .1), 1: (.5, .2), 2: (.48, .21), 5: (.52, .21), 8: (.48, .52), 11: (.52, .52),
         15: (.56, .08), 17: (.5, .09)}


def walk_pose(phase: float) -> dict[int, tuple[float, float]]:
    """One walk-cycle pose; phase 0..1. At 0 and 0.5 the legs are at full stride (contact, opposite legs
    forward); at 0.25 and 0.75 they pass, with the swinging leg's knee lifted. The body rises when passing."""
    s = math.cos(phase * math.tau)       # stride: +1 near leg forward, -1 far leg forward
    lift = math.sin(phase * math.tau)    # which leg is swinging through
    bob = -0.02 * (1 - abs(s))
    p = {k: (x, y + bob) for k, (x, y) in STAND.items()}
    for hip, knee, ankle, sign in ((11, 12, 13, 1), (8, 9, 10, -1)):
        hx, hy = p[hip]
        up = 0.06 * max(0.0, lift * sign)
        p[knee] = (hx + 0.1 * s * sign + up, hy + 0.21 - up)
        p[ankle] = (hx + 0.17 * s * sign, hy + 0.44 - 1.4 * up)
    for sh, el, wr, sign in ((5, 6, 7, -1), (2, 3, 4, 1)):  # arms swing against the legs
        sx, sy = p[sh]
        p[el] = (sx + 0.07 * s * sign, sy + 0.15)
        p[wr] = (sx + 0.12 * s * sign, sy + 0.29)
    return p


def idle_pose(phase: float) -> dict[int, tuple[float, float]]:
    p = walk_pose(0.25)  # weight on both feet, arms at rest
    breathe = 0.01 * math.sin(phase * math.tau)
    return {k: (x, y - breathe if k in (0, 1, 2, 5, 15, 17) else y) for k, (x, y) in p.items()}


# front view (facing the camera, walking down the screen): the person's right side is on the image's left
FRONT = {0: (.5, .1), 1: (.5, .2), 2: (.41, .21), 5: (.59, .21), 8: (.45, .52), 11: (.55, .52),
         14: (.48, .08), 15: (.52, .08), 16: (.45, .09), 17: (.55, .09)}


def walk_front(phase: float, back: bool = False) -> dict[int, tuple[float, float]]:
    """Walking toward (front) or away from (back) the camera: the stride shows as feet lifting in turn, with a
    slight sway. The back view drops the face points (that is how pose models tell front from back) and
    mirrors left and right, since we see the person's right side on the right."""
    s = math.cos(phase * math.tau)
    lift = math.sin(phase * math.tau)
    sway = 0.012 * s
    p = {k: (x + sway, y - 0.015 * (1 - abs(s))) for k, (x, y) in FRONT.items()}
    for hip, knee, ankle, sign in ((8, 9, 10, 1), (11, 12, 13, -1)):
        hx, hy = p[hip]
        up = 0.05 * max(0.0, lift * sign)
        p[knee] = (hx, hy + 0.21 - up)
        p[ankle] = (hx, hy + 0.44 - 1.6 * up)
    for sh, el, wr, sign in ((2, 3, 4, 1), (5, 6, 7, -1)):
        sx, sy = p[sh]
        p[el] = (sx - 0.02 * sign, sy + 0.15)
        p[wr] = (sx - 0.03 * sign, sy + 0.29 - 0.03 * s * sign)
    if back:
        p = {k: (1 - x, y) for k, (x, y) in p.items() if k not in (0, 14, 15)}
    return p


# casting a power: wind up, reach, release toward the facing, recover (one key per frame of a 4-frame sheet)
CAST_KEYS = [-0.4, 0.4, 1.0, 0.6]


def cast_pose(phase: float, facing: str = "side") -> dict[int, tuple[float, float]]:
    """Both arms push out toward where the character faces; legs planted, a lean into the release."""
    e = CAST_KEYS[int(phase * len(CAST_KEYS)) % len(CAST_KEYS)]
    if facing == "side":
        p = idle_pose(0)
        lean = 0.03 * e
        p = {k: (x + (lean if k in (0, 1, 2, 5, 15, 17) else 0), y) for k, (x, y) in p.items()}
        for sh, el, wr in ((5, 6, 7), (2, 3, 4)):
            sx, sy = p[sh]
            p[el] = (sx + 0.12 * e, sy + 0.12 - 0.06 * max(e, 0))
            p[wr] = (sx + 0.26 * e, sy + 0.24 - 0.14 * max(e, 0))
        return p
    back = facing == "back"
    p = walk_front(0.25, back)  # feet together, then raise the arms: out to the sides and up as the power releases
    for sh, el, wr, sign in ((2, 3, 4, -1), (5, 6, 7, 1)):
        if back:
            sign = -sign
        sx, sy = p[sh]
        p[el] = (sx + sign * (0.06 + 0.06 * e), sy + 0.13 - 0.12 * max(e, 0))
        p[wr] = (sx + sign * (0.08 + 0.12 * e), sy + 0.26 - 0.32 * max(e, 0))
    return p


def draw(poses: list[dict[int, tuple[float, float]]], width: int, height: int, rows: int = 1, figure: float = 0) -> Image.Image:
    """figure: wanted figure height in render pixels (0 = fill the cell); smaller figures sit on the cell's floor."""
    img = Image.new("RGB", (width, height), (0, 0, 0))
    d = ImageDraw.Draw(img)
    cols = math.ceil(len(poses) / rows)
    cw, ch = width / cols, height / rows
    scale = min(ch * 0.88, figure) if figure else ch * 0.88  # x uses the same scale so proportions hold
    line = max(3, int(ch / 70))
    for i, pose in enumerate(poses):
        cx, top = (i % cols + 0.5) * cw, (i // cols) * ch + ch * 0.94 - scale
        pt = lambda k: (cx + (pose[k][0] - 0.5) * scale, top + pose[k][1] * scale)
        for n, (a, b) in enumerate(LIMBS):
            if a in pose and b in pose:
                d.line([pt(a), pt(b)], fill=COLORS[n % len(COLORS)], width=line)
        for k in pose:
            x, y = pt(k)
            d.ellipse([x - line, y - line, x + line, y + line], fill=COLORS[k % len(COLORS)])
    return img


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["walk", "idle", "cast"])
    ap.add_argument("out")
    ap.add_argument("--sheet", default="4x1", help="COLSxROWS, the same as forge_generate.py --sheet")
    ap.add_argument("--cell", default="24x32", help="frame size, the same as forge_generate.py --size")
    ap.add_argument("--figure", type=float, default=0, help="figure height in final pixels after --native shrinking (e.g. 36)")
    ap.add_argument("--grid", type=int, default=8, help="the --native factor the render will be shrunk by")
    ap.add_argument("--facing", choices=["side", "front", "back"], default="side",
                    help="side = facing right (mirror for left), front = walking down the screen, back = walking up")
    a = ap.parse_args()
    cols, rows = (int(n) for n in a.sheet.lower().split("x"))
    w, h = (int(n) for n in a.cell.lower().split("x"))
    width, height = sheet_dims(cols, rows, w, h)
    if a.kind == "cast":
        make = lambda ph: cast_pose(ph, a.facing)
    elif a.facing == "side":
        make = walk_pose if a.kind == "walk" else idle_pose
    else:  # idle from the front or back is the passing pose, breathing
        back = a.facing == "back"
        make = (lambda ph: walk_front(ph, back)) if a.kind == "walk" else (lambda ph: walk_front(0.25 + 0.03 * math.sin(ph * math.tau), back))
    n = cols * rows
    draw([make(f / n) for f in range(n)], width, height, rows, a.figure * a.grid).save(a.out)
    print(f"wrote {a.out} ({width}x{height})")
