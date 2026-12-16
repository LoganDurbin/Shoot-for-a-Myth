"""Shot circles: one themed floor pad per stage, laid over each ShotSpot marker.

Origin at the pad's bottom centre; the pad lies flat (Blender Z up), about 6 studs
across and 0.15-0.3 thick, so it sits just above the path. Each pad is split by
material so Studio can give each part its own colour and material:

- Court (x 0): CourtPadRing (white), CourtPadBall (orange), CourtPadSeams (dark),
  CourtPadGlow (neon edge).
- Forest (x 8): ForestPadStone (slate slabs and centre), ForestPadMoss (moss clumps),
  ForestPadRunes (neon rune ring and glyphs).
- Volcano (x 16): VolcanoPadRock (basalt disc with a raised lip), VolcanoPadLava
  (neon pool and radial veins), VolcanoPadShards (obsidian shards on the rim).

A new stage adds its own pad here with the same size and origin.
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

coll = C.fresh_collection("SFAM_SpotPads")
MAT = C.flat_material("SFAM_PadPreview", (0.7, 0.7, 0.7))


def prism(poly, z0, z1):
    """A convex polygon (list of (x, y), counter-clockwise) extruded from z0 to z1."""
    n = len(poly)
    verts = [(x, y, z0) for x, y in poly] + [(x, y, z1) for x, y in poly]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return verts, faces


def sector(r0, r1, a0, a1, z0, z1, steps=4, jitter=None):
    """An annular sector (a0..a1 radians) as a closed solid; z1 may vary per corner via jitter."""
    outer = [(r1 * math.cos(a0 + (a1 - a0) * k / steps), r1 * math.sin(a0 + (a1 - a0) * k / steps)) for k in range(steps + 1)]
    inner = [(r0 * math.cos(a0 + (a1 - a0) * k / steps), r0 * math.sin(a0 + (a1 - a0) * k / steps)) for k in range(steps + 1)]
    ring = outer + list(reversed(inner))
    n = len(ring)
    tops = [z1 + (jitter() if jitter else 0.0) for _ in range(n)]
    verts = [(x, y, z0) for x, y in ring] + [(x, y, tops[i]) for i, (x, y) in enumerate(ring)]
    faces = []
    m = steps + 1
    for k in range(steps):  # top and bottom as quads between the outer and inner arcs
        o0, o1 = k, k + 1
        i0, i1 = n - 1 - k, n - 2 - k
        faces.append((n + o0, n + o1, n + i1, n + i0))
        faces.append((o0, i0, i1, o1))
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return verts, faces


def annulus(r0, r1, z0, z1, sides=32):
    return sector(r0, r1, 0.0, 2 * math.pi, z0, z1, steps=sides)


def disc(r, z0, z1, sides=32, wobble=0.0, rng=None):
    poly = []
    for k in range(sides):
        a = 2 * math.pi * k / sides
        rr = r + (rng.uniform(-wobble, wobble) if wobble else 0.0)
        poly.append((rr * math.cos(a), rr * math.sin(a)))
    return prism(poly, z0, z1)


def strip(p0, p1, width, z0, z1):
    """A flat bar from p0 to p1 (2D)."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    ln = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / ln * width / 2, dx / ln * width / 2
    poly = [(p0[0] - nx, p0[1] - ny), (p1[0] - nx, p1[1] - ny), (p1[0] + nx, p1[1] + ny), (p0[0] + nx, p0[1] + ny)]
    return prism(poly, z0, z1)


def build(builder, name, at_x):
    obj = builder.build(coll, name, mat=MAT)
    C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


# --- Court: a basketball medallion -------------------------------------------------
ring, ball, seams, glow = C.Builder(), C.Builder(), C.Builder(), C.Builder()
ring.add(*annulus(2.25, 2.75, 0.0, 0.12, sides=40))
ball.add(*disc(2.25, 0.0, 0.1, sides=40))
SEAM_W, ST = 0.12, (0.1, 0.13)
seams.add(*strip((-2.2, 0.0), (2.2, 0.0), SEAM_W, *ST))
seams.add(*strip((0.0, -2.2), (0.0, 2.2), SEAM_W, *ST))
for side in (-1, 1):  # the two curved seams, as short strips along a circle arc
    cx, rr = side * 3.1, 2.35
    pts = []
    for k in range(9):
        a = math.radians(180 - 48 + 96 * k / 8) if side > 0 else math.radians(-48 + 96 * k / 8)
        pts.append((cx + rr * math.cos(a), rr * math.sin(a)))
    for p0, p1 in zip(pts, pts[1:]):
        seams.add(*strip(p0, p1, SEAM_W, *ST))
glow.add(*annulus(2.75, 3.0, 0.0, 0.05, sides=40))
for b, n in ((ring, "CourtPadRing"), (ball, "CourtPadBall"), (seams, "CourtPadSeams"), (glow, "CourtPadGlow")):
    build(b, n, 0.0)

