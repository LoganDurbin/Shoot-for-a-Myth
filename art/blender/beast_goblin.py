"""Goblin, rebuilt to the dragon statue's level of detail (the benchmark beast).

A hunched, wiry goblin, greedily inspecting a gold coin held up in one clawed hand,
a lumpy patched loot sack slung over the other shoulder. Sculpted skin-network body
with wrinkled skin; big ragged ears with an earring; heavy-lidded eyes, hooked warty
nose, snaggle-toothed grin; a torn burlap tunic with hanging folds, a patch and
stitches, a twisted rope belt with a dagger tucked in, a riveted leather pauldron.

Feet on the origin, facing Blender -Y. Objects "Goblin_<Part>", split by colour and
height for MutationLook. Eye, Pupil and Glint keep their names. About 4.3 tall.
Placed at x 0 in Blender.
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
from beast_shapes import Surface, ball, blade, build, disc, eyes, rope, roughen, skin, tube  # noqa: E402
from mathutils import Vector  # noqa: E402

coll = C.fresh_collection("SFAM_Goblin")
MAT = C.flat_material("SFAM_BeastPreview", (0.7, 0.7, 0.7))
B.target(coll, MAT)
X = 0.0
rng = random.Random(21)


def mirror(fn):
    for s in (-1, 1):
        fn(s)


# --- Legs: wiry, knees bent and turned out; big bare feet with three clawed toes ------
P, E = [], []


def node(p, parent=None):
    P.append(p)
    i = len(P) - 1
    if parent is not None:
        E.append((parent, i))
    return i


pelvis = node((0, 0.06, 1.28, 0.3, 0.26))
toe_tips = []
for s in (-1, 1):
    a = node((s * 0.24, 0.08, 1.2, 0.19), pelvis)
    a = node((s * 0.33, -0.08, 0.95, 0.16), a)
    knee = node((s * 0.4, -0.24, 0.72, 0.125), a)
    a = node((s * 0.38, -0.12, 0.46, 0.1), knee)
    ankle = node((s * 0.36, 0.0, 0.2, 0.085), a)
    heel = node((s * 0.36, 0.1, 0.1, 0.08), ankle)
    ball_ = node((s * 0.38, -0.24, 0.1, 0.13, 0.08), ankle)
    for k, spread in ((-1, -0.16), (0, 0.0), (1, 0.16)):
        t = node((s * 0.38 + spread * 0.7, -0.44, 0.08, 0.06, 0.05), ball_)
        tip = node((s * 0.38 + spread, -0.6, 0.06, 0.042, 0.035), t)
        toe_tips.append(P[tip][:3])
legs = skin("Goblin_Legs", X, P, E, roots=(pelvis,), subdiv=1)
roughen(legs, "lumps", 0.025, 0.08)

# --- Torso: pot belly, hunched shoulders, neck thrust forward (mostly under the tunic) -
P, E = [], []
hip = node((0, 0.06, 1.25, 0.3, 0.27))
belly = node((0, -0.06, 1.6, 0.47, 0.44), hip)
chest = node((0, 0.0, 1.98, 0.44, 0.36), belly)
for s in (-1, 1):
    node((s * 0.42, 0.04, 2.12, 0.16), chest)
neck = node((0, -0.14, 2.3, 0.17), chest)
node((0, -0.3, 2.48, 0.15), neck)
torso = skin("Goblin_Torso", X, P, E, roots=(hip,), subdiv=1)
roughen(torso, "lumps", 0.02, 0.08)

# --- Arms and hands: the left (-X) holds a coin up to its eye; the right grips the sack
#     neck over its shoulder. Knuckled fingers with claws. -------------------------------
P, E = [], []
claws = C.Builder()
coin_at = Vector((-0.36, -0.95, 2.62))


def hand(wrist, palm, fingers):
    """Palm node, then fingers given as lists of joint points (last is the tip)."""
    w = node(wrist)
    pm = node(palm, w)
    for joints in fingers:
        prev = pm
        for j, jp in enumerate(joints):
            prev = node(jp, prev)
        tip = Vector(joints[-1][:3])
        before = Vector(joints[-2][:3]) if len(joints) > 1 else Vector(palm[:3])
        d = (tip - before).normalized()
        claws.add(*C.cone_along([tuple(tip - d * 0.01), tuple(tip + d * 0.09)], [0.026, 0.0], sides=5))
    return w


# left arm, raised, coin pinched between thumb and fingers in front of the face
sh = node((-0.44, 0.02, 2.12, 0.13))
el = node((-0.72, -0.28, 1.78, 0.1), sh)
node((-0.6, -0.5, 2.05, 0.085), el)
wl = node((-0.47, -0.68, 2.34, 0.075), len(P) - 1)
pm = node((-0.43, -0.78, 2.45, 0.09, 0.06), wl)
for k, (dx, dz) in enumerate(((-0.06, 0.1), (0.0, 0.13), (0.06, 0.11))):
    f1 = node((-0.43 + dx, -0.86, 2.5 + dz * 0.6, 0.035), pm)
    node((-0.4 + dx * 0.8, -0.93, 2.56 + dz * 0.5, 0.03), f1)
    claws.add(*C.cone_along([(-0.4 + dx * 0.8, -0.95, 2.58 + dz * 0.5), (-0.38 + dx * 0.6, -1.0, 2.6 + dz * 0.4)], [0.022, 0.0], sides=5))
th1 = node((-0.36, -0.82, 2.4, 0.04), pm)
node((-0.33, -0.92, 2.5, 0.032), th1)

# right arm: elbow out and forward, hand up behind the shoulder on the sack's neck
sh = node((0.44, 0.02, 2.12, 0.13))
el = node((0.8, -0.12, 1.86, 0.1), sh)
wr = node((0.74, 0.08, 2.4, 0.08), el)
pm = node((0.66, 0.16, 2.58, 0.1, 0.07), wr)
for dx in (-0.07, 0.0, 0.07):
    f1 = node((0.6 + dx, 0.08, 2.7, 0.035), pm)
    node((0.56 + dx, 0.14, 2.78, 0.03), f1)
    claws.add(*C.cone_along([(0.56 + dx, 0.15, 2.8), (0.55 + dx, 0.24, 2.82)], [0.022, 0.0], sides=5))
node((0.74, 0.02, 2.66, 0.04), pm)
arms = skin("Goblin_Arms", X, P, E, roots=(0, sh), subdiv=1)
roughen(arms, "lumps", 0.018, 0.07)

# toenail claws
for tip in toe_tips:
    t = Vector(tip)
    claws.add(*C.cone_along([tuple(t + Vector((0, 0.02, 0.0))), tuple(t + Vector((0, -0.11, -0.04)))], [0.03, 0.0], sides=5))
build(claws, "Goblin_Claws", X)

# --- Head: big skull, jutting jaw, cheekbones, a long hooked nose; heavy brows -------
P, E = [], []
skull = node((0, -0.38, 2.92, 0.44, 0.4))
node((0, -0.2, 3.02, 0.34), skull)  # back of the skull
jaw = node((0, -0.68, 2.64, 0.26, 0.2), skull)
node((0, -0.86, 2.52, 0.1), jaw)  # pointed chin
for s in (-1, 1):
    node((s * 0.26, -0.66, 2.78, 0.15), skull)  # cheekbones
    node((s * 0.19, -0.76, 3.04, 0.1, 0.07), skull)  # brow ridge
nb = node((0, -0.8, 2.9, 0.11), skull)
n1 = node((0, -1.0, 2.86, 0.085), nb)
n2 = node((0, -1.17, 2.74, 0.06), n1)
node((0, -1.24, 2.6, 0.03), n2)  # hooked tip
head = skin("Goblin_Head", X, P, E, roots=(skull,), subdiv=2)
roughen(head, "lumps", 0.02, 0.06)

surf = Surface(head)
mouth, teeth, hair, lids = C.Builder(), C.Builder(), C.Builder(), C.Builder()
# a wide crooked grin, sunk into the jaw, corners pulled up
grin = surf.along([(x, -0.95, 2.6 + 0.35 * x * x - 0.02 * x) for x in [i / 10 - 0.27 for i in range(7)]], lift=-0.005)
tube(mouth, grin, [0.015, 0.035, 0.045, 0.05, 0.045, 0.035, 0.015], sides=6)
# snaggle teeth: two from the top lip down, one from the bottom up
for x, up in ((-0.11, False), (0.09, False), (0.02, True)):
    p, n = surf.at((x, -0.95, 2.6 + 0.35 * x * x), 0.01)
    d = Vector((0, -0.25, 1.0 if up else -1.0)).normalized()
    tube(teeth, [tuple(p - d * 0.03), tuple(p + d * 0.09)], [0.032, 0.0], sides=5)
# warts on the nose, a cheek and the scalp
warts = C.Builder()
for q in ((0.05, -1.08, 2.84), (-0.04, -0.97, 2.9), (0.3, -0.72, 2.74), (0.26, -0.74, 2.68), (-0.22, -0.62, 3.2)):
    p, n = surf.at(q, 0.005)
    ball(warts, tuple(p), 0.032, sides=6, rings=4)

# heavy upper eyelids, half over each eye (a shell sliced from a slightly bigger ball)
EYE_C = [(-0.18, -0.84, 2.92), (0.18, -0.84, 2.92)]
for c in EYE_C:
    secs = []
    for k in range(7):
        a = math.radians(-5 + 95 * k / 6)  # from just below the equator to the top
        s = max(math.cos(a), 0.03)
        secs.append(((c[0], c[1], c[2] + 0.135 * math.sin(a)), 0.13 * s, 0.155 * s, 2.0))
    lids.add(*C.loft(secs, sides=10, up_hint=(1, 0, 0)))
# bushy brows and ear tufts, a few wiry hairs on the scalp
for s in (-1, 1):
    for k in range(5):
        base = Vector((s * (0.08 + 0.05 * k), -0.84 + 0.02 * k, 3.06 + 0.012 * k))
        tip = base + Vector((s * (0.07 + 0.02 * k), -0.04, 0.07 + 0.015 * k))
        tube(hair, [tuple(base), tuple(tip)], [0.028, 0.0], sides=4)
for k in range(6):
    a = rng.uniform(-0.6, 0.6)
    base, _ = surf.at((a * 0.3, -0.3 + rng.uniform(-0.1, 0.1), 3.4), -0.01)
    mid = base + Vector((a * 0.12, 0.05, 0.16))
    tip = mid + Vector((a * 0.2, 0.12, 0.06))
    tube(hair, [tuple(base), tuple(mid), tuple(tip)], [0.022, 0.016, 0.0], sides=4)

# --- Ears: huge, ragged, sweeping out and up; pink inner ear; a gold hoop -------------
ears, inner, metal = C.Builder(), C.Builder(), C.Builder()


def ear_path(s, n=7):
    pts = []
    for i in range(n):
        t = i / (n - 1)
        pts.append((s * (0.38 + 1.05 * t), -0.38 + 0.3 * t * t, 2.98 + 0.42 * t - 0.12 * t * t * t))
    return pts


for s in (-1, 1):
    path = ear_path(s)
    widths = [0.2, 0.3, 0.32, 0.28, 0.2, 0.11, 0.0]
    blade(ears, path, widths, 0.07, face=(0, -1, 0.35), sides=12)
    ipath = [(p[0] * 0.98, p[1] - 0.045, p[2]) for p in path[1:-1]]
    blade(inner, ipath, [0.15, 0.2, 0.18, 0.12, 0.0], 0.02, face=(0, -1, 0.35), sides=10)
    tube(hair, [tuple(Vector(path[1]) + Vector((0, -0.05, -0.05))), tuple(Vector(path[1]) + Vector((s * 0.12, -0.12, -0.02)))], [0.03, 0.0], sides=4)
# hoop earring through the left ear's lower lobe
lobe = Vector(ear_path(-1)[2]) + Vector((0, -0.02, -0.22))
hoop = [tuple(lobe + Vector((0.0, 0.11 * math.sin(a), -0.11 + 0.11 * math.cos(a)))) for a in [i * 2 * math.pi / 14 for i in range(14)]]
tube(metal, hoop, [0.02] * len(hoop), sides=5)

# --- Tunic: torn burlap with hanging folds, a patch with stitches -----------------------
tunic = C.Builder()
prof = [(0.92, 0.58), (1.05, 0.57), (1.3, 0.54), (1.6, 0.54), (1.9, 0.46), (2.1, 0.39), (2.22, 0.28)]
secs = [((0, -0.04, z), r * 0.9, r, 2.0) for z, r in prof]
tunic.add(*C.loft(secs, sides=16, up_hint=(1, 0, 0), cap_start=False, cap_end=False))
# shoulder straps
for s in (-1, 1):
    tube(tunic, [(s * 0.22, -0.3, 2.08), (s * 0.36, 0.0, 2.28), (s * 0.24, 0.32, 2.06)], [0.09, 0.1, 0.09], sides=6)
# ragged hem: hanging tatters
for k in range(14):
    a = 2 * math.pi * k / 14 + rng.uniform(-0.1, 0.1)
    r = 0.58
    base = Vector((r * math.cos(a), -0.04 + r * 0.9 * math.sin(a), 0.96))
    out = Vector((math.cos(a), math.sin(a), 0)) * 0.04
    length = rng.uniform(0.16, 0.32)
    blade(tunic, [tuple(base), tuple(base + out + Vector((0, 0, -length * 0.6))), tuple(base + out * 1.4 + Vector((0, 0, -length)))],
          [0.13, 0.08, 0.0], 0.025, face=(math.cos(a), math.sin(a), 0), sides=6)
tunic_obj = build(tunic, "Goblin_Tunic", X)
roughen(tunic_obj, "lumps", 0.1, 0.1, stretch=(1.0, 1.0, 6.0), levels=1)

tsurf = Surface(tunic_obj)
patch, stitches = C.Builder(), C.Builder()
# a square patch on the belly, slightly off-kilter, with cross stitches round its edge
pc, pn = tsurf.at((0.18, -0.6, 1.45), 0.012)
side = Vector((0, 0, 1)).cross(pn).normalized()
up = pn.cross(side).normalized()
rot = 0.18
side, up = side * math.cos(rot) + up * math.sin(rot), up * math.cos(rot) - side * math.sin(rot)
half = 0.17
grid = []
for j in range(4):
    for i in range(4):
        u, v = (i / 3 - 0.5) * 2 * half, (j / 3 - 0.5) * 2 * half
        p, n = tsurf.at(pc + side * u + up * v, 0.015)
        grid.append(p)
verts = [tuple(p) for p in grid] + [tuple(p + (p - pc).normalized() * 0.0 - pn * 0.02) for p in grid]
faces = []
for j in range(3):
    for i in range(3):
        a = j * 4 + i
        faces.append((a, a + 1, a + 5, a + 4))
        faces.append((16 + a, 16 + a + 4, 16 + a + 5, 16 + a + 1))
for i in range(3):
    for a, b in ((i, i + 1), (12 + i + 1, 12 + i), (i * 4 + 4, i * 4), (i * 4 + 3, i * 4 + 7)):
        faces.append((a, b, 16 + b, 16 + a))
patch.add(verts, faces)
for k in range(12):
    t = k / 12
    edge = int(t * 4)
    f = t * 4 - edge
    u, v = [(-1 + 2 * f, -1), (1, -1 + 2 * f), (1 - 2 * f, 1), (-1, 1 - 2 * f)][edge]
    c = pc + side * (u * half * 0.92) + up * (v * half * 0.92)
    for d in (side + up, side - up):
        d = d.normalized() * 0.035
        p0, _ = tsurf.at(c - d, 0.03)
        p1, _ = tsurf.at(c + d, 0.03)
        tube(stitches, [tuple(p0), tuple(p1)], [0.009, 0.009], sides=4)

# rope belt round the waist, knotted at the side, ends hanging
belt = C.Builder()
ring = [tsurf.at((0.62 * math.cos(a), -0.04 + 0.56 * math.sin(a), 1.32 + 0.03 * math.sin(2 * a)), 0.03)[0]
        for a in [2 * math.pi * k / 24 for k in range(25)]]
rope(belt, [tuple(p) for p in ring], 0.04, twists=1.5)
knot = tsurf.at((0.42, -0.45, 1.32), 0.06)[0]
ball(belt, tuple(knot), 0.07, sides=8, rings=6)
for dx, ln in ((-0.03, 0.32), (0.05, 0.26)):
    end = [tuple(knot), tuple(knot + Vector((dx, -0.06, -ln * 0.5))), tuple(knot + Vector((dx * 1.5, -0.05, -ln)))]
    rope(belt, end, 0.035, twists=1.5)
    for f in range(4):  # frayed tip
        a = 2 * math.pi * f / 4
        tip = Vector(end[-1])
        tube(belt, [tuple(tip), tuple(tip + Vector((0.03 * math.cos(a), 0.03 * math.sin(a), -0.07)))], [0.012, 0.0], sides=4)

# dagger tucked in the belt on its left hip: wrapped grip, crossguard, curved blade
blade_b, grip = C.Builder(), C.Builder()
hilt = tsurf.at((-0.5, -0.32, 1.42), 0.06)[0]
d = Vector((0.15, -0.25, 1.0)).normalized()  # grip points up and forward
tube(grip, [tuple(hilt), tuple(hilt + d * 0.24)], [0.035, 0.035], sides=6)
for k in range(5):  # leather wrapping ridges
    c = hilt + d * (0.03 + 0.045 * k)
    tube(grip, [tuple(c - d * 0.008), tuple(c + d * 0.008)], [0.043, 0.043], sides=6)
ball(metal, tuple(hilt + d * 0.26), 0.05, sides=8, rings=5)  # pommel
guard_side = Vector((1, 0.3, 0)).normalized()
tube(metal, [tuple(hilt - guard_side * 0.1), tuple(hilt), tuple(hilt + guard_side * 0.1)], [0.025, 0.03, 0.025], sides=6)
blade_pts = [tuple(hilt - d * (0.04 + 0.09 * i) + Vector((0, 0.012 * i * i, 0))) for i in range(5)]
blade(blade_b, blade_pts, [0.055, 0.055, 0.05, 0.035, 0.0], 0.014, face=(1, 0.3, 0), sides=6)

# leather pauldron on the left shoulder: three overlapping lames tilted out over the
# shoulder, riveted, with a strap across the chest
pauldron = C.Builder()
axis = Vector((-0.55, 0.0, 0.84)).normalized()
for k in range(3):
    base = Vector((-0.4 - 0.05 * k, 0.03, 2.1 - 0.07 * k))
    rx, rz, h = 0.2 - 0.015 * k, 0.21 - 0.015 * k, 0.12
    secs = []
    for j in range(6):
        a = math.radians(100 * j / 5)
        sc = max(math.cos(a), 0.05)
        secs.append((tuple(base + axis * h * math.sin(a)), rx * sc, rz * sc, 2.0))
    pauldron.add(*C.loft(secs, sides=12, up_hint=(0, 1, 0), cap_start=False))
    side = axis.cross(Vector((0, 1, 0))).normalized()
    for a in (-1.0, -0.35, 0.35, 1.0):
        rim = base + (side * math.cos(a + math.pi / 2) + Vector((0, 1, 0)) * math.sin(a + math.pi / 2)) * rx * 0.97
        ball(metal, tuple(rim + axis * 0.02), 0.02, sides=6, rings=3)
tube(pauldron, [(-0.3, -0.3, 2.2), (-0.05, -0.4, 1.95), (0.25, -0.42, 1.72), (0.5, -0.3, 1.5)], [0.04, 0.04, 0.04, 0.04], sides=4)  # chest strap

# --- The loot sack: lumpy, patched, tied at the neck with rope, coins spilling -------
sack = C.Builder()
ball(sack, (0.52, 0.5, 2.38), 0.46, 0.42, 0.52, sides=16, rings=12)
tube(sack, [(0.62, 0.28, 2.76), (0.65, 0.2, 2.86), (0.66, 0.16, 2.96)], [0.17, 0.11, 0.16], sides=12)  # gathered neck
sack_obj = build(sack, "Goblin_Sack", X)
roughen(sack_obj, "lumps", 0.09, 0.18, levels=1)
ssurf = Surface(sack_obj)
# rope tie round the neck
tie = [(0.65 + 0.125 * math.cos(a), 0.2 + 0.125 * math.sin(a), 2.86) for a in [2 * math.pi * k / 12 for k in range(13)]]
rope(belt, tie, 0.03, twists=1.5)
# a patch and its stitches on the sack's side facing out
pc2, pn2 = ssurf.at((0.95, 0.45, 2.3), 0.012)
side2 = Vector((0, 0, 1)).cross(pn2).normalized()
up2 = pn2.cross(side2)
quad = [pc2 + side2 * u + up2 * v for u, v in ((-0.13, -0.11), (0.13, -0.12), (0.12, 0.12), (-0.12, 0.13))]
quad = [ssurf.at(q, 0.02)[0] for q in quad]
patch.add([tuple(q) for q in quad] + [tuple(q - pn2 * 0.025) for q in quad], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
for a, b in zip(quad, quad[1:] + quad[:1]):
    for k in range(4):
        c = a + (b - a) * ((k + 0.5) / 4)
        n = (b - a).normalized().cross(pn2).normalized() * 0.03
        tube(stitches, [tuple(ssurf.at(c - n, 0.03)[0]), tuple(ssurf.at(c + n, 0.03)[0])], [0.009, 0.009], sides=4)

# gold: coins spilling from the sack's mouth, one in the hand, a few on the ground
coins = C.Builder()


def coin(c, n, r=0.075):
    disc(coins, c, n, r, 0.025, sides=10)
    nn = Vector(n).normalized()
    side = nn.orthogonal().normalized()
    up = nn.cross(side)
    rim = [tuple(Vector(c) + nn * 0.012 + (side * math.cos(a) + up * math.sin(a)) * r * 0.78) for a in [i * 2 * math.pi / 10 for i in range(11)]]
    tube(coins, rim, [0.008] * len(rim), sides=4)  # raised rim


for k in range(5):
    a = 2 * math.pi * k / 5
    coin((0.66 + 0.07 * math.cos(a), 0.16 + 0.07 * math.sin(a), 3.0 + 0.02 * k), (0.2 * math.cos(a), 0.2 * math.sin(a), 1))
coin(tuple(coin_at), (0.35, -1.0, 0.15), r=0.09)  # the inspected coin
for q in ((-0.55, -0.55, 0.012), (-0.42, -0.72, 0.03), (0.62, -0.5, 0.012)):
    coin(q, (0.1 * q[0], 0.05, 1))

# --- build the rest ----------------------------------------------------------------------
for bld, n in ((mouth, "Mouth"), (teeth, "Teeth"), (warts, "Warts"), (lids, "Lids"), (hair, "Hair"), (ears, "Ears"),
               (inner, "EarInner"), (metal, "Metal"), (patch, "Patch"), (stitches, "Stitches"), (belt, "Rope"),
               (blade_b, "Blade"), (grip, "Grip"), (pauldron, "Pauldron"), (coins, "Coins")):
    o = build(bld, f"Goblin_{n}", X)
for n, strength, size in (("Ears", 0.015, 0.06),):
    roughen(bpy.data.objects[f"Goblin_{n}"], "lumps", strength, size, levels=1)
# eyes look down and left, at the coin
eyes("Goblin", X, EYE_C, (0.12, 0.08, 0.12), (0.055, 0.04, 0.075), 0.022, look=(-0.35, -1, -0.2))

# Studio look: {part: (colour, Roblox material)}. Mutations override these.
LOOK = {
    "Legs": ("6f9a3c", "SmoothPlastic"), "Torso": ("6f9a3c", "SmoothPlastic"), "Arms": ("6f9a3c", "SmoothPlastic"),
    "Head": ("78a640", "SmoothPlastic"), "Ears": ("78a640", "SmoothPlastic"), "EarInner": ("d98a80", "SmoothPlastic"),
    "Warts": ("5a7e2e", "SmoothPlastic"), "Lids": ("6a9436", "SmoothPlastic"), "Mouth": ("3a1418", "SmoothPlastic"),
    "Teeth": ("efe2bc", "SmoothPlastic"), "Claws": ("3a3226", "SmoothPlastic"), "Hair": ("2e2a24", "SmoothPlastic"),
    "Tunic": ("8a6a44", "Fabric"), "Patch": ("5e6e8a", "Fabric"), "Stitches": ("e8dcc0", "Fabric"),
    "Rope": ("c8aa72", "Fabric"), "Pauldron": ("5a3a22", "Leather"), "Grip": ("3e2a1a", "Leather"),
    "Blade": ("b8c0c8", "Metal"), "Metal": ("c9a640", "Metal"), "Sack": ("a88456", "Fabric"),
    "Coins": ("ffc83c", "Foil"), "Eye": ("f0e06a", "SmoothPlastic"), "Pupil": ("1a1008", "SmoothPlastic"),
    "Glint": ("ffffff", "Neon"),
}
B.preview(coll, LOOK)

bpy.context.view_layer.update()
total = 0
for o in coll.objects:
    total += C.triangle_count(o)
print({o.name: C.triangle_count(o) for o in coll.objects}, "total", total)
