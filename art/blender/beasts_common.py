"""Common beasts: Pixie, Gnome, Imp and Will-o'-the-Wisp.

Each beast stands with its feet on the origin and faces Blender -Y (the model's
LookVector in Roblox). Objects are named "<Unit>_<Part>"; Studio strips the
prefix. Parts are split by colour and by height so MutationLook's Rainbow look
bands the body. Eye, Pupil and Glint keep their names so mutations leave the
face alone.

Layout in Blender: Pixie x 0, Gnome x 6, Imp x 12, Wisp x 18.
"""

import importlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

coll = C.fresh_collection("SFAM_BeastsCommon")
MAT = C.flat_material("SFAM_BeastPreview", (0.7, 0.7, 0.7))


# --- shape helpers ------------------------------------------------------------------
def ball(b, centre, rx, ry=None, rz=None, sides=10, rings=6):
    """An ellipsoid (radii along X, Y, Z)."""
    ry = rx if ry is None else ry
    rz = rx if rz is None else rz
    cx, cy, cz = centre
    secs = []
    for k in range(rings + 1):
        a = -math.pi / 2 + math.pi * k / rings
        s = max(math.cos(a), 0.03)
        secs.append(((cx, cy, cz + rz * math.sin(a)), ry * s, rx * s, 2.0))
    b.add(*C.loft(secs, sides=sides, up_hint=(1, 0, 0)))


def tube(b, pts, radii, sides=8):
    b.add(*C.cone_along(pts, radii, sides=sides))


def bell(b, centre, profile, sides=12, squash_y=1.0):
    """A solid of revolution about Z: profile is [(dz, r)] from bottom to top."""
    cx, cy, cz = centre
    secs = [((cx, cy, cz + dz), r * squash_y, r, 2.0) for dz, r in profile]
    b.add(*C.loft(secs, sides=sides, up_hint=(1, 0, 0)))


def membrane(b, root, outline, normal, thick=0.04):
    """A thin fan-shaped sheet from `root` through the outline points."""
    n = Vector(normal).normalized() * (thick / 2)
    r = Vector(root)
    pts = [Vector(p) for p in outline]
    verts = [tuple(r + n), tuple(r - n)]
    for p in pts:
        verts.append(tuple(p + n))
        verts.append(tuple(p - n))
    faces = []
    m = len(pts)
    for i in range(m - 1):
        a, c = 2 + 2 * i, 2 + 2 * (i + 1)
        faces.append((0, a, c))
        faces.append((1, c + 1, a + 1))
        faces.append((a, a + 1, c + 1, c))  # outer rim
    faces.append((0, 1, 3, 2))  # root edges
    last = 2 + 2 * (m - 1)
    faces.append((0, last, last + 1, 1))
    b.add(verts, faces)


def star(b, centre, r_out, r_in, depth, points=5):
    """A star in the XZ plane, extruded along Y, as two fans and a rim."""
    cx, cy, cz = centre
    ring = []
    for k in range(points * 2):
        a = math.pi / 2 + math.pi * k / points
        r = r_out if k % 2 == 0 else r_in
        ring.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    n = len(ring)
    verts = [(cx, cy - depth / 2, cz), (cx, cy + depth / 2, cz)]
    verts += [(x, cy - depth * 0.15, z) for x, z in ring]
    verts += [(x, cy + depth * 0.15, z) for x, z in ring]
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append((0, 2 + j, 2 + i))
        faces.append((1, 2 + n + i, 2 + n + j))
        faces.append((2 + i, 2 + j, 2 + n + j, 2 + n + i))
    b.add(verts, faces)


def eyes(prefix, at_x, centres, eye_r, pupil_r, glint_r, look=(0, -1, 0), pupil_shift=(0, 0, 0)):
    """Eye whites, pupils and glints for a pair of eyes (each one mesh)."""
    e, p, g = C.Builder(), C.Builder(), C.Builder()
    fwd = Vector(look).normalized()
    for c in centres:
        c = Vector(c)
        ball(e, tuple(c), eye_r[0], eye_r[1], eye_r[2], sides=8, rings=5)
        pc = c + fwd * (eye_r[1] * 0.75) + Vector(pupil_shift)
        ball(p, tuple(pc), pupil_r[0], pupil_r[1], pupil_r[2], sides=6, rings=4)
        gc = pc + fwd * (pupil_r[1] * 0.8) + Vector((-0.04, 0, 0.05))
        ball(g, tuple(gc), glint_r, glint_r * 0.6, glint_r, sides=6, rings=3)
    build(e, f"{prefix}_Eye", at_x, smooth=True)
    build(p, f"{prefix}_Pupil", at_x, smooth=True)
    build(g, f"{prefix}_Glint", at_x, smooth=True)


