"""Common beasts, second set: Goblin, Mandrake, Mimic and Mushling.

Same conventions as beasts_common.py: feet on the origin, facing Blender -Y,
objects named "<Unit>_<Part>", split by colour and height for MutationLook,
with Eye, Pupil and Glint parts for the face.

Layout in Blender: Goblin x 0, Mandrake x 6, Mimic x 12, Mushling x 18.
"""

import importlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import beast_shapes as B  # noqa: E402

importlib.reload(B)
import bpy  # noqa: E402
from beast_shapes import ball, bell, build, eyes, membrane, mirror, tube  # noqa: E402
from mathutils import Vector  # noqa: E402

coll = C.fresh_collection("SFAM_BeastsCommonB")
MAT = C.flat_material("SFAM_BeastPreview", (0.7, 0.7, 0.7))
B.target(coll, MAT)

# =====================================================================================
# Goblin: a hunched green trickster with huge ears, a long nose, a ragged tunic with a
# rope belt, and a bulging coin sack slung over one shoulder. About 4.2 tall.
# =====================================================================================
X = 0.0
glegs, gfeet, tunic, belt, garms, ghead, teeth, sack, coins = (C.Builder() for _ in range(9))

def _leg(s):
    tube(glegs, [(s * 0.28, 0.0, 1.25), (s * 0.36, -0.2, 0.75), (s * 0.32, 0.02, 0.3)], [0.15, 0.12, 0.1], sides=7)
    ball(gfeet, (s * 0.33, -0.14, 0.12), 0.17, 0.3, 0.12, sides=8, rings=5)
    for k in (-1, 0, 1):
        tube(gfeet, [(s * 0.33 + k * 0.1, -0.4, 0.08), (s * 0.33 + k * 0.12, -0.52, 0.05)], [0.045, 0.0], sides=4)
mirror(_leg)
# tunic: a ragged bell with a zig-zag hem, leaning forward (hunched)
bell(tunic, (0, 0.05, 1.05), [(0.0, 0.62), (0.3, 0.6), (0.7, 0.55), (1.05, 0.52), (1.3, 0.42), (1.45, 0.22)], sides=12, squash_y=0.85)
for k in range(8):
    a = 2 * math.pi * k / 8
    base = Vector((0.6 * math.cos(a), 0.05 + 0.5 * math.sin(a), 1.12))
    tube(tunic, [tuple(base), tuple(base + Vector((0.05 * math.cos(a), 0.05 * math.sin(a), -0.28)))], [0.13, 0.0], sides=4)
bell(belt, (0, 0.05, 1.42), [(0.0, 0.58), (0.12, 0.57)], sides=12, squash_y=0.85)
belt.add(*C.cone_along([(0.32, -0.42, 1.45), (0.36, -0.5, 1.15)], [0.04, 0.03], sides=4))  # rope end
# sack strap across the chest, part of the belt mesh
belt.add(*C.cone_along([(-0.4, -0.35, 2.35), (0.0, -0.5, 1.95), (0.42, -0.4, 1.5)], [0.05, 0.05, 0.05], sides=4))

def _arm(s):
    hand = (s * 0.72, -0.42, 1.25) if s < 0 else (s * 0.62, 0.15, 2.55)
    elbow = (s * 0.68, -0.15, 1.7) if s < 0 else (s * 0.78, 0.0, 2.15)
    tube(garms, [(s * 0.45, 0.05, 2.25), elbow, hand], [0.12, 0.1, 0.08], sides=7)
    ball(garms, hand, 0.13, 0.11, 0.12, sides=7, rings=5)
    for k in (-1, 0, 1):
        tip = (hand[0] + k * 0.06, hand[1] - 0.16, hand[2] - 0.1)
        tube(garms, [hand, tip], [0.035, 0.0], sides=4)
mirror(_arm)

