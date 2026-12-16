"""Easter-egg fans for the court arena: original, generic characters seated in the stands.

Each sits in an empty crowd seat: the same seated pose and scale as the crowd in
arena_kit.py (hips on the bench top at the origin, facing +X, head top about 2.6 above
the bench). They are generic archetypes, not any existing character.

Objects (one per Roblox colour/material), laid out along X in Blender:
- Wizard (x 0): WizardRobe, WizardSkin, WizardBeard, WizardHat, WizardStaff, WizardOrb.
- Knight (x 5): KnightArmour, KnightVisor, KnightPlume.
- Pirate (x 10): PirateShirt, PiratePants, PirateSkin, PirateHat (hat, eyepatch, beard).
- Robot (x 15): RobotBody, RobotEyes.
- Ghost (x 20): GhostSheet, GhostEyes.
- Alien (x 25): AlienSkin, AlienEyes, AlienShirt.
"""

import importlib
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import bpy  # noqa: E402

coll = C.fresh_collection("SFAM_ArenaEggs")
MAT = C.flat_material("SFAM_EggPreview", (0.7, 0.7, 0.7))


def build(builder, name, at_x, smooth=False):
    obj = builder.build(coll, name, mat=MAT, smooth=smooth)
    C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


def ball(b, centre, rx, ry=None, rz=None, sides=8, rings=5):
    """An ellipsoid as a loft along Z."""
    ry = rx if ry is None else ry
    rz = rx if rz is None else rz
    cx, cy, cz = centre
    secs = []
    for k in range(rings + 1):
        a = -math.pi / 2 + math.pi * k / rings
        s = max(math.cos(a), 0.04)
        secs.append(((cx, cy, cz + rz * math.sin(a)), ry * s, rx * s, 2.0))
    b.add(*C.loft(secs, sides=sides, up_hint=(1, 0, 0)))


def legs(b, s=1.0, r=0.17):
    for side in (-1, 1):
        y = side * 0.19
        b.add(*C.cone_along([(-0.05, y, 0.12), (0.95, y, 0.14), (1.02, y, -1.3)], [r * s, r * 0.95 * s, r * 0.8 * s], sides=5))


def torso(b, w=0.36, top=1.6, flare=1.0):
    secs = [((0, 0, 0.0), w * flare, 0.22 * flare, 2.6), ((0, 0, 0.8), w * 0.95, 0.21, 2.6),
            ((0, 0, 1.42), w * 1.15, 0.22, 3.0), ((0, 0, top), w * 0.55, 0.14, 2.0)]
    b.add(*C.loft(secs, sides=8, up_hint=(1, 0, 0)))


def arm(b, side, elbow, hand, r=0.13, sides=5):
    sh = (0.0, side * 0.44, 1.36)
    el = (sh[0] + elbow[0], sh[1] + side * elbow[1], sh[2] + elbow[2])
    ha = (sh[0] + hand[0], sh[1] + side * hand[1], sh[2] + hand[2])
    b.add(*C.cone_along([sh, el, ha], [r, r * 0.92, r * 0.85], sides=sides))
    return ha


UP = ((0.08, 0.14, 0.62), (0.14, 0.2, 1.38))
DOWN = ((0.25, 0.04, -0.65), (0.7, -0.1, -1.05))
WAVE = ((0.15, 0.2, 0.45), (0.05, 0.42, 1.1))
HEAD_Z = 2.05

# --- Wizard -----------------------------------------------------------------------
robe, skin, beard, hat, staff, orb = (C.Builder() for _ in range(6))
legs(robe, r=0.22)
torso(robe, w=0.4, flare=1.25)
hand_l = arm(robe, 1, *UP, r=0.17)
hand_r = arm(robe, -1, *DOWN, r=0.17)
ball(skin, (0, 0, HEAD_Z), 0.4, sides=8)
for h in (hand_l, hand_r):
    ball(skin, h, 0.12, sides=6, rings=3)
beard.add(*C.loft([((0.3, 0, 1.95), 0.3, 0.12, 2.0), ((0.36, 0, 1.6), 0.26, 0.12, 2.0), ((0.34, 0, 1.15), 0.12, 0.08, 2.0),
                   ((0.3, 0, 0.95), 0.02, 0.02, 2.0)], sides=6, up_hint=(1, 0, 0)))