def build(builder, name, at_x, smooth=True):
    obj = builder.build(coll, name, mat=MAT, smooth=smooth)
    C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


def mirror(fn):
    for s in (-1, 1):
        fn(s)


# =====================================================================================
# Pixie: a little fairy in a leaf dress, pink hair in a bun, four glass wings and a
# star wand. About 4.9 tall.
# =====================================================================================
X = 0.0
legs, shoes, dress, arms, head, hair, wings, wand, wstar, blush = (C.Builder() for _ in range(10))

mirror(lambda s: tube(legs, [(s * 0.18, 0, 1.3), (s * 0.2, -0.06, 0.72), (s * 0.19, 0.02, 0.28)], [0.15, 0.12, 0.09]))
def _shoe(s):
    ball(shoes, (s * 0.19, -0.06, 0.16), 0.13, 0.24, 0.12, sides=8, rings=5)
    tube(shoes, [(s * 0.19, -0.26, 0.16), (s * 0.19, -0.38, 0.26), (s * 0.19, -0.36, 0.38)], [0.08, 0.05, 0.0], sides=6)
mirror(_shoe)

# leaf dress: bodice and a bell skirt with a petal hem
bell(dress, (0, 0, 1.15), [(0.0, 0.62), (0.25, 0.6), (0.55, 0.46), (0.85, 0.32), (1.15, 0.27), (1.45, 0.3), (1.6, 0.22), (1.68, 0.12)], sides=14)
for k in range(7):
    a = 2 * math.pi * k / 7 + 0.2
    base = Vector((0.5 * math.cos(a), 0.5 * math.sin(a), 1.4))
    tip = Vector((0.92 * math.cos(a), 0.92 * math.sin(a), 0.95))
    side = Vector((-math.sin(a), math.cos(a), 0)) * 0.26
    membrane(dress, tuple(base), [tuple(base + side), tuple((base + tip) / 2 + side * 1.1), tuple(tip), tuple((base + tip) / 2 - side * 1.1), tuple(base - side)],
             (math.cos(a), math.sin(a), 0.6), thick=0.06)

def _arm(s):
    hand_z = 2.62 if s > 0 else 2.18
    hand_y = -0.32 if s > 0 else -0.12
    tube(arms, [(s * 0.3, 0, 2.62), (s * 0.55, -0.08, 2.3), (s * 0.72, hand_y, hand_z)], [0.1, 0.085, 0.07])
    ball(arms, (s * 0.76, hand_y - 0.03, hand_z + 0.02), 0.1, 0.09, 0.11, sides=8, rings=5)
mirror(_arm)

# head with pointed ears and a small nose
ball(head, (0, 0, 3.32), 0.74, 0.7, 0.72, sides=12, rings=8)
mirror(lambda s: tube(head, [(s * 0.62, 0.05, 3.35), (s * 0.92, 0.12, 3.55), (s * 1.12, 0.2, 3.85)], [0.16, 0.09, 0.0], sides=6))
ball(head, (0, -0.7, 3.2), 0.07, 0.06, 0.06, sides=6, rings=4)
tube(head, [(0, 0, 2.55), (0, 0, 2.75)], [0.13, 0.15], sides=8)  # neck
mirror(lambda s: ball(blush, (s * 0.38, -0.58, 3.12), 0.13, 0.04, 0.07, sides=8, rings=4))