# head: big skull, long hooked nose, huge ears, low brow
ball(ghead, (0, -0.15, 2.82), 0.62, 0.58, 0.55, sides=12, rings=8)
ball(ghead, (0, -0.5, 2.55), 0.4, 0.3, 0.26, sides=10, rings=6)  # jaw
tube(ghead, [(0, -0.68, 2.8), (0, -0.98, 2.68), (0, -1.12, 2.5)], [0.14, 0.09, 0.03], sides=7)  # nose
mirror(lambda s: membrane(ghead, (s * 0.5, -0.05, 2.9), [(s * 0.62, -0.08, 3.15), (s * 1.0, -0.02, 3.2), (s * 1.45, 0.08, 3.05), (s * 0.95, 0.02, 2.82), (s * 0.58, -0.02, 2.62)], (0, 1, 0.15), thick=0.1))
mirror(lambda s: tube(ghead, [(s * 0.12, -0.66, 3.04), (s * 0.42, -0.6, 3.1)], [0.07, 0.05], sides=5))  # brow ridge
tube(ghead, [(0, -0.05, 2.15), (0, -0.1, 2.38)], [0.16, 0.18], sides=7)  # neck
# a crooked grin with two snaggle teeth
pts = [(x, -0.78 + 0.2 * x * x, 2.45 + 0.3 * x * x) for x in (-0.3, -0.15, 0.0, 0.15, 0.3)]
tube(teeth, pts, [0.02, 0.04, 0.045, 0.04, 0.02], sides=5)
for x in (-0.13, 0.1):
    tube(teeth, [(x, -0.8, 2.46), (x + 0.01, -0.82, 2.36)], [0.04, 0.0], sides=4)

# coin sack on the raised hand, over the shoulder, with coins spilling at the neck
ball(sack, (0.55, 0.45, 2.55), 0.42, 0.38, 0.48, sides=10, rings=7)
tube(sack, [(0.6, 0.25, 2.95), (0.62, 0.16, 3.12)], [0.12, 0.17], sides=7)
for k in range(5):
    a = 2 * math.pi * k / 5
    c = (0.62 + 0.09 * math.cos(a), 0.14 + 0.09 * math.sin(a), 3.16 + 0.03 * k)
    tube(coins, [c, (c[0], c[1], c[2] + 0.03)], [0.07, 0.07], sides=8)
tube(coins, [(-0.6, -0.55, 1.12), (-0.6, -0.55, 1.15)], [0.08, 0.08], sides=8)  # a coin in the other hand

for bld, n in ((glegs, "Legs"), (gfeet, "Feet"), (tunic, "Tunic"), (belt, "Belt"), (garms, "Arms"), (ghead, "Head"),
               (teeth, "Mouth"), (sack, "Sack"), (coins, "Coins")):
    build(bld, f"Goblin_{n}", X)
eyes("Goblin", X, [(-0.24, -0.62, 2.88), (0.24, -0.62, 2.88)], (0.15, 0.08, 0.12), (0.07, 0.05, 0.09), 0.03)

# =====================================================================================
# Mandrake: a living root, pale and knobbly, with a tuft of leaves, tiny root arms and
# legs, and its mouth wide open in its famous scream. About 4.0 tall.
# =====================================================================================
X = 6.0
rng = random.Random(9)
roots, mbody, marms, leaves, mmouth, buds = (C.Builder() for _ in range(6))

def _root_leg(s):
    tube(roots, [(s * 0.3, 0.0, 0.9), (s * 0.42, -0.05, 0.5), (s * 0.38, -0.12, 0.12), (s * 0.5, -0.35, 0.03)], [0.16, 0.12, 0.08, 0.0], sides=6)
    tube(roots, [(s * 0.4, -0.05, 0.45), (s * 0.62, 0.05, 0.2), (s * 0.7, 0.12, 0.02)], [0.06, 0.04, 0.0], sides=5)
mirror(_root_leg)
tube(roots, [(0, 0.2, 0.85), (0.05, 0.45, 0.4), (-0.05, 0.55, 0.05)], [0.1, 0.06, 0.0], sides=5)  # tail root
# body: a fat parsnip, widest at the chest, with ring wrinkles
prof = [(0.0, 0.32), (0.2, 0.55), (0.6, 0.78), (1.0, 0.84), (1.4, 0.8), (1.8, 0.68), (2.1, 0.5), (2.3, 0.28), (2.4, 0.1)]
bell(mbody, (0, 0, 0.75), prof, sides=12, squash_y=0.92)
for z in (1.05, 1.45, 1.85):
    r = 0.8 if z < 1.6 else 0.72
    a0 = rng.uniform(0, 1.0)
    pts = [((r + 0.02) * math.cos(a0 + t), (r + 0.02) * 0.92 * math.sin(a0 + t), z + 0.03 * math.sin(3 * t)) for t in [i * 0.5 for i in range(6)]]
    tube(mbody, pts, [0.0, 0.03, 0.035, 0.035, 0.03, 0.0], sides=4)

