"""Hub props in the faceted style (2026-12-16), replacing the free Creator Store models:
HubLamp (Victorian street lamp, 15 studs), HubFountain (three tiers, 26 wide; the hub's
giant basketball sits in its top dish), HubBench, HubFlowerBed and HubTree1-4.

Run in Blender with ONLY / EXPORT as in beasts_faceted.py. Origin at the base, front +Y.
"""

import importlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import faceted as F  # noqa: E402

importlib.reload(F)
from mathutils import Vector  # noqa: E402

V = Vector
IRON = ("Metal", (32, 32, 40))


def lamp():
    b = F.Beast("HubLamp", {"Iron": IRON, "Glass": ("Neon", (255, 205, 120)), "Trim": ("Metal", (200, 160, 70))})
    b.lathe("Iron", [(0.0, 0.0), (0.75, 0.0), (0.75, 0.35), (0.55, 0.5), (0.5, 1.1), (0.32, 1.3), (0.0, 1.3)], 8, closed=False)
    b.lathe("Trim", [(0.0, 1.25), (0.42, 1.25), (0.42, 1.45), (0.0, 1.45)], 8, closed=False)
    b.tube("Iron", [(0, 0, 1.4), (0, 0, 6.0), (0, 0, 11.3)], [0.24, 0.2, 0.17], 8)
    for z in (4.0, 8.5):
        b.lathe("Trim", [(0.0, z), (0.3, z), (0.3, z + 0.25), (0.0, z + 0.25)], 8, closed=False)
    # scrolls under the lantern
    for r in (-1, 1):
        b.cone("Iron", [(0, 0, 10.2), (r * 0.55, 0, 10.6), (r * 0.6, 0, 11.2), (r * 0.35, 0, 11.4)], [0.07, 0.07, 0.06, 0.05], 5)
    b.lathe("Iron", [(0.0, 11.3), (0.45, 11.3), (0.45, 11.5), (0.0, 11.5)], 8, closed=False)
    b.loft("Glass", [((0, 0, 11.5), 0.38, 0.38, 6.0), ((0, 0, 12.9), 0.6, 0.6, 6.0)], 4)
    for k in range(4):  # lantern frame posts at the corners
        a = math.pi / 4 + k * math.pi / 2
        b.cone("Iron", [(math.cos(a) * 0.5, math.sin(a) * 0.5, 11.45), (math.cos(a) * 0.82, math.sin(a) * 0.82, 12.95)], [0.06, 0.06], 4)
    b.loft("Iron", [((0, 0, 12.9), 0.9, 0.9, 6.0), ((0, 0, 13.15), 0.9, 0.9, 6.0), ((0, 0, 13.9), 0.12, 0.12, 6.0)], 4)
    b.ball("Trim", (0, 0, 14.05), 0.16, 0.16, 0.16, 6, 4)
    return b


def fountain():
    b = F.Beast(
        "HubFountain",
        {
            "Stone": ("Slate", (160, 158, 170)),
            "Trim": ("Metal", (230, 180, 60)),
            "Water": ("Glass", (90, 180, 255)),
            "Spray": ("SmoothPlastic", (200, 240, 255)),
        },
        sheets=("Spray",),
    )
    # outer basin: up the outside, over the lip, down the inside to the floor
    b.lathe("Stone", [(12.6, 0.0), (13.0, 0.2), (13.0, 1.2), (12.4, 1.45), (11.8, 1.45), (11.6, 1.2), (11.6, 0.3), (0.0, 0.3), (0.0, 0.0)], 16)
    b.lathe("Trim", [(12.0, 1.42), (12.45, 1.42), (12.45, 1.6), (12.0, 1.6)], 16)
    b.lathe("Water", [(0.0, 0.95), (11.65, 0.95), (11.65, 1.05), (0.0, 1.05)], 16, closed=False)
    # central column with the middle and top bowls
    b.lathe("Stone", [(0.0, 0.3), (2.4, 0.3), (2.0, 1.3), (1.2, 2.0), (1.0, 4.4), (1.6, 4.8), (0.0, 4.8)], 10, closed=False)
    b.lathe("Stone", [(1.2, 4.6), (5.6, 5.6), (6.0, 6.2), (5.4, 6.3), (4.9, 5.85), (0.0, 5.85), (0.0, 4.6)], 12)
    b.lathe("Trim", [(5.3, 6.25), (6.05, 6.25), (6.05, 6.4), (5.3, 6.4)], 12)
    b.lathe("Water", [(0.0, 5.95), (5.0, 5.95), (5.0, 6.05), (0.0, 6.05)], 12, closed=False)
    b.lathe("Stone", [(0.0, 5.9), (0.9, 5.9), (0.7, 6.6), (0.65, 8.6), (1.0, 8.9), (0.0, 8.9)], 10, closed=False)
    b.lathe("Stone", [(0.7, 8.8), (2.9, 9.4), (3.1, 9.9), (2.7, 10.0), (2.4, 9.7), (0.0, 9.7), (0.0, 8.8)], 12)
    b.lathe("Trim", [(2.65, 9.95), (3.15, 9.95), (3.15, 10.1), (2.65, 10.1)], 12)
    # water falling from the two bowls as curtains
    for rim, top, bottom, n in ((6.0, 6.2, 1.1, 12), (3.1, 9.9, 6.1, 10)):
        for k in range(n):
            a0 = 2 * math.pi * (k + 0.15) / n
            a1 = 2 * math.pi * (k + 0.85) / n
            p0 = V((math.cos(a0) * rim, math.sin(a0) * rim, top))
            p1 = V((math.cos(a1) * rim, math.sin(a1) * rim, top))
            mid = (a0 + a1) / 2
            out = V((math.cos(mid) * 0.35, math.sin(mid) * 0.35, -1)).normalized()
            b.tongue("Spray", p0, p1, out, (top - bottom) * 1.02, 0.0)
    return b