# hair: a cap over the back of the head, bangs, a bun and two curls
ball(hair, (0, 0.1, 3.48), 0.8, 0.74, 0.72, sides=12, rings=7)
for k, x in enumerate((-0.42, -0.14, 0.14, 0.42)):
    tube(hair, [(x * 1.1, -0.42, 3.98), (x * 1.15, -0.68, 3.8), (x * 1.2 + 0.05 * (k - 1.5), -0.74, 3.6)], [0.19, 0.16, 0.09], sides=7)
    ball(hair, (x * 1.2 + 0.05 * (k - 1.5), -0.74, 3.6), 0.09, sides=6, rings=4)
ball(hair, (0, 0.3, 4.32), 0.36, 0.34, 0.34, sides=10, rings=7)
mirror(lambda s: tube(hair, [(s * 0.62, 0.15, 3.2), (s * 0.7, 0.05, 2.85), (s * 0.6, -0.05, 2.62), (s * 0.66, -0.12, 2.5)], [0.16, 0.13, 0.08, 0.0], sides=6))

# four wings, upper pair large, lower pair small, angled back
def _wings(s):
    root = (s * 0.12, 0.28, 2.55)
    membrane(wings, root, [(s * 0.5, 0.6, 3.5), (s * 1.3, 0.85, 3.75), (s * 1.75, 0.95, 3.3), (s * 1.4, 0.85, 2.75), (s * 0.6, 0.55, 2.55)], (0, 1, 0.2), thick=0.04)
    membrane(wings, root, [(s * 0.5, 0.5, 2.25), (s * 1.25, 0.72, 2.05), (s * 1.3, 0.72, 1.6), (s * 0.7, 0.55, 1.75)], (0, 1, 0.1), thick=0.04)
mirror(_wings)

tube(wand, [(0.78, -0.36, 2.5), (0.95, -0.5, 3.05)], [0.035, 0.03], sides=6)
star(wstar, (1.0, -0.52, 3.22), 0.24, 0.1, 0.12)

for bld, n in ((legs, "Legs"), (shoes, "Shoes"), (dress, "Dress"), (arms, "Arms"), (head, "Head"), (hair, "Hair"),
               (wings, "Wings"), (wand, "Wand"), (wstar, "WandStar"), (blush, "Blush")):
    build(bld, f"Pixie_{n}", X)
eyes("Pixie", X, [(-0.27, -0.58, 3.36), (0.27, -0.58, 3.36)], (0.17, 0.1, 0.21), (0.11, 0.06, 0.14), 0.045)

# =====================================================================================
# Gnome: stout, blue tunic, belt with a gold buckle, long white beard, big nose and a
# tall red hat that bends back. About 5.2 tall.
# =====================================================================================
X = 6.0
boots, tunic, belt, buckle, hands, ghead, beard, hat = (C.Builder() for _ in range(8))

def _boot(s):
    ball(boots, (s * 0.38, -0.12, 0.2), 0.26, 0.42, 0.2, sides=10, rings=6)
    tube(boots, [(s * 0.38, -0.5, 0.18), (s * 0.4, -0.66, 0.3), (s * 0.38, -0.62, 0.44)], [0.14, 0.09, 0.02], sides=6)
    tube(boots, [(s * 0.36, 0.02, 0.3), (s * 0.34, 0.02, 0.65)], [0.2, 0.22], sides=8)
mirror(_boot)

bell(tunic, (0, 0.05, 0.55), [(0.0, 0.88), (0.2, 0.95), (0.6, 0.98), (1.0, 0.9), (1.35, 0.72), (1.6, 0.45), (1.72, 0.2)], sides=16, squash_y=0.88)
def _sleeve(s):
    tube(tunic, [(s * 0.72, 0, 1.95), (s * 1.0, -0.1, 1.55), (s * 1.08, -0.3, 1.15)], [0.22, 0.2, 0.2], sides=8)
mirror(_sleeve)
bell(belt, (0, 0.05, 1.0), [(0.0, 0.99), (0.2, 0.99)], sides=16, squash_y=0.88)
buckle.add(*C.box((0, -0.9, 1.1), (0.2, 0.05, 0.15)))

mirror(lambda s: ball(hands, (s * 1.1, -0.36, 1.0), 0.19, 0.18, 0.2, sides=8, rings=6))
ball(ghead, (0, -0.05, 2.5), 0.66, 0.62, 0.62, sides=12, rings=8)
ball(ghead, (0, -0.72, 2.42), 0.24, 0.22, 0.22, sides=10, rings=6)  # nose
mirror(lambda s: ball(ghead, (s * 0.64, -0.02, 2.5), 0.1, 0.14, 0.18, sides=6, rings=4))  # ears

