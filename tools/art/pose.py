"""Draw OpenPose-format pose skeletons for the pose ControlNet, from keypoints we define, so no pose
*detector* is needed (the common OpenPose detectors are licensed for non-commercial research only).

    python tools/art/pose.py walk out.png              # 4 walk poses side by side, 1024x1024 (feeds --sheet 4x1)
    python tools/art/pose.py idle out.png --frames 1

Keypoints use the OpenPose body-18 order and limb colours that SDXL pose ControlNets were trained on.
Coordinates are in a 0..1 box per frame, (0, 0) top-left, for a three-quarter view facing right.
"""
import argparse
import math

from PIL import Image, ImageDraw

# OpenPose body-18: nose, neck, r-shoulder, r-elbow, r-wrist, l-shoulder, l-elbow, l-wrist,
# r-hip, r-knee, r-ankle, l-hip, l-knee, l-ankle, r-eye, l-eye, r-ear, l-ear
LIMBS = [(1, 2), (1, 5), (2, 3), (3, 4), (5, 6), (6, 7), (1, 8), (8, 9), (9, 10), (1, 11), (11, 12), (12, 13),
         (1, 0), (0, 14), (14, 16), (0, 15), (15, 17)]
COLORS = [(255, 0, 0), (255, 85, 0), (255, 170, 0), (255, 255, 0), (170, 255, 0), (85, 255, 0), (0, 255, 0),
          (0, 255, 85), (0, 255, 170), (0, 255, 255), (0, 170, 255), (0, 85, 255), (0, 0, 255), (85, 0, 255),
          (170, 0, 255), (255, 0, 255), (255, 0, 170), (255, 0, 85)]

STAND = {0: (.52, .16), 1: (.5, .27), 2: (.42, .28), 5: (.58, .28), 8: (.45, .55), 11: (.55, .55),
         14: (.5, .14), 15: (.55, .14), 16: (.46, .16), 17: (.58, .16)}


def walk_pose(phase: float) -> dict[int, tuple[float, float]]:
    """One walk-cycle pose; phase 0..1. At 0 and 0.5 the legs are at full stride (contact, opposite legs
    forward); at 0.25 and 0.75 they pass, with the swinging leg's knee lifted. The body rises when passing."""
    p = dict(STAND)
    s = math.cos(phase * math.tau)       # stride: +1 right leg forward, -1 left leg forward
    lift = math.sin(phase * math.tau)    # which leg is swinging through
    bob = -0.015 * (1 - abs(s))
    p = {k: (x, y + bob) for k, (x, y) in p.items()}
    for hip, knee, ankle, sign in ((8, 9, 10, 1), (11, 12, 13, -1)):
        hx, hy = p[hip]
        up = 0.05 * max(0.0, lift * sign)
        p[knee] = (hx + 0.09 * s * sign + up, hy + 0.17 - up)
        p[ankle] = (hx + 0.16 * s * sign, hy + 0.36 - 1.4 * up)
    for sh, el, wr, sign in ((2, 3, 4, -1), (5, 6, 7, 1)):
        sx, sy = p[sh]
        p[el] = (sx + 0.06 * s * sign, sy + 0.13)
        p[wr] = (sx + 0.1 * s * sign, sy + 0.25)
    return p


def idle_pose(phase: float) -> dict[int, tuple[float, float]]:
    p = walk_pose(0.25)  # arms and legs at rest
    breathe = 0.008 * math.sin(phase * math.tau)
    return {k: (x, y - breathe if k in (0, 1, 2, 5, 14, 15, 16, 17) else y) for k, (x, y) in p.items()}


def draw(poses: list[dict[int, tuple[float, float]]], size: int = 1024) -> Image.Image:
    img = Image.new("RGB", (size, size), (0, 0, 0))
    d = ImageDraw.Draw(img)
    cell = size / len(poses)
    for i, pose in enumerate(poses):
        pt = lambda k: (i * cell + pose[k][0] * cell, size / 2 - cell / 2 + pose[k][1] * cell)
        width = max(2, int(cell / 40))
        for n, (a, b) in enumerate(LIMBS):
            if a in pose and b in pose:
                d.line([pt(a), pt(b)], fill=COLORS[n % len(COLORS)], width=width)
        for k in pose:
            x, y = pt(k)
            d.ellipse([x - width, y - width, x + width, y + width], fill=COLORS[k % len(COLORS)])
    return img


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["walk", "idle"])
    ap.add_argument("out")
    ap.add_argument("--frames", type=int, default=4)
    a = ap.parse_args()
    make = walk_pose if a.kind == "walk" else idle_pose
    draw([make(f / a.frames) for f in range(a.frames)]).save(a.out)
    print("wrote", a.out)
