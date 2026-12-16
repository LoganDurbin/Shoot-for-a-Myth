"""Faceted low-poly beasts in the Hydra's style (2026-12-16), replacing the free Creator
Store models: Gargoyle, Kelpie, CrystalGolem, Cyclops, Unicorn, Pegasus, Wyvern, Roc,
ElderDragon, Skywhale, Behemoth.

Run in Blender: set ONLY = ["Roc"] (or leave None for all) before exec'ing this file.
Each beast is built into collection SFAM_<Id>; EXPORT = True also writes <Id>.glb and
<Id>.json (part centres, Roblox material and colour) to faceted.EXPORTS.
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


# --- horses (Kelpie, Unicorn, Pegasus) -------------------------------------------------------
def horse(b, mane_out=(0, -0.2, 0.6), mane_len=0.6, tail_style="hair"):
    """A standing horse: torso, legs and hooves, neck, head, ears, mane and tail."""
    b.loft(
        "Body",
        [
            ((0, -1.4, 2.35), 0.5, 0.55, 2.4),
            ((0, -0.7, 2.3), 0.66, 0.72, 2.4),
            ((0, 0.3, 2.3), 0.64, 0.72, 2.4),
            ((0, 1.0, 2.45), 0.56, 0.64, 2.4),
            ((0, 1.35, 2.75), 0.44, 0.5, 2.4),
        ],
        8,
    )
    for sx in (-1, 1):
        F.leg(b, "Body", [(sx * 0.38, 0.95, 2.0), (sx * 0.4, 1.05, 1.05), (sx * 0.4, 0.95, 0.3)], [0.26, 0.16, 0.13], "Hooves")
        F.leg(b, "Body", [(sx * 0.42, -1.0, 2.15), (sx * 0.46, -1.3, 1.05), (sx * 0.42, -1.05, 0.3)], [0.34, 0.16, 0.13], "Hooves")
    neck = [V((0, 1.2, 2.6)), V((0, 1.55, 3.3)), V((0, 1.78, 3.9))]
    b.tube("Body", neck, [0.42, 0.33, 0.27])
    at, d, u, s = F.frame((0, 1.85, 4.05), (0, 0.6, -0.8))
    b.loft("Body", [(at(-0.15), 0.25, 0.3, 2.2), (at(0.35), 0.27, 0.3, 2.2), (at(0.95), 0.18, 0.2, 2.2), (at(1.12), 0.14, 0.15, 2.2)], 6, up=u)
    for r in (-1, 1):
        b.spike("Body", at(-0.05, 0.25, r * 0.15), (r * 0.15, -0.2, 1), 0.38, 0.08)
        b.cone("Eyes", [at(0.3, 0.12, r * 0.26), at(0.42, 0.11, r * 0.24)], [0.07, 0.0], 4)
        b.cone("Eyes", [at(1.05, -0.02, r * 0.1), at(1.13, -0.04, r * 0.08)], [0.04, 0.0], 3)  # nostrils
    # mane along the neck's top, tail behind
    rng = random.Random(len(b.name))
    for i in range(7):
        t = i / 6
        p = neck[0] + (at(-0.1) - neck[0]) * t + V((0, -0.2, 0.25))
        b.tongue("Mane", p + V((-0.12, 0.12, 0)), p + V((0.12, -0.12, 0)), V(mane_out) + V((0, -0.2 * t, 0)), mane_len * (1.1 - 0.4 * t), rng.uniform(-0.15, 0.15))
    if tail_style == "hair":
        for k in range(5):
            sway = (k - 2) * 0.12
            b.cone("Mane", [(sway * 0.3, -1.45, 2.55), (sway, -1.95, 1.9), (sway * 1.5, -2.05, 1.0)], [0.15, 0.12, 0.0], 4)
    return at, d, u, s


def kelpie():
    b = F.Beast(
        "Kelpie",
        {
            "Body": ("SmoothPlastic", (40, 128, 150)),
            "Hooves": ("SmoothPlastic", (24, 48, 64)),
            "Mane": ("SmoothPlastic", (40, 160, 95)),
            "Fins": ("SmoothPlastic", (90, 210, 220)),
            "Eyes": ("Neon", (120, 255, 240)),
        },
        sheets=("Mane", "Fins"),
    )
    horse(b, mane_out=(0, -0.35, 0.3), mane_len=0.9, tail_style="none")
    # a fish tail instead of a horse's, with a fluke
    tail = [V((0, -1.45, 2.4)), V((0, -2.1, 2.0)), V((0.3, -2.6, 1.3)), V((0.5, -2.9, 0.7))]
    b.tube("Body", tail, [0.4, 0.3, 0.2, 0.12])
    for r in (-1, 1):
        b.tongue("Fins", tail[-1] + V((0, 0.05, 0.05)), tail[-1] - V((0, 0.05, 0.05)), V((r * 1.0, -0.6, -0.3)), 0.9, 0.1 * r, flip=r < 0)
        # fins on the forelegs and along the back
        b.tongue("Fins", V((r * 0.45, 1.0, 1.5)), V((r * 0.45, 0.8, 1.3)), V((r * 0.6, -1, -0.2)), 0.6, 0.0, flip=r < 0)
    for k in range(4):
        p = V((0, -0.9 + k * 0.5, 3.0))
        b.tongue("Fins", p - V((0, 0.22, 0)), p + V((0, 0.22, 0)), V((0, -0.3, 1)), 0.5, 0.0)
    return b


def unicorn():
    b = F.Beast(
        "Unicorn",
        {
            "Body": ("SmoothPlastic", (240, 240, 250)),
            "Hooves": ("SmoothPlastic", (240, 195, 80)),
            "Mane": ("SmoothPlastic", (200, 140, 245)),
            "Horn": ("Neon", (255, 210, 110)),
            "Eyes": ("SmoothPlastic", (60, 40, 110)),
        },
        sheets=("Mane",),
    )
    at, d, u, s = horse(b, mane_out=(0, -0.25, 0.55), mane_len=0.75)
    base = at(0.15, 0.28)
    tip = base + (u * 0.85 + d * 0.55).normalized() * 1.25
    b.cone("Horn", [base, base + (tip - base) * 0.5, tip], [0.13, 0.08, 0.0], 5)
    return b


def pegasus():
    b = F.Beast(
        "Pegasus",
        {
            "Body": ("SmoothPlastic", (250, 245, 235)),
            "Hooves": ("SmoothPlastic", (200, 170, 120)),
            "Mane": ("SmoothPlastic", (130, 200, 255)),
            "Wings": ("SmoothPlastic", (255, 255, 255)),
            "WingTips": ("SmoothPlastic", (160, 215, 255)),
            "Eyes": ("SmoothPlastic", (40, 60, 110)),
        },
        sheets=("Mane", "Wings", "WingTips"),
    )
    horse(b, mane_len=0.7)
    for sx in (-1, 1):
        F.feather_wing(b, sx, (sx * 0.45, 0.5, 2.9), "Wings", "WingTips", span=3.2, rise=2.0, drop=1.5)
    return b


# --- winged reptiles ---------------------------------------------------------------------------
def dragon_head(b, base, d, scale, horn_part, eye_part, fire_part=None, teeth_part=None):
    at, d, u, s = F.frame(base, d)
    k = scale
    b.loft("Body", [(at(-0.15 * k), 0.44 * k, 0.42 * k, 2.2), (at(0.35 * k, 0.06 * k), 0.5 * k, 0.46 * k, 2.2), (at(0.85 * k), 0.36 * k, 0.3 * k, 2.2), (at(1.35 * k, -0.06 * k), 0.27 * k, 0.19 * k, 2.2)], 6, up=u)
    b.loft("Body", [(at(0.25 * k, -0.32 * k), 0.34 * k, 0.14 * k, 2.0), (at(0.8 * k, -0.5 * k), 0.27 * k, 0.11 * k, 2.0), (at(1.25 * k, -0.62 * k), 0.2 * k, 0.08 * k, 2.0)], 6, up=u)
    for r in (-1, 1):
        b.cone(eye_part, [at(0.62 * k, 0.2 * k, r * 0.36 * k), at(0.85 * k, 0.17 * k, r * 0.31 * k)], [0.09 * k, 0.0], 4)
        p0 = at(0.15 * k, 0.32 * k, r * 0.26 * k)
        b.cone(horn_part, [p0, p0 - d * 0.45 * k + u * 0.55 * k + s * r * 0.15 * k, p0 - d * 1.05 * k + u * 0.75 * k + s * r * 0.3 * k], [0.14 * k, 0.08 * k, 0.0], 5)
        b.cone(horn_part, [at(0.1 * k, -0.05 * k, r * 0.42 * k), at(-0.4 * k, 0.05 * k, r * 0.75 * k)], [0.1 * k, 0.0], 4)
        if teeth_part:
            for f in (0.55, 0.85, 1.1):
                b.cone(teeth_part, [at(f * k, -0.22 * k, r * 0.2 * k), at(f * k, -0.4 * k, r * 0.2 * k)], [0.05 * k, 0.0], 3)
    if fire_part:
        b.cone(fire_part, [at(0.45 * k, -0.3 * k), at(1.15 * k, -0.4 * k), at(1.75 * k, -0.62 * k)], [0.17 * k, 0.22 * k, 0.0], 5)
    return at


def elder_dragon():
    b = F.Beast(
        "ElderDragon",
        {
            "Body": ("Slate", (150, 32, 34)),
            "Belly": ("Slate", (230, 175, 70)),
            "Horns": ("Slate", (230, 215, 180)),
            "Wings": ("Slate", (110, 24, 30)),
            "Eyes": ("Neon", (255, 170, 40)),
        },
        sheets=("Wings",),
    )
    b.loft("Body", [((0, -2.1, 2.6), 0.85, 0.75, 2.4), ((0, -1.0, 2.85), 1.25, 1.05, 2.4), ((0, 0.2, 3.05), 1.35, 1.15, 2.4), ((0, 1.1, 3.35), 1.15, 1.0, 2.4), ((0, 1.65, 3.85), 0.85, 0.75, 2.4)], 8)
    for sx in (-1, 1):
        F.leg(b, "Body", [(sx * 1.0, 0.95, 2.7), (sx * 1.3, 1.35, 1.45), (sx * 1.22, 1.45, 0.45)], [0.62, 0.42, 0.32], "Body", "paw", "Horns", 1.3)
        F.leg(b, "Body", [(sx * 1.1, -1.3, 2.7), (sx * 1.45, -0.7, 1.55), (sx * 1.38, -1.35, 0.75), (sx * 1.32, -1.05, 0.35)], [0.72, 0.5, 0.36, 0.3], "Body", "paw", "Horns", 1.3)
        F.bat_wing(b, sx, (sx * 1.0, 0.1, 3.9), (sx * 2.7, -0.6, 5.6), (sx * 4.0, -0.5, 6.6), [(sx * 5.8, -0.8, 5.5), (sx * 6.0, -0.95, 3.5), (sx * 4.7, -1.0, 2.1), (sx * 3.0, -0.9, 2.0)], (sx * 1.05, -1.7, 3.0), "Horns", "Wings")
    for k in range(5):
        b.box("Belly", (0, 2.0 + k * 0.08, 2.4 + k * 0.4), (0.62 - k * 0.06, 0.12, 0.16))
    neck = [V((0, 1.5, 3.9)), V((0, 2.1, 4.8)), V((0, 2.25, 5.7))]
    b.tube("Body", neck, [0.62, 0.52, 0.44])
    for a, c in zip(neck, neck[1:]):
        m = (a + c) / 2
        b.spike("Horns", m + V((0, -0.35, 0.4)), (0, -0.6, 0.8), 0.5, 0.13)
    dragon_head(b, (0, 2.45, 5.95), (0, 1, -0.15), 1.3, "Horns", "Eyes", teeth_part="Horns")
    tail = [(0, -2.0, 2.6), (0, -3.0, 2.0), (0.6, -4.0, 1.25), (1.6, -4.7, 0.65), (2.8, -4.85, 0.38), (3.7, -4.45, 0.3)]
    radii = [0.72, 0.58, 0.45, 0.32, 0.2, 0.06]
    b.tube("Body", tail, radii)
    for i in range(1, len(tail) - 1):
        b.spike("Horns", V(tail[i]) + V((0, 0, radii[i] * 0.85)), (0, 0, 1), 0.9 * radii[i] + 0.25, 0.16 * radii[i] + 0.08)
    for k in range(6):
        b.spike("Horns", (0, 1.0 - k * 0.6, 4.15 - k * 0.12), (0, -0.35, 1), 0.55 - k * 0.04, 0.17)
    return b


def wyvern():
    b = F.Beast(
        "Wyvern",
        {
            "Body": ("SmoothPlastic", (46, 140, 78)),
            "Belly": ("SmoothPlastic", (220, 205, 110)),
            "Horns": ("SmoothPlastic", (235, 225, 190)),
            "Wings": ("SmoothPlastic", (30, 100, 110)),
            "Eyes": ("Neon", (255, 230, 60)),
        },
        sheets=("Wings",),
    )
    # upright on two legs, leaning forward; the wings are its arms
    b.loft("Body", [((0, -1.0, 2.2), 0.6, 0.55, 2.4), ((0, -0.3, 2.5), 0.85, 0.8, 2.4), ((0, 0.5, 3.0), 0.75, 0.75, 2.4), ((0, 0.9, 3.6), 0.5, 0.5, 2.4)], 8)
    for k in range(4):
        b.box("Belly", (0, 0.95 + k * 0.05, 2.5 + k * 0.33), (0.4 - k * 0.04, 0.1, 0.13))
    for sx in (-1, 1):
        F.leg(b, "Body", [(sx * 0.55, -0.4, 2.3), (sx * 0.75, 0.3, 1.4), (sx * 0.65, -0.3, 0.7), (sx * 0.6, 0.0, 0.3)], [0.48, 0.32, 0.22, 0.2], "Body", "paw", "Horns", 1.0)
        F.bat_wing(b, sx, (sx * 0.55, 0.5, 3.5), (sx * 2.0, 0.2, 4.8), (sx * 3.1, -0.1, 5.4), [(sx * 4.6, -0.4, 4.3), (sx * 4.7, -0.5, 2.7), (sx * 3.4, -0.5, 1.4)], (sx * 0.6, -0.6, 2.3), "Horns", "Wings")
    neck = [V((0, 0.9, 3.7)), V((0, 1.4, 4.4)), V((0, 1.55, 5.0))]
    b.tube("Body", neck, [0.42, 0.34, 0.3])
    dragon_head(b, (0, 1.7, 5.2), (0, 1, -0.1), 0.85, "Horns", "Eyes")
    tail = [V((0, -1.0, 2.2)), V((0, -2.0, 1.4)), V((-0.6, -2.9, 0.7)), V((-1.5, -3.3, 0.35)), V((-2.3, -3.2, 0.3))]
    b.tube("Body", tail, [0.5, 0.36, 0.24, 0.14, 0.06])
    tip = tail[-1]
    b.sheet("Wings", [tip + V((0, 0, 0.1)), tip + V((-0.6, 0.5, 0.15)), tip + V((-0.9, -0.1, 0.1)), tip + V((-0.4, -0.5, 0.12))], [(0, 1, 2), (0, 2, 3)])  # tail barb
    for k in range(5):
        b.spike("Horns", (0, 0.7 - k * 0.45, 3.65 - k * 0.3), (0, -0.4, 1), 0.35, 0.11)
    return b


def gargoyle():
    b = F.Beast(
        "Gargoyle",
        {
            "Body": ("Slate", (128, 126, 136)),
            "Horns": ("Slate", (88, 86, 98)),
            "Wings": ("Slate", (96, 94, 108)),
            "Eyes": ("Neon", (255, 140, 40)),
        },
        sheets=("Wings",),
    )
    # crouched on its haunches, knuckles on the ground, wings half open
    b.loft("Body", [((0, -0.4, 1.3), 0.7, 0.6, 2.4), ((0, -0.1, 2.0), 0.85, 0.65, 2.4), ((0, 0.25, 2.7), 0.95, 0.7, 2.4), ((0, 0.45, 3.1), 0.6, 0.5, 2.4)], 8)
    for sx in (-1, 1):
        F.leg(b, "Body", [(sx * 0.6, -0.2, 1.3), (sx * 0.85, 0.65, 1.15), (sx * 0.72, 0.15, 0.3)], [0.42, 0.28, 0.2], "Body", "paw", "Horns", 0.9)
        F.leg(b, "Body", [(sx * 0.8, 0.35, 2.75), (sx * 1.05, 0.75, 1.8), (sx * 0.7, 1.0, 0.35)], [0.3, 0.22, 0.17], "Body", "paw", "Horns", 0.8)
        F.bat_wing(b, sx, (sx * 0.5, -0.1, 2.8), (sx * 1.6, -0.6, 3.9), (sx * 2.3, -0.8, 4.5), [(sx * 3.4, -1.0, 3.6), (sx * 3.3, -1.1, 2.3), (sx * 2.2, -1.0, 1.3)], (sx * 0.55, -0.5, 1.6), "Horns", "Wings")
    at, d, u, s = F.frame((0, 0.75, 3.3), (0, 1, -0.2))
    b.loft("Body", [(at(-0.2), 0.42, 0.42, 2.2), (at(0.25), 0.45, 0.42, 2.2), (at(0.6, -0.08), 0.3, 0.26, 2.2), (at(0.82, -0.12), 0.22, 0.18, 2.2)], 6, up=u)
    for r in (-1, 1):
        b.cone("Eyes", [at(0.38, 0.14, r * 0.27), at(0.55, 0.12, r * 0.22)], [0.08, 0.0], 4)
        p0 = at(0.0, 0.35, r * 0.25)
        b.cone("Horns", [p0, p0 + u * 0.5 + s * r * 0.25 - d * 0.1, p0 + u * 0.75 + s * r * 0.15 - d * 0.45], [0.12, 0.07, 0.0], 5)
        b.cone("Horns", [at(0.0, 0.05, r * 0.4), at(-0.2, 0.3, r * 0.8)], [0.1, 0.0], 4)  # pointed ears
        b.cone("Horns", [at(0.75, -0.2, r * 0.13), at(0.78, -0.42, r * 0.14)], [0.05, 0.0], 3)  # fangs
    tail = [(0, -0.6, 1.1), (0, -1.3, 0.5), (0.6, -1.8, 0.25), (1.3, -1.7, 0.2)]
    b.tube("Body", tail, [0.28, 0.2, 0.12, 0.05])
    b.spike("Horns", (1.3, -1.7, 0.2), (1, 0.3, 0.1), 0.35, 0.12)
    return b


# --- birds and whales --------------------------------------------------------------------------
def roc():
    b = F.Beast(
        "Roc",
        {
            "Body": ("SmoothPlastic", (122, 78, 44)),
            "Head": ("SmoothPlastic", (245, 240, 230)),
            "Beak": ("SmoothPlastic", (250, 190, 40)),
            "Wings": ("SmoothPlastic", (104, 66, 38)),
            "WingTips": ("SmoothPlastic", (60, 38, 24)),
            "Eyes": ("SmoothPlastic", (30, 20, 15)),
        },
        sheets=("Wings", "WingTips"),
    )
    b.loft("Body", [((0, -1.1, 1.6), 0.4, 0.4, 2.2), ((0, -0.5, 2.1), 0.85, 0.8, 2.2), ((0, 0.25, 2.8), 0.9, 0.85, 2.2), ((0, 0.55, 3.5), 0.6, 0.6, 2.2)], 8)
    b.loft("Head", [((0, 0.55, 3.5), 0.6, 0.6, 2.2), ((0, 0.7, 4.0), 0.5, 0.5, 2.2), ((0, 0.8, 4.45), 0.45, 0.45, 2.2), ((0, 0.9, 4.75), 0.2, 0.2, 2.2)], 8)
    at, d, u, s = F.frame((0, 1.1, 4.4), (0, 1, -0.35))
    b.loft("Beak", [(at(0.0), 0.2, 0.24, 2.0), (at(0.35), 0.15, 0.2, 2.0), (at(0.62, -0.08), 0.07, 0.1, 2.0)], 6, up=u)
    b.cone("Beak", [at(0.6, -0.08), at(0.72, -0.25), at(0.66, -0.38)], [0.08, 0.05, 0.0], 4)
    for r in (-1, 1):
        b.cone("Eyes", [at(-0.05, 0.16, r * 0.32), at(0.05, 0.15, r * 0.3)], [0.08, 0.0], 4)
        F.feather_wing(b, r, (r * 0.7, 0.1, 3.2), "Wings", "WingTips", span=3.6, rise=1.8, drop=1.8, count=9)
        # legs and talons
        b.tube("Beak", [(r * 0.35, 0.0, 1.5), (r * 0.38, 0.15, 0.8), (r * 0.38, 0.2, 0.2)], [0.16, 0.11, 0.1])
        for k, a in enumerate((-0.45, 0.0, 0.45)):
            p = V((r * 0.38, 0.2, 0.12))
            dirv = V((math.sin(a), math.cos(a), 0))
            b.cone("WingTips", [p, p + dirv * 0.35, p + dirv * 0.55 - V((0, 0, 0.12))], [0.07, 0.05, 0.0], 4)
        b.cone("WingTips", [(r * 0.38, 0.15, 0.12), (r * 0.38, -0.25, 0.08), (r * 0.38, -0.38, 0.0)], [0.07, 0.04, 0.0], 4)
    for k in range(5):  # tail fan
        a = math.radians(-30 + k * 15)
        p0 = V((math.sin(a) * 0.2, -1.1, 1.6))
        b.tongue("Wings", p0 - V((0.15, 0, 0)), p0 + V((0.15, 0, 0)), V((math.sin(a), -1, -0.4)), 1.2, 0.0)
    return b


def skywhale():
    b = F.Beast(
        "Skywhale",
        {
            "Body": ("SmoothPlastic", (100, 160, 220)),
            "Belly": ("SmoothPlastic", (235, 242, 250)),
            "Fins": ("SmoothPlastic", (70, 120, 190)),
            "Cloud": ("SmoothPlastic", (250, 250, 255)),
            "Glow": ("Neon", (130, 235, 255)),
            "Eyes": ("SmoothPlastic", (20, 30, 60)),
        },
        sheets=("Fins",),
    )
    z = 2.6  # floats over a puff of cloud
    body = [((0, 2.8, z), 0.5, 0.45, 2.2), ((0, 2.2, z + 0.1), 1.05, 1.0, 2.2), ((0, 1.0, z + 0.15), 1.3, 1.2, 2.2), ((0, -0.6, z + 0.1), 1.15, 1.05, 2.2), ((0, -2.0, z + 0.2), 0.65, 0.6, 2.2), ((0, -3.1, z + 0.45), 0.25, 0.25, 2.2)]
    b.loft("Body", body, 10)
    b.loft("Belly", [((0, 2.5, z - 0.5), 0.6, 0.25, 2.0), ((0, 1.0, z - 0.85), 0.95, 0.4, 2.0), ((0, -0.8, z - 0.7), 0.75, 0.35, 2.0), ((0, -2.1, z - 0.25), 0.35, 0.2, 2.0)], 8)
    for r in (-1, 1):
        b.cone("Eyes", [(r * 0.98, 2.0, z + 0.05), (r * 1.06, 2.15, z + 0.05)], [0.13, 0.0], 5)
        # pectoral fins spread like wings
        root = V((r * 1.0, 0.9, z - 0.1))
        b.sheet("Fins", [root, root + V((0, 0.7, 0.1)), root + V((r * 2.6, -0.3, 0.9)), root + V((r * 2.3, -1.0, 0.6)), root + V((0, -0.8, 0))], [(0, 1, 2), (0, 2, 3), (0, 3, 4)], flip=r < 0)
        # tail fluke
        t = V((0, -3.2, z + 0.5))
        b.sheet("Fins", [t, t + V((r * 1.5, -0.6, 0.25)), t + V((r * 1.2, -0.15, 0.1)), t + V((r * 0.3, 0.2, 0.0))], [(0, 1, 2), (0, 2, 3)], flip=r > 0)
        # glowing spots along the flank
        for k in range(4):
            y = 1.4 - k * 0.9
            b.cone("Glow", [(r * (1.18 - k * 0.12), y, z + 0.5), (r * (1.24 - k * 0.12), y, z + 0.55)], [0.12, 0.0], 5)
    b.tongue("Fins", V((0, -1.0, z + 1.1)), V((0, -1.5, z + 0.95)), V((0, -0.5, 1)), 0.7, -0.2)
    b.loft("Body", [((0, 0.8, z + 1.22), 0.08, 0.08, 2.0), ((0, 0.8, z + 1.5), 0.14, 0.14, 2.0)], 6)  # blowhole
    rng = random.Random(9)
    for k in range(6):  # cloud underneath, touching the ground
        a = k / 6 * math.tau
        b.ball("Cloud", (math.cos(a) * 1.0, math.sin(a) * 1.3, 0.55 + rng.uniform(0, 0.2)), 0.75, 0.75, 0.55, 8, 4)
    b.ball("Cloud", (0, 0, 0.95), 1.0, 1.2, 0.8, 8, 4)
    return b


# --- giants ------------------------------------------------------------------------------------
def cyclops():
    b = F.Beast(
        "Cyclops",
        {
            "Body": ("SmoothPlastic", (205, 150, 110)),
            "Cloth": ("SmoothPlastic", (110, 70, 40)),
            "Club": ("WoodPlanks", (120, 80, 45)),
            "EyeWhite": ("SmoothPlastic", (250, 250, 245)),
            "Pupil": ("SmoothPlastic", (40, 90, 150)),
            "Horn": ("SmoothPlastic", (225, 210, 170)),
        },
    )
    b.loft("Body", [((0, 0, 2.2), 0.75, 0.55, 2.4), ((0, 0.1, 2.9), 1.0, 0.75, 2.4), ((0, 0.05, 3.7), 1.1, 0.7, 2.4), ((0, 0.0, 4.1), 0.7, 0.5, 2.4)], 8)
    b.loft("Cloth", [((0, 0, 1.75), 0.78, 0.58, 2.2), ((0, 0, 2.35), 0.82, 0.62, 2.2)], 8)
    for r in (-1, 1):
        b.tube("Body", [(r * 0.42, 0, 1.9), (r * 0.48, 0.1, 1.0), (r * 0.48, 0.0, 0.25)], [0.36, 0.3, 0.26])
        b.box("Body", (r * 0.48, 0.15, 0.12), (0.28, 0.38, 0.12))
        b.tube("Body", [(r * 1.0, 0, 3.85), (r * 1.35, 0.1, 3.0), (r * 1.45, 0.35, 2.15)], [0.32, 0.26, 0.24])
        b.ball("Body", (r * 1.45, 0.4, 1.9), 0.3, 0.3, 0.3, 6, 4)
    # the club, held in the right hand and resting on the ground
    b.cone("Club", [(1.45, 0.45, 2.3), (1.6, 0.9, 1.0), (1.7, 1.1, 0.3)], [0.13, 0.28, 0.32], 6)
    for k in range(4):
        b.spike("Horn", (1.6 + 0.3 * math.cos(k * 1.6), 0.95 + 0.3 * math.sin(k * 1.6), 0.8 + k * 0.12), (math.cos(k * 1.6), math.sin(k * 1.6), 0.2), 0.25, 0.07)
    at, d, u, s = F.frame((0, 0.05, 4.35), (0, 1, 0))
    b.loft("Body", [(V((0, 0.0, 4.1)), 0.55, 0.5, 2.2), (V((0, 0.05, 4.6)), 0.62, 0.55, 2.2), (V((0, 0.0, 5.15)), 0.52, 0.48, 2.2), (V((0, -0.05, 5.45)), 0.2, 0.2, 2.2)], 8)
    b.ball("EyeWhite", (0, 0.48, 4.85), 0.3, 0.12, 0.27, 8, 4)
    b.ball("Pupil", (0, 0.58, 4.85), 0.14, 0.05, 0.14, 6, 3)
    b.spike("Horn", (0, 0.2, 5.35), (0, 0.4, 1), 0.55, 0.13)
    for r in (-1, 1):
        b.cone("Body", [(r * 0.55, 0.0, 4.75), (r * 0.78, -0.05, 4.85)], [0.12, 0.0], 4)  # ears
        b.cone("Horn", [(r * 0.2, 0.5, 4.4), (r * 0.22, 0.56, 4.62)], [0.05, 0.0], 3)  # tusks
    return b


def crystal_golem():
    b = F.Beast(
        "CrystalGolem",
        {
            "Body": ("Slate", (88, 82, 112)),
            "Crystal": ("Neon", (190, 110, 255)),
            "CrystalPale": ("SmoothPlastic", (225, 190, 255)),
            "Eyes": ("Neon", (255, 120, 230)),
        },
    )
    b.loft("Body", [((0, 0, 1.9), 0.85, 0.6, 3.0), ((0, 0.05, 2.7), 1.25, 0.8, 3.0), ((0, 0.05, 3.5), 1.35, 0.85, 3.0), ((0, 0, 3.95), 0.9, 0.6, 3.0)], 6)
    b.loft("Body", [((0, 0.25, 3.9), 0.5, 0.45, 3.0), ((0, 0.35, 4.4), 0.48, 0.42, 3.0), ((0, 0.3, 4.65), 0.3, 0.3, 3.0)], 6)
    for r in (-1, 1):
        b.cone("Eyes", [(r * 0.2, 0.68, 4.35), (r * 0.2, 0.8, 4.33)], [0.08, 0.0], 4)
        b.tube("Body", [(r * 0.5, 0, 1.9), (r * 0.6, 0.1, 1.0), (r * 0.6, 0, 0.3)], [0.42, 0.36, 0.33], 6)
        b.box("Body", (r * 0.6, 0.12, 0.15), (0.38, 0.45, 0.15))
        b.tube("Body", [(r * 1.3, 0, 3.6), (r * 1.7, 0.2, 2.6), (r * 1.75, 0.45, 1.5)], [0.45, 0.4, 0.38], 6)
        b.loft("Body", [((r * 1.75, 0.5, 1.45), 0.5, 0.5, 3.0), ((r * 1.75, 0.55, 0.9), 0.55, 0.52, 3.0), ((r * 1.75, 0.55, 0.45), 0.35, 0.35, 3.0)], 6)  # big fists
        # crystal clusters on the shoulders and fists
        for k, (dx, dy, l) in enumerate(((0.0, 0.0, 1.3), (0.35, -0.2, 0.9), (-0.3, 0.15, 0.8))):
            part = "Crystal" if k == 0 else "CrystalPale"
            b.crystal(part, (r * (1.3 + dx), dy, 3.95), (r * (0.3 + dx), dy * 2, 1), l, 0.22 if k == 0 else 0.15)
        b.crystal("Crystal", (r * 2.05, 0.5, 1.1), (r * 1, 0.2, 0.3), 0.6, 0.14)
    for k, (x, y, z, l) in enumerate(((0.0, -0.6, 3.6, 1.2), (0.45, -0.65, 3.1, 0.9), (-0.5, -0.6, 3.0, 0.85), (0.2, -0.7, 2.5, 0.7))):
        b.crystal("Crystal" if k % 2 == 0 else "CrystalPale", (x, y, z), (x * 0.4, -1, 0.7), l, 0.2)
    return b


def behemoth():
    b = F.Beast(
        "Behemoth",
        {
            "Body": ("SmoothPlastic", (92, 62, 42)),
            "Plates": ("Slate", (110, 108, 118)),
            "Tusks": ("SmoothPlastic", (240, 232, 210)),
            "Feet": ("Slate", (60, 52, 50)),
            "Eyes": ("Neon", (255, 70, 40)),
        },
    )
    b.loft("Body", [((0, -2.0, 3.0), 1.0, 1.0, 2.4), ((0, -1.0, 3.5), 1.6, 1.55, 2.4), ((0, 0.4, 3.8), 1.7, 1.75, 2.4), ((0, 1.5, 3.9), 1.4, 1.5, 2.4), ((0, 2.1, 3.7), 0.95, 1.0, 2.4)], 8)
    for sx in (-1, 1):
        for y in (1.2, -1.3):
            b.tube("Body", [(sx * 1.05, y, 2.9), (sx * 1.1, y + 0.1, 1.5), (sx * 1.1, y, 0.45)], [0.72, 0.6, 0.58], 7)
            b.loft("Feet", [((sx * 1.1, y + 0.05, 0.0), 0.68, 0.68, 2.0), ((sx * 1.1, y + 0.05, 0.45), 0.62, 0.62, 2.0)], 7)
    # armour plates down the back
    for k in range(6):
        y = 1.6 - k * 0.7
        z = 5.45 - abs(k - 2) * 0.12
        b.loft("Plates", [((0, y - 0.3, z - 0.1), 0.9 - k * 0.06, 0.15, 2.0), ((0, y, z + 0.05), 1.0 - k * 0.06, 0.2, 2.0), ((0, y + 0.3, z - 0.1), 0.9 - k * 0.06, 0.15, 2.0)], 6)
        b.spike("Plates", (0, y, z + 0.15), (0, -0.4, 1), 0.7 - k * 0.05, 0.22)
    # head, trunk and tusks
    b.loft("Body", [((0, 2.0, 3.8), 0.95, 1.0, 2.2), ((0, 2.7, 4.0), 1.0, 1.05, 2.2), ((0, 3.25, 3.85), 0.75, 0.85, 2.2)], 8)
    b.tube("Body", [(0, 3.4, 3.6), (0, 3.7, 2.7), (0, 3.75, 1.6), (0, 3.95, 0.9), (0, 4.25, 0.75)], [0.42, 0.34, 0.26, 0.2, 0.15], 6)
    for r in (-1, 1):
        b.cone("Eyes", [(r * 0.72, 3.0, 4.2), (r * 0.8, 3.12, 4.2)], [0.1, 0.0], 4)
        b.cone("Tusks", [(r * 0.5, 3.3, 3.2), (r * 0.85, 3.9, 2.3), (r * 1.1, 4.6, 2.1), (r * 1.0, 5.0, 2.7)], [0.2, 0.17, 0.11, 0.0], 6)
        b.sheet("Body", [(r * 0.9, 2.4, 4.5), (r * 1.9, 2.1, 4.3), (r * 2.0, 2.0, 3.0), (r * 1.0, 2.3, 3.2)], [(0, 1, 2, 3)], flip=r < 0)  # ears
    b.tube("Body", [(0, -2.2, 3.3), (0, -2.6, 2.6), (0, -2.65, 1.9)], [0.18, 0.12, 0.08], 5)
    return b


BUILDERS = {
    "Gargoyle": gargoyle,
    "Kelpie": kelpie,
    "CrystalGolem": crystal_golem,
    "Cyclops": cyclops,
    "Unicorn": unicorn,
    "Pegasus": pegasus,
    "Wyvern": wyvern,
    "Roc": roc,
    "ElderDragon": elder_dragon,
    "Skywhale": skywhale,
    "Behemoth": behemoth,
}

_only = globals().get("ONLY")
_export = globals().get("EXPORT", False)
for _name, _fn in BUILDERS.items():
    if _only and _name not in _only:
        continue
    _b = _fn()
    _b.finish()
    if _export:
        _b.export()