# beard: a full teardrop under the nose, plus moustache curls and eyebrows
bell(beard, (0, -0.42, 1.05), [(0.0, 0.02), (0.25, 0.22), (0.6, 0.48), (0.95, 0.6), (1.25, 0.62), (1.45, 0.55)], sides=12, squash_y=0.6)
mirror(lambda s: tube(beard, [(s * 0.1, -0.78, 2.26), (s * 0.38, -0.74, 2.2), (s * 0.58, -0.62, 2.3), (s * 0.62, -0.55, 2.45)], [0.1, 0.1, 0.07, 0.0], sides=6))
mirror(lambda s: tube(beard, [(s * 0.12, -0.6, 2.86), (s * 0.42, -0.56, 2.9)], [0.06, 0.04], sides=5))

# hat: a brim roll and a cone that bends back to a round tip
bell(hat, (0, -0.02, 2.78), [(0.0, 0.7), (0.12, 0.72), (0.2, 0.62)], sides=16)
hat.add(*C.cone_along([(0, 0, 2.9), (0, 0.05, 3.5), (0, 0.2, 4.05), (0, 0.48, 4.5), (0, 0.85, 4.8)], [0.62, 0.48, 0.32, 0.18, 0.08], sides=12))
ball(hat, (0, 0.92, 4.82), 0.12, sides=8, rings=5)

for bld, n in ((boots, "Boots"), (tunic, "Tunic"), (belt, "Belt"), (buckle, "Buckle"), (hands, "Hands"),
               (ghead, "Head"), (beard, "Beard"), (hat, "Hat")):
    build(bld, f"Gnome_{n}", X, smooth=n != "Buckle")
eyes("Gnome", X, [(-0.24, -0.55, 2.66), (0.24, -0.55, 2.66)], (0.12, 0.07, 0.13), (0.08, 0.05, 0.09), 0.03)

# =====================================================================================
# Imp: a squat red devil with a big head, cream horns, bat wings, a grin with fangs and
# a spade-tipped tail. About 3.7 tall, 4.1 across the wings.
# =====================================================================================
X = 12.0
ilegs, feet, ibody, belly, iarms, ihead, horns, mouth, fangs, iwings, tail, spade = (C.Builder() for _ in range(12))

def _leg(s):
    tube(ilegs, [(s * 0.32, 0.05, 1.0), (s * 0.42, -0.15, 0.62), (s * 0.36, 0.1, 0.32), (s * 0.34, -0.02, 0.12)], [0.2, 0.15, 0.11, 0.09], sides=8)
    ball(feet, (s * 0.34, -0.18, 0.1), 0.16, 0.26, 0.1, sides=8, rings=5)
    for k in (-1, 0, 1):
        tube(feet, [(s * 0.34 + k * 0.09, -0.38, 0.08), (s * 0.34 + k * 0.11, -0.52, 0.04)], [0.045, 0.0], sides=5)
mirror(_leg)
tube(tail, [(0, 0.45, 0.85), (0.1, 0.85, 0.65), (0.35, 1.2, 0.8), (0.55, 1.4, 1.15), (0.6, 1.45, 1.45)], [0.11, 0.09, 0.07, 0.06, 0.05], sides=6)
membrane(spade, (0.6, 1.45, 1.42), [(0.42, 1.43, 1.55), (0.45, 1.45, 1.8), (0.6, 1.47, 1.98), (0.75, 1.45, 1.8), (0.78, 1.43, 1.55)], (0, 1, 0), thick=0.07)

bell(ibody, (0, 0.05, 0.75), [(0.0, 0.3), (0.2, 0.55), (0.55, 0.62), (0.9, 0.52), (1.2, 0.36), (1.35, 0.22)], sides=12, squash_y=0.85)
bell(belly, (0, -0.24, 0.95), [(0.0, 0.1), (0.15, 0.34), (0.5, 0.4), (0.8, 0.3), (0.95, 0.08)], sides=10, squash_y=0.55)