hat.add(*C.loft([((0, 0, 2.32), 0.75, 0.75, 2.0), ((0, 0, 2.38), 0.75, 0.75, 2.0)], sides=12, up_hint=(1, 0, 0)))  # brim
hat.add(*C.cone_along([(0, 0, 2.36), (-0.05, 0, 2.9), (-0.25, 0, 3.4), (-0.55, 0, 3.6)], [0.42, 0.3, 0.16, 0.0], sides=8))
top = (hand_l[0], hand_l[1], hand_l[2])
staff.add(*C.cone_along([(top[0], top[1], top[2] - 2.2), (top[0], top[1], top[2] + 0.5)], [0.06, 0.06], sides=5))
ball(orb, (top[0], top[1], top[2] + 0.7), 0.2, sides=6, rings=4)
for b, n in ((robe, "WizardRobe"), (skin, "WizardSkin"), (beard, "WizardBeard"), (hat, "WizardHat"), (staff, "WizardStaff"), (orb, "WizardOrb")):
    build(b, n, 0.0)

# --- Knight -----------------------------------------------------------------------
armour, visor, plume = C.Builder(), C.Builder(), C.Builder()
legs(armour, r=0.2)
torso(armour, w=0.42)
for side in (1, -1):
    arm(armour, side, *UP, r=0.15)
    ball(armour, (0, side * 0.5, 1.45), 0.24, sides=6, rings=3)  # pauldrons
armour.add(*C.loft([((0, 0, 1.6), 0.36, 0.38, 3.0), ((0, 0, 2.5), 0.42, 0.44, 3.0), ((0, 0, 2.62), 0.3, 0.32, 3.0)],
                   sides=10, up_hint=(1, 0, 0)))  # helm
visor.add(*C.box((0.43, 0, 2.15), (0.04, 0.3, 0.05)))
visor.add(*C.box((0.43, 0, 2.0), (0.04, 0.04, 0.18)))
plume.add(*C.cone_along([(0, 0, 2.6), (-0.15, 0, 3.05), (-0.6, 0, 3.15), (-0.95, 0, 2.75)], [0.12, 0.2, 0.15, 0.0], sides=6))
for b, n in ((armour, "KnightArmour"), (visor, "KnightVisor"), (plume, "KnightPlume")):
    build(b, n, 5.0)

# --- Pirate -----------------------------------------------------------------------
shirt, pants, pskin, phat = C.Builder(), C.Builder(), C.Builder(), C.Builder()
legs(pants)
torso(shirt)
hl = arm(shirt, 1, *WAVE)
hr = arm(shirt, -1, *DOWN)
ball(pskin, (0, 0, HEAD_Z), 0.4, sides=8)
for h in (hl, hr):
    ball(pskin, h, 0.12, sides=6, rings=3)
phat.add(*C.loft([((0, 0, 2.3), 0.72, 0.72, 2.0), ((0, 0, 2.55), 0.66, 0.66, 2.0), ((0, 0, 2.62), 0.2, 0.2, 2.0)],
                 sides=3, up_hint=(1, 0, 0)))  # tricorn
phat.add(*C.loft([((0, 0, 2.28), 0.43, 0.43, 2.0), ((0, 0, 2.6), 0.38, 0.38, 2.0)], sides=8, up_hint=(1, 0, 0)))  # crown
phat.add(*C.box((0.38, 0.15, 2.12), (0.05, 0.11, 0.1)))  # eyepatch
phat.add(*C.loft([((0, 0, 2.17), 0.42, 0.42, 2.0), ((0, 0, 2.21), 0.42, 0.42, 2.0)], sides=10, up_hint=(1, 0, 0), cap_start=False, cap_end=False))
phat.add(*C.loft([((0.28, 0, 1.92), 0.26, 0.1, 2.0), ((0.34, 0, 1.72), 0.2, 0.1, 2.0), ((0.3, 0, 1.6), 0.05, 0.04, 2.0)],
                 sides=6, up_hint=(1, 0, 0)))  # beard