def _root_arm(s):
    tube(marms, [(s * 0.72, -0.05, 2.0), (s * 1.05, -0.15, 2.35), (s * 1.15, -0.2, 2.75)], [0.1, 0.07, 0.05], sides=6)
    for k in (-1, 1):
        tube(marms, [(s * 1.15, -0.2, 2.75), (s * (1.15 + 0.12 * k), -0.25, 2.98)], [0.04, 0.0], sides=4)
mirror(_root_arm)

# leaves: a crown of long leaves from the top, fanning outward
for k in range(7):
    a = 2 * math.pi * k / 7 + 0.3
    d = Vector((math.cos(a), math.sin(a), 0))
    base = Vector((0, 0, 3.1))
    tip = base + d * 0.9 + Vector((0, 0, 1.0 + 0.2 * (k % 2)))
    side = Vector((-d.y, d.x, 0)) * 0.22
    mid = (base + tip) / 2 + d * 0.15
    membrane(leaves, tuple(base), [tuple(base + side * 0.3), tuple(mid + side), tuple(tip), tuple(mid - side), tuple(base - side * 0.3)], tuple(side.cross(tip - base).normalized()), thick=0.04)
tube(leaves, [(0, 0, 2.95), (0, 0, 3.2)], [0.14, 0.1], sides=6)  # stalk
for k in range(3):
    a = 2 * math.pi * k / 3
    ball(buds, (0.22 * math.cos(a), 0.22 * math.sin(a), 3.25), 0.09, sides=6, rings=4)

# the scream: a deep oval mouth
ball(mmouth, (0, -0.72, 1.95), 0.22, 0.1, 0.3, sides=10, rings=6)

for bld, n in ((roots, "Roots"), (mbody, "Body"), (marms, "Arms"), (leaves, "Leaves"), (buds, "Buds"), (mmouth, "Mouth")):
    build(bld, f"Mandrake_{n}", X)
eyes("Mandrake", X, [(-0.25, -0.68, 2.45), (0.25, -0.68, 2.45)], (0.14, 0.07, 0.16), (0.09, 0.05, 0.11), 0.03)

# =====================================================================================
# Mimic: a treasure chest that is not a treasure chest. Lid gaping, rows of teeth, a
# long tongue lolling out, glowing eyes in the dark, and stubby clawed legs. About
# 3.6 tall with the lid open.
# =====================================================================================
X = 12.0
chest, trim, lid, inside, mteeth, tongue, mlegs, gold = (C.Builder() for _ in range(8))
W, D, H = 1.1, 0.8, 0.85  # half width, half depth, box height
Z0 = 0.55  # box bottom, raised on legs
chest.add(*C.box((0, 0, Z0 + H / 2), (W, D, H / 2)))
# planks: shallow grooves suggested by thin trim bands; metal corner bands
for sx in (-1, 1):  # metal corner posts
    for sy in (-1, 1):
        trim.add(*C.box((sx * (W - 0.04), sy * (D - 0.04), Z0 + H / 2), (0.08, 0.08, H / 2 + 0.03)))
trim.add(*C.box((0, -D - 0.02, Z0 + H - 0.08), (W + 0.03, 0.04, 0.08)))
trim.add(*C.box((0, -D - 0.04, Z0 + H - 0.28), (0.14, 0.04, 0.18)))  # lock plate
# lid: a half-barrel hinged at the back, swung open past upright
HINGE = Vector((0, D, Z0 + H))
ANG = math.radians(-108)  # negative swings the front edge up and back

def hinge(p):
    """Rotates a closed-lid point about the back hinge (around X)."""
    v = Vector(p) - HINGE
    c, s = math.cos(ANG), math.sin(ANG)
    return tuple(HINGE + Vector((v.x, v.y * c - v.z * s, v.y * s + v.z * c)))