def _arm(s):
    tube(iarms, [(s * 0.45, 0, 1.85), (s * 0.78, -0.15, 1.55), (s * 0.82, -0.35, 1.25)], [0.13, 0.1, 0.09], sides=7)
    ball(iarms, (s * 0.83, -0.4, 1.18), 0.12, 0.11, 0.12, sides=7, rings=5)
    for k in (-1, 0, 1):
        tube(iarms, [(s * 0.83 + k * 0.06, -0.48, 1.12), (s * 0.85 + k * 0.08, -0.56, 1.0)], [0.035, 0.0], sides=4)
mirror(_arm)

ball(ihead, (0, -0.02, 2.62), 0.8, 0.72, 0.72, sides=12, rings=8)
ball(ihead, (0, -0.42, 2.32), 0.5, 0.36, 0.3, sides=12, rings=6)  # cheeks and jaw
mirror(lambda s: membrane(ihead, (s * 0.7, 0.0, 2.68), [(s * 0.85, -0.06, 2.95), (s * 1.3, 0.0, 3.05), (s * 0.95, 0.05, 2.55)], (0, 1, 0), thick=0.08))
mirror(lambda s: tube(horns, [(s * 0.38, -0.05, 3.18), (s * 0.55, 0.0, 3.5), (s * 0.58, 0.12, 3.78), (s * 0.48, 0.28, 3.92)], [0.14, 0.11, 0.07, 0.0], sides=7))
mirror(lambda s: tube(mouth, [(s * 0.14, -0.74, 3.0), (s * 0.44, -0.62, 3.08)], [0.05, 0.03], sides=5))  # brows
# grin: a curved dark slot with two fangs
pts = [(x, -0.78 + 0.25 * x * x, 2.2 + 0.35 * x * x) for x in (-0.36, -0.24, -0.12, 0.0, 0.12, 0.24, 0.36)]
tube(mouth, pts, [0.03, 0.06, 0.07, 0.075, 0.07, 0.06, 0.03], sides=6)
mirror(lambda s: tube(fangs, [(s * 0.14, -0.8, 2.2), (s * 0.15, -0.82, 2.08)], [0.045, 0.0], sides=5))

def _wing(s):
    shoulder = Vector((s * 0.25, 0.42, 1.85))
    elbow = Vector((s * 0.95, 0.65, 2.45))
    tips = [Vector((s * 1.6, 0.85, 2.75)), Vector((s * 2.0, 0.9, 2.2)), Vector((s * 1.95, 0.88, 1.6)), Vector((s * 1.5, 0.78, 1.2))]
    tube(iwings, [tuple(shoulder), tuple(elbow)], [0.07, 0.06], sides=5)
    for t in tips:
        tube(iwings, [tuple(elbow), tuple(t)], [0.045, 0.015], sides=4)
    # membrane between the fingers, scalloped toward the body
    outline = [tuple(tips[0])]
    for a, b2 in zip(tips, tips[1:]):
        mid = (a + b2) / 2 + (elbow - (a + b2) / 2) * 0.28
        outline += [tuple(mid), tuple(b2)]
    outline.append(tuple(shoulder + Vector((s * 0.35, 0.1, -0.45))))
    membrane(iwings, tuple(elbow), outline, (0, 1, 0.1), thick=0.035)
mirror(_wing)

for bld, n in ((ilegs, "Legs"), (feet, "Feet"), (ibody, "Body"), (belly, "Belly"), (iarms, "Arms"), (ihead, "Head"),
               (horns, "Horns"), (mouth, "Mouth"), (fangs, "Fangs"), (iwings, "Wings"), (tail, "Tail"), (spade, "TailTip")):
    build(bld, f"Imp_{n}", X)
eyes("Imp", X, [(-0.3, -0.6, 2.78), (0.3, -0.6, 2.78)], (0.19, 0.1, 0.17), (0.1, 0.06, 0.13), 0.04)

# =====================================================================================
# Will-o'-the-Wisp: a living blue flame with a bright core and two flickering arms,
# rising from a mossy stone, with sparks drifting around it. About 4.6 tall.
# =====================================================================================
X = 18.0
rng = random.Random(5)
stone, moss, flame_o, flame_m, flame_i, tongues, core, sparks = (C.Builder() for _ in range(8))