for b, n in ((shirt, "PirateShirt"), (pants, "PiratePants"), (pskin, "PirateSkin"), (phat, "PirateHat")):
    build(b, n, 10.0)

# --- Robot ------------------------------------------------------------------------
body, eyes = C.Builder(), C.Builder()
for side in (-1, 1):
    body.add(*C.box((0.5, side * 0.2, 0.15), (0.5, 0.16, 0.14)))  # thighs
    body.add(*C.box((1.0, side * 0.2, -0.6), (0.14, 0.16, 0.7)))  # shins
    body.add(*C.box((1.08, side * 0.2, -1.3), (0.24, 0.19, 0.08)))  # feet
    arm(body, side, *UP, r=0.12, sides=4)
body.add(*C.box((0, 0, 0.8), (0.28, 0.42, 0.8)))  # chest
body.add(*C.box((0, 0, 2.05), (0.32, 0.38, 0.32)))  # head
body.add(*C.box((0, 0, 1.68), (0.08, 0.08, 0.08)))  # neck
body.add(*C.cone_along([(0, 0, 2.37), (0, 0, 2.85)], [0.03, 0.03], sides=4))
for side in (-1, 1):
    eyes.add(*C.box((0.33, side * 0.15, 2.1), (0.02, 0.08, 0.06)))
eyes.add(*C.box((0.3, 0, 1.1), (0.02, 0.15, 0.1)))  # chest light
ball(eyes, (0, 0, 2.92), 0.09, sides=6, rings=3)
for b, n in ((body, "RobotBody"), (eyes, "RobotEyes")):
    build(b, n, 15.0)

# --- Ghost ------------------------------------------------------------------------
sheet, geyes = C.Builder(), C.Builder()
secs = []
for z, r in ((2.85, 0.05), (2.75, 0.32), (2.5, 0.5), (2.1, 0.55), (1.4, 0.6), (0.7, 0.72), (0.35, 0.8)):
    secs.append(((0, 0, z), r, r, 2.0))
sheet.add(*C.loft(secs, sides=12, up_hint=(1, 0, 0), cap_start=False, cap_end=True))
for side in (-1, 1):
    sheet.add(*C.cone_along([(0, side * 0.5, 1.5), (0.1, side * 0.75, 2.1), (0.15, side * 0.8, 2.6)], [0.16, 0.13, 0.0], sides=5))
for side in (-1, 1):
    ball(geyes, (0.5, side * 0.17, 2.25), 0.05, 0.08, 0.12, sides=6, rings=3)
ball(geyes, (0.53, 0, 1.95), 0.04, 0.1, 0.12, sides=6, rings=3)  # open mouth
for b, n in ((sheet, "GhostSheet"), (geyes, "GhostEyes")):
    build(b, n, 20.0, smooth=True)

# --- Alien ------------------------------------------------------------------------
askin, aeyes, ashirt = C.Builder(), C.Builder(), C.Builder()
legs(askin, r=0.13)
torso(ashirt, w=0.32)
for side in (1, -1):
    h = arm(askin, side, *UP, r=0.09)
    ball(askin, h, 0.1, sides=6, rings=3)
askin.add(*C.cone_along([(0, 0, 1.55), (0, 0, 1.8)], [0.09, 0.09], sides=5))  # neck
ball(askin, (0.02, 0, 2.25), 0.44, 0.5, 0.55, sides=10, rings=6)  # big head
for side in (-1, 1):
    askin.add(*C.cone_along([(0, side * 0.2, 2.7), (-0.05, side * 0.35, 3.1)], [0.03, 0.03], sides=4))
    ball(askin, (-0.05, side * 0.35, 3.15), 0.07, sides=6, rings=3)
    ball(aeyes, (0.4, side * 0.19, 2.25), 0.07, 0.13, 0.2, sides=6, rings=4)
for b, n in ((askin, "AlienSkin"), (aeyes, "AlienEyes"), (ashirt, "AlienShirt")):
    build(b, n, 25.0)

bpy.context.view_layer.update()
report = {}
for o in coll.objects:
    report[o.name] = C.triangle_count(o)
print(report)
print("total", sum(report.values()))