lid_pts, lid_faces = [], []
SEG = 8
for i in range(SEG + 1):
    a = math.pi * i / SEG
    for x in (-W, W):
        y = -D * math.cos(a)
        z = Z0 + H + D * 0.75 * math.sin(a)
        lid_pts.append(hinge((x, y, z)))
        lid_pts.append(hinge((x, y * 0.9, Z0 + H + (z - Z0 - H) * 0.85)))
for i in range(SEG):
    o, n = 4 * i, 4 * (i + 1)
    lid_faces.append((o, n, n + 2, o + 2))  # outer shell
    lid_faces.append((o + 1, o + 3, n + 3, n + 1))  # inner shell
for i in range(SEG):  # end caps between outer and inner, both sides
    o, n = 4 * i, 4 * (i + 1)
    lid_faces.append((o, o + 1, n + 1, n))
    lid_faces.append((o + 2, n + 2, n + 3, o + 3))
last = 4 * SEG
lid_faces.append((0, 2, 3, 1))  # front rim
lid_faces.append((last, last + 1, last + 3, last + 2))  # back rim
lid.add(lid_pts, lid_faces)
for i in (2, 6):  # metal bands over the lid
    a0, a1 = math.pi * (i - 0.3) / SEG, math.pi * (i + 0.3) / SEG
    band = []
    for a in (a0, a1):
        for x in (-W - 0.03, W + 0.03):
            band.append((x, -D * math.cos(a) * 1.03, Z0 + H + D * 0.78 * math.sin(a)))
    trim.add([hinge(p) for p in band], [(0, 1, 3, 2)])
# the dark inside: the mouth cavity and the lid's underside
inside.add(*C.box((0, 0, Z0 + H - 0.05), (W - 0.08, D - 0.08, 0.06)))
# teeth: a row along the box rim and a row hanging from the lid rim
for i in range(9):
    x = -W + 0.15 + i * (2 * W - 0.3) / 8
    tube(mteeth, [(x, -D + 0.08, Z0 + H), (x, -D + 0.1, Z0 + H + 0.28)], [0.09, 0.0], sides=4)
    lid_rim = hinge((x, -D * 0.95, Z0 + H + 0.02))
    tip = hinge((x, -D * 0.95, Z0 + H + 0.32))
    tube(mteeth, [lid_rim, tip], [0.08, 0.0], sides=4)
# tongue: long, flat, lolling over the front edge
tongue.add(*C.loft([((0, 0.1, Z0 + H + 0.02), 0.32, 0.08, 2.0), ((0, -0.5, Z0 + H + 0.12), 0.34, 0.08, 2.0),
                    ((0, -D - 0.25, Z0 + H - 0.05), 0.3, 0.07, 2.0), ((0.05, -D - 0.38, Z0 + H - 0.5), 0.25, 0.06, 2.0),
                    ((0.08, -D - 0.32, Z0 + H - 0.78), 0.12, 0.05, 2.0)], sides=8, up_hint=(0, 0, 1)))
# stubby clawed legs at the corners
for sx in (-1, 1):
    for sy in (-1, 1):
        top = (sx * (W - 0.25), sy * (D - 0.2), Z0 + 0.05)
        foot = (sx * (W - 0.05), sy * (D - 0.05), 0.1)
        tube(mlegs, [top, foot], [0.16, 0.12], sides=6)
        for k in (-1, 0, 1):
            tube(mlegs, [foot, (foot[0] + k * 0.1, foot[1] - 0.2, 0.02)], [0.05, 0.0], sides=4)
# a few gold coins on the tongue and in the box
for p in ((0.05, -D - 0.3, Z0 + H - 0.3), (-0.4, -0.1, Z0 + H + 0.05), (0.45, 0.15, Z0 + H + 0.05), (0.2, -0.3, Z0 + H + 0.1)):
    tube(gold, [p, (p[0], p[1], p[2] + 0.04)], [0.11, 0.11], sides=8)

for bld, n in ((chest, "Chest"), (trim, "Trim"), (lid, "Lid"), (inside, "Inside"), (mteeth, "Teeth"), (tongue, "Tongue"),
               (mlegs, "Legs"), (gold, "Coins")):
    build(bld, f"Mimic_{n}", X, smooth=n in ("Tongue", "Legs", "Teeth", "Coins"))