def bench():
    b = F.Beast("HubBench", {"Wood": ("WoodPlanks", (150, 95, 52)), "Iron": IRON}, sheets=())
    for k in range(4):  # seat slats
        b.box("Wood", (0, 0.45 - k * 0.32, 1.55), (2.6, 0.13, 0.07))
    for k in range(3):  # back slats, leaning back
        z = 2.0 + k * 0.38
        b.box("Wood", (0, -0.62 - k * 0.07, z), (2.6, 0.06, 0.15))
    for x in (-2.25, 2.25):
        b.cone("Iron", [(x, 0.55, 0.0), (x, 0.5, 1.45)], [0.09, 0.08], 5)  # front leg
        b.cone("Iron", [(x, -0.6, 0.0), (x, -0.55, 1.45), (x, -0.7, 2.6), (x, -0.85, 3.0)], [0.09, 0.08, 0.07, 0.06], 5)  # back leg
        b.cone("Iron", [(x, 0.6, 1.45), (x, -0.6, 1.45)], [0.07, 0.07], 4)
        b.cone("Iron", [(x, 0.55, 1.5), (x, 0.6, 2.1), (x, 0.35, 2.25), (x, -0.5, 2.15)], [0.07, 0.07, 0.07, 0.06], 5)  # arm rest scroll
    return b


def flower_bed():
    b = F.Beast(
        "HubFlowerBed",
        {
            "Stone": ("Slate", (170, 160, 150)),
            "Soil": ("Ground", (80, 55, 40)),
            "Leaves": ("SmoothPlastic", (70, 160, 70)),
            "Pink": ("SmoothPlastic", (255, 120, 190)),
            "Yellow": ("SmoothPlastic", (255, 215, 60)),
            "Blue": ("SmoothPlastic", (90, 150, 255)),
        },
    )
    b.lathe("Stone", [(2.8, 0.0), (2.85, 0.75), (2.5, 0.8), (2.45, 0.2), (0.0, 0.2), (0.0, 0.0)], 10)
    b.lathe("Soil", [(0.0, 0.55), (2.47, 0.55), (2.47, 0.65), (0.0, 0.65)], 10, closed=False)
    rng = random.Random(5)
    for k in range(7):
        a = k / 7 * math.tau + rng.uniform(-0.2, 0.2)
        r = 1.4 if k else 0.0
        b.ball("Leaves", (math.cos(a) * r, math.sin(a) * r, 0.95), 0.72, 0.72, 0.42, 7, 4)
    colours = ["Pink", "Yellow", "Blue"]
    for k in range(18):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.3, 2.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        c = colours[k % 3]
        z = 1.45 + rng.uniform(0, 0.2)
        b.ball(c, (x, y, z), 0.28, 0.28, 0.08, 5, 2)  # a five-sided bloom
        b.ball("Yellow" if c != "Yellow" else "Pink", (x, y, z + 0.06), 0.09, 0.09, 0.06, 4, 2)
    return b


def tree(index):
    rng = random.Random(100 + index)
    leaf_dark = (60 + index * 6, 130 + index * 4, 55)
    b = F.Beast(
        f"HubTree{index}",
        {
            "Bark": ("SmoothPlastic", (105, 72, 48)),
            "Leaves": ("SmoothPlastic", (96, 175, 72)),
            "LeavesDark": ("SmoothPlastic", leaf_dark),
        },
    )
    h = rng.uniform(7.0, 9.0)
    lean = V((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0))
    trunk = [V((0, 0, 0)), V((0, 0, h * 0.4)) + lean * 0.4, V((0, 0, h)) + lean]
    b.tube("Bark", trunk, [0.9, 0.62, 0.42], 7)
    for r in range(4):  # root flares
        a = r / 4 * math.tau + 0.4
        b.cone("Bark", [(math.cos(a) * 0.5, math.sin(a) * 0.5, 0.6), (math.cos(a) * 1.3, math.sin(a) * 1.3, 0.0)], [0.35, 0.05], 5)
    tips = [trunk[-1]]
    for k in range(3):
        a = k / 3 * math.tau + rng.uniform(0, 1)
        start = trunk[1] + (trunk[2] - trunk[1]) * rng.uniform(0.3, 0.8)
        tip = start + V((math.cos(a) * 3.2, math.sin(a) * 3.2, rng.uniform(2.0, 3.2)))
        b.cone("Bark", [start, (start + tip) / 2 + V((0, 0, 0.4)), tip], [0.32, 0.22, 0.14], 5)
        tips.append(tip)
    for i, t in enumerate(tips):
        big = i == 0
        r = rng.uniform(3.2, 3.9) if big else rng.uniform(2.2, 2.8)
        b.ball("LeavesDark", t + V((0, 0, -0.3)), r * 1.05, r * 1.05, r * 0.8, 7, 4)
        b.ball("Leaves", t + V((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), r * 0.35)), r * 0.85, r * 0.85, r * 0.65, 7, 4)
    return b


BUILDERS = {"HubLamp": lamp, "HubFountain": fountain, "HubBench": bench, "HubFlowerBed": flower_bed}
for _i in range(1, 5):
    BUILDERS[f"HubTree{_i}"] = (lambda i: lambda: tree(i))(_i)

_only = globals().get("ONLY")
_export = globals().get("EXPORT", False)
for _name, _fn in BUILDERS.items():
    if _only and _name not in _only:
        continue
    _b = _fn()
    _b.finish()
    if _export:
        _b.export()