# --- Forest: a ring of carved slabs with glowing runes -------------------------------
rng = random.Random(7)
stone, moss, runes = C.Builder(), C.Builder(), C.Builder()
SLABS = 8
gap = math.radians(5)
for k in range(SLABS):
    a0 = 2 * math.pi * k / SLABS + gap / 2
    a1 = 2 * math.pi * (k + 1) / SLABS - gap / 2
    stone.add(*sector(1.75, 2.95, a0, a1, 0.0, 0.2, steps=3, jitter=lambda: rng.uniform(-0.04, 0.04)))
    mid = (a0 + a1) / 2
    # a rune glyph: a stem and two ticks, radial, on top of the slab
    cx, cy = 2.35 * math.cos(mid), 2.35 * math.sin(mid)
    rx, ry = math.cos(mid), math.sin(mid)
    tx, ty = -ry, rx
    runes.add(*strip((cx - rx * 0.35, cy - ry * 0.35), (cx + rx * 0.35, cy + ry * 0.35), 0.08, 0.17, 0.25))
    s = 1 if k % 2 else -1
    runes.add(*strip((cx + rx * 0.1, cy + ry * 0.1), (cx + rx * 0.1 + tx * 0.25 * s, cy + ry * 0.1 + ty * 0.25 * s), 0.07, 0.17, 0.25))
    runes.add(*strip((cx - rx * 0.15, cy - ry * 0.15), (cx - rx * 0.15 - tx * 0.22 * s, cy - ry * 0.15 - ty * 0.22 * s), 0.07, 0.17, 0.25))
    # moss in every other gap and on the outer edge
    if k % 2 == 0:
        ga = 2 * math.pi * k / SLABS
        moss.add(*C.loft([((2.4 * math.cos(ga), 2.4 * math.sin(ga), 0.0), 0.35, 0.22, 2.0),
                          ((2.4 * math.cos(ga), 2.4 * math.sin(ga), 0.24), 0.25, 0.16, 2.0)], sides=7, up_hint=(1, 0, 0)))
    ea = mid + rng.uniform(-0.2, 0.2)
    moss.add(*C.loft([((2.9 * math.cos(ea), 2.9 * math.sin(ea), 0.0), 0.3, 0.2, 2.0),
                      ((2.9 * math.cos(ea), 2.9 * math.sin(ea), 0.16), 0.18, 0.12, 2.0)], sides=6, up_hint=(1, 0, 0)))
stone.add(*disc(1.55, 0.0, 0.16, sides=24))
runes.add(*annulus(1.1, 1.3, 0.15, 0.2, sides=32))
runes.add(*disc(0.22, 0.15, 0.2, sides=12))
for b, n in ((stone, "ForestPadStone"), (moss, "ForestPadMoss"), (runes, "ForestPadRunes")):
    build(b, n, 8.0)

# --- Volcano: a basalt disc with a lava pool, veins and obsidian shards --------------
rng = random.Random(11)
rock, lava, shards = C.Builder(), C.Builder(), C.Builder()
rock.add(*disc(2.45, 0.0, 0.18, sides=28, wobble=0.06, rng=rng))
LIP = 14
for k in range(LIP):  # a broken lip of rough blocks
    a0 = 2 * math.pi * k / LIP + math.radians(2)
    a1 = 2 * math.pi * (k + 1) / LIP - math.radians(2)
    rock.add(*sector(2.4, 3.0, a0, a1, 0.0, 0.3, steps=2, jitter=lambda: rng.uniform(-0.06, 0.05)))
lava.add(*disc(0.95, 0.1, 0.21, sides=20))
VEINS = 7
for k in range(VEINS):
    a = 2 * math.pi * k / VEINS + rng.uniform(-0.15, 0.15)
    r, pts = 0.9, []
    while r < 2.35:
        a += rng.uniform(-0.18, 0.18)
        pts.append((r * math.cos(a), r * math.sin(a)))
        r += rng.uniform(0.3, 0.45)
    pts.append((2.4 * math.cos(a), 2.4 * math.sin(a)))
    for i, (p0, p1) in enumerate(zip(pts, pts[1:])):
        lava.add(*strip(p0, p1, 0.16 - 0.015 * i, 0.12, 0.2))
for k in range(6):  # obsidian shards leaning outward from the lip
    a = 2 * math.pi * (k + 0.5) / 6 + rng.uniform(-0.2, 0.2)
    base = (2.75 * math.cos(a), 2.75 * math.sin(a), 0.1)
    tip = (3.05 * math.cos(a), 3.05 * math.sin(a), 0.55 + rng.uniform(0.0, 0.3))
    shards.add(*C.cone_along([base, tip], [0.2, 0.0], sides=4))
for b, n in ((rock, "VolcanoPadRock"), (lava, "VolcanoPadLava"), (shards, "VolcanoPadShards")):
    build(b, n, 16.0)

bpy.context.view_layer.update()
report = {o.name: C.triangle_count(o) for o in coll.objects}
print(report, "total", sum(report.values()))