# glowing eyes deep under the lid, looking out
eye_c = [hinge((-0.4, -0.35, Z0 + H + 0.15)), hinge((0.4, -0.35, Z0 + H + 0.15))]
eyes("Mimic", X, eye_c, (0.17, 0.1, 0.13), (0.06, 0.05, 0.11), 0.03)

# =====================================================================================
# Mushling (original): a little walking mushroom with a glowing teal cap dotted with
# white spots, a cream stem body, stubby arms and feet, and a baby mushroom sprouting
# on its cap. About 4.3 tall.
# =====================================================================================
X = 18.0
rng = random.Random(14)
feet, stem, arms, cap, spots, gills, sprout, blush = (C.Builder() for _ in range(8))

mirror(lambda s: ball(feet, (s * 0.32, -0.12, 0.14), 0.24, 0.3, 0.15, sides=8, rings=5))
bell(stem, (0, 0, 0.1), [(0.0, 0.5), (0.3, 0.68), (0.8, 0.72), (1.3, 0.66), (1.8, 0.55), (2.2, 0.48), (2.45, 0.5)], sides=12)

def _arm(s):
    tube(arms, [(s * 0.6, -0.05, 1.5), (s * 0.95, -0.2, 1.25), (s * 1.05, -0.3, 1.0)], [0.13, 0.11, 0.1], sides=7)
    ball(arms, (s * 1.06, -0.33, 0.95), 0.13, sides=7, rings=5)
mirror(_arm)

# cap: a wide dome with a rolled rim, tipped slightly back
CAP = 2.35
cap_prof = [(0.0, 1.5), (0.12, 1.58), (0.3, 1.55), (0.6, 1.38), (0.95, 1.05), (1.25, 0.62), (1.45, 0.25), (1.52, 0.05)]
bell(cap, (0, 0.08, CAP), cap_prof, sides=16)
bell(gills, (0, 0.08, CAP - 0.04), [(0.0, 0.45), (0.06, 1.48), (0.1, 1.45)], sides=16)
# spots: flattened discs sitting on the cap surface
for k in range(9):
    a = rng.uniform(0, 2 * math.pi)
    t = rng.uniform(0.2, 0.85)  # height along the dome
    r = 1.55 * math.cos(t * math.pi / 2) ** 0.8
    z = CAP + 0.15 + 1.3 * math.sin(t * math.pi / 2)
    n = Vector((math.cos(a) * math.cos(t), 0.08 + math.sin(a) * math.cos(t), math.sin(t) + 0.2)).normalized()
    c = Vector((r * math.cos(a), 0.08 + r * math.sin(a), z))
    size = rng.uniform(0.16, 0.26)
    spots.add(*C.cone_along([tuple(c - n * 0.03), tuple(c + n * 0.06)], [size, size * 0.8], sides=8))
# a baby mushroom sprouting off the top
tube(sprout, [(0.35, 0.2, CAP + 1.4), (0.45, 0.22, CAP + 1.75)], [0.08, 0.07], sides=6)
bell(sprout, (0.47, 0.22, CAP + 1.72), [(0.0, 0.26), (0.08, 0.27), (0.2, 0.18), (0.28, 0.02)], sides=10)
mirror(lambda s: ball(blush, (s * 0.38, -0.6, 1.62), 0.12, 0.04, 0.07, sides=8, rings=4))
# a small smile
tube(blush, [(-0.14, -0.7, 1.55), (0.0, -0.72, 1.5), (0.14, -0.7, 1.55)], [0.03, 0.035, 0.03], sides=5)

for bld, n in ((feet, "Feet"), (stem, "Body"), (arms, "Arms"), (cap, "Cap"), (spots, "Spots"), (gills, "Gills"),
               (sprout, "Sprout"), (blush, "Blush")):
    build(bld, f"Mushling_{n}", X)
eyes("Mushling", X, [(-0.24, -0.6, 1.85), (0.24, -0.6, 1.85)], (0.14, 0.08, 0.18), (0.1, 0.05, 0.13), 0.04)

bpy.context.view_layer.update()
totals = {}
for o in coll.objects:
    unit = o.name.split("_")[0]
    totals[unit] = totals.get(unit, 0) + C.triangle_count(o)
print(totals)