# a lumpy stone: a squashed ellipsoid with jittered vertices, made by hand
secs = []
for k in range(6):
    a = -math.pi / 2 + math.pi * k / 5
    s = max(math.cos(a), 0.05)
    secs.append(((0, 0, 0.3 + 0.3 * math.sin(a)), 0.78 * s, 0.92 * s, 2.4))
v, f = C.loft(secs, sides=10, up_hint=(1, 0, 0))
v = [(x + rng.uniform(-0.05, 0.05), y + rng.uniform(-0.05, 0.05), max(z + rng.uniform(-0.04, 0.04), 0.0)) for x, y, z in v]
stone.add(v, f)
for k in range(5):
    a = rng.uniform(0, 2 * math.pi)
    r = rng.uniform(0.35, 0.7)
    ball(moss, (r * math.cos(a), r * math.sin(a), 0.5 + 0.08 * (0.7 - r)), 0.28, 0.24, 0.08, sides=7, rings=4)


def flame(b, base_z, height, radius, lean, twist, sides=12, belly=0.42):
    """A flame: a round bulb at the bottom drawn up into a curling tip."""
    rings = 10
    secs = []
    for k in range(rings + 1):
        t = k / rings
        if t <= belly:
            u = (belly - t) / belly
            r = radius * math.sqrt(max(1 - u * u, 0.0))
        else:
            r = radius * (1 - (t - belly) / (1 - belly)) ** 1.4
        r = max(r, 0.02)
        x = lean[0] * t ** 2.2 + 0.1 * math.sin(t * math.pi * 2.2 + twist) * t
        y = lean[1] * t ** 2.2
        secs.append(((x, y, base_z + height * t), r, r * 0.92, 2.0))
    b.add(*C.loft(secs, sides=sides, up_hint=(1, 0, 0)))


flame(flame_o, 0.5, 4.05, 1.0, (0.3, 0.2), 0.0)
flame(flame_m, 0.8, 3.35, 0.76, (0.38, 0.12), 1.2)
flame(flame_i, 1.15, 2.7, 0.46, (0.42, 0.05), 2.3)
for dx, z0, h, r, lean in ((-0.45, 2.0, 1.9, 0.34, (-0.55, 0.1)), (0.55, 2.2, 1.6, 0.3, (0.5, 0.15)), (-0.1, 2.6, 1.55, 0.28, (-0.2, 0.3))):
    sub = C.Builder()  # a smaller flame licking up beside the main one
    flame(sub, z0, h, r, lean, dx * 3, sides=8, belly=0.3)
    tongues.add([(x + dx, y, z) for x, y, z in sub.verts], sub.faces)
mirror(lambda s: tube(tongues, [(s * 0.7, -0.1, 1.7), (s * 1.0, -0.2, 2.05), (s * 1.08, -0.15, 2.45), (s * 0.95, -0.1, 2.75)], [0.22, 0.2, 0.13, 0.0], sides=8))
ball(core, (0, -0.05, 2.0), 0.48, 0.44, 0.52, sides=10, rings=7)
for k in range(6):
    a = 2 * math.pi * k / 6 + rng.uniform(-0.3, 0.3)
    r = rng.uniform(1.05, 1.35)
    ball(sparks, (r * math.cos(a), r * math.sin(a), rng.uniform(1.4, 3.9)), 0.08, sides=6, rings=4)

for bld, n in ((stone, "Stone"), (moss, "Moss"), (flame_o, "FlameOuter"), (flame_m, "FlameMid"), (flame_i, "FlameInner"),
               (tongues, "Tongues"), (core, "Core"), (sparks, "Sparks")):
    build(bld, f"Wisp_{n}", X, smooth=n not in ("Stone",))
eyes("Wisp", X, [(-0.27, -0.86, 2.2), (0.27, -0.86, 2.2)], (0.14, 0.08, 0.16), (0.09, 0.05, 0.11), 0.035)

bpy.context.view_layer.update()
totals = {}
for o in coll.objects:
    unit = o.name.split("_")[0]
    totals[unit] = totals.get(unit, 0) + C.triangle_count(o)
print(totals)
