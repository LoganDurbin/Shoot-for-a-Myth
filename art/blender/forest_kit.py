"""Enchanted Forest kit: trees, the Elder Oak, standing stones, mushrooms, the Moonwell,
hedges and the archway pillars.

One GLB, several MeshParts, copied (and scaled) in Studio:
- Trees: TreeTrunkA/TreeCanopyA, TreeTrunkB/TreeCanopyB (Wood, Grass). Build height about
  35 (trunk to the canopy about 25); Studio scales each copy to the old tree's size.
- Elder Oak: OakTrunk (Wood), OakCanopy (Grass). The face side is +X (toward the path).
- Mossy Stones: StandingStone (Slate), StoneMoss (Grass), StoneRunes (Neon). Broad faces
  along +-Y, runes on both.
- Mushrooms: MushroomStemsA/MushroomCapsA (5 mushrooms), MushroomStemsB/MushroomCapsB (3),
  FairyStems/FairyCapsA/FairyCapsB (the ring of 12 around a spot, radius 5.5; the two cap
  meshes alternate so they can take two colours).
- Moonwell: WellStone (Cobblestone), WellWater (Neon), WellWood (posts, beam, crank,
  bucket), WellRoof (WoodPlanks shingles). Roof ridge along X.
- Hedge: HedgeSegment (Grass), 3 x 6 x 26 along Y; end hedges are scaled copies.
- Archway: ForestPillar (Cobblestone, 43 tall, top under the lintel), ForestPillarIvy (Grass).

Features are laid out apart along X in Blender; each one's origin is its base centre.
"""

import importlib
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

coll = C.fresh_collection("SFAM_ForestKit")
M = {
    "wood": C.flat_material("SFAM_Bark", (0.16, 0.09, 0.05)),
    "leaf": C.flat_material("SFAM_Leaf", (0.12, 0.3, 0.1)),
    "stone": C.flat_material("SFAM_MossStone", (0.3, 0.32, 0.29)),
    "moss": C.flat_material("SFAM_Moss", (0.18, 0.38, 0.12)),
    "glow": C.flat_material("SFAM_Glow", (0.5, 1.0, 0.7)),
    "stem": C.flat_material("SFAM_Stem", (0.9, 0.86, 0.75)),
    "cap": C.flat_material("SFAM_Cap", (0.45, 0.85, 1.0)),
    "cap2": C.flat_material("SFAM_Cap2", (0.78, 0.47, 1.0)),
    "water": C.flat_material("SFAM_Water", (0.6, 0.85, 1.0)),
    "plank": C.flat_material("SFAM_Plank", (0.27, 0.19, 0.13)),
}


def voronoi(name, size, cracks=True):
    tex = bpy.data.textures.get(name) or bpy.data.textures.new(name, "VORONOI")
    tex.distance_metric = "DISTANCE"
    tex.color_mode = "INTENSITY"
    if cracks:  # F2 - F1: raised cells with sunken borders (leaf clumps, stone)
        tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = -1.0, 1.0, 0.0, 0.0
        tex.noise_intensity = 2.5
    else:
        tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = 1.0, 0.0, 0.0, 0.0
        tex.noise_intensity = 1.0
    tex.noise_scale = size
    return tex


def carve(obj, levels, strength, size, simple=True, cracks=True):
    if levels:
        sub = obj.modifiers.new("Subdivision", "SUBSURF")
        sub.subdivision_type = "SIMPLE" if simple else "CATMULL_CLARK"
        sub.levels = levels
        sub.render_levels = levels
    disp = obj.modifiers.new("Carve", "DISPLACE")
    disp.texture = voronoi(f"SFAM_Forest_{size}_{cracks}", size, cracks)
    disp.texture_coords = "OBJECT"
    disp.strength = strength
    disp.mid_level = 0.35


def build(builder, name, mat, at_x, smooth=False, normals=True):
    obj = builder.build(coll, name, mat=M[mat], smooth=smooth)
    if normals:
        C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


def skin_at(name, points, edges, mat, at_x, subdiv=1):
    obj = C.skin_object(coll, name, points, edges, root=0, subdiv=subdiv, mat=M[mat])
    obj.location.x = at_x
    return obj


def icosphere(subdiv):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    verts = [v.co.normalized() for v in bm.verts]
    faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return verts, faces


def canopy(centre, blobs, subdiv=4, flatten=0.55):
    """One closed shell around the union of spheres, seen from `centre`.

    Every blob must overlap the centre's line of sight (a ray from the centre has to
    leave through the union), which holds when the blobs overlap each other around it.
    The underside is flattened, as tree crowns are.
    """
    dirs, faces = icosphere(subdiv)
    c = Vector(centre)
    verts = []
    for d in dirs:
        best = 0.0
        for bc, r in blobs:
            oc = c - Vector(bc)
            b = oc.dot(d)
            disc = b * b - (oc.dot(oc) - r * r)
            if disc >= 0.0:
                best = max(best, -b + math.sqrt(disc))
        best = max(best, 1.5)
        p = d * best
        if p.z < 0:
            p.z *= flatten
        verts.append(c + p)
    return verts, faces


def tree_skin(points, edges, rng, roots, root_r, base_r):
    """Adds a root flare to a trunk skeleton (vertex 0 is the trunk base)."""
    pts = list(points)
    eds = list(edges)
    below = len(pts)
    pts.append((0, 0, -0.6, base_r * 1.05))
    eds.append((0, below))
    for k in range(roots):
        a = 2 * math.pi * (k + rng.uniform(-0.2, 0.2)) / roots
        mid = len(pts)
        pts.append((math.cos(a) * root_r * 0.5, math.sin(a) * root_r * 0.5, 0.25, base_r * 0.42))
        pts.append((math.cos(a) * root_r, math.sin(a) * root_r, -0.35, base_r * 0.2))
        eds.append((0, mid))
        eds.append((mid, mid + 1))
    return pts, eds


rng = random.Random(7)

# --- Trees (x = 0 and x = 20) -------------------------------------------------------
# Tree A: a broad crown on a straight trunk with three limbs.
pts = [
    (0, 0, 0.8, 1.45),
    (0.3, 0.2, 8, 1.2),
    (0.7, -0.2, 15, 1.0),
    (0.9, 0.0, 20, 0.85),
    (-3.2, 1.0, 24.0, 0.45),
    (4.0, -1.2, 23.5, 0.45),
    (0.6, 3.2, 25.0, 0.4),
    (1.2, -0.4, 26.0, 0.5),
]
eds = [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (3, 6), (3, 7)]
pts, eds = tree_skin(pts, eds, rng, 5, 3.2, 1.45)
carve(skin_at("TreeTrunkA", pts, eds, "wood", 0.0), 0, 0.25, 0.6)
cb = C.Builder()
cb.add(*canopy((0.6, 0, 26.5), [((0.6, 0, 27), 6.5), ((-4, 1, 25), 4.8), ((5, -1.2, 24.8), 4.8),
                                ((0.4, 4.2, 26.5), 4.6), ((1.2, -4.2, 27.5), 4.6), ((0.6, 0.2, 30.5), 4.6)]))
co = build(cb, "TreeCanopyA", "leaf", 0.0, smooth=True, normals=False)
carve(co, 0, 1.4, 1.7)

# Tree B: a leaning trunk that forks, with a two-tier crown.
pts = [
    (0, 0, 0.8, 1.35),
    (-0.6, 0.3, 7, 1.15),
    (-0.8, 0.6, 13, 0.95),
    (-2.6, 1.0, 19, 0.6),
    (1.6, 0.0, 21, 0.62),
    (-3.6, 1.4, 24.5, 0.38),
    (2.6, -0.6, 27.5, 0.4),
]
eds = [(0, 1), (1, 2), (2, 3), (2, 4), (3, 5), (4, 6)]
pts, eds = tree_skin(pts, eds, rng, 4, 3.0, 1.35)
carve(skin_at("TreeTrunkB", pts, eds, "wood", 20.0), 0, 0.25, 0.6)
cb = C.Builder()
cb.add(*canopy((0, 0.4, 25), [((-3.2, 1.2, 23.5), 5.2), ((2.2, -0.4, 27.5), 5.0), ((0, 0.3, 25), 4.5),
                              ((-0.6, 3.8, 24.5), 4.0), ((0.4, -3.4, 26), 4.2), ((-0.4, 0.6, 30.5), 4.0)]))
co = build(cb, "TreeCanopyB", "leaf", 20.0, smooth=True, normals=False)
carve(co, 0, 1.4, 1.7)

# --- Elder Oak (x = 40): face side +X ---------------------------------------------
# Five limbs leave the trunk at about z 22 and climb into the crown (its underside is
# about z 30-33), each forking once inside it, so no leaves float above bare stubs.
pts = [
    (0, 0, 1.2, 3.6),
    (0.2, 0, 8, 3.3),
    (0.0, 0.2, 15, 3.0),
    (0.3, 0.0, 21, 2.7),  # 3: the crown of the trunk, where the limbs part
]
eds = [(0, 1), (1, 2), (2, 3)]
LIMBS = [  # (mid point, radius), (tip inside the crown, radius), (fork tip, radius)
    (((4.5, 3.0, 27.0), 1.5), ((8.5, 6.0, 34.5), 0.8), ((11.0, 2.0, 35.5), 0.5)),
    (((4.5, -3.5, 26.5), 1.5), ((9.0, -7.0, 34.0), 0.8), ((5.0, -9.5, 36.0), 0.5)),
    (((-4.0, -3.0, 27.5), 1.5), ((-7.5, -6.5, 35.0), 0.8), ((-9.5, -2.0, 36.0), 0.5)),
    (((-3.5, 3.5, 28.0), 1.4), ((-6.0, 6.5, 37.0), 0.75), ((-1.0, 8.0, 38.0), 0.5)),
    (((0.8, 0.3, 29.0), 1.6), ((1.5, 0.5, 38.5), 0.9), ((4.0, -2.5, 40.0), 0.55)),
]
for (m, mr), (t, tr), (f, fr) in LIMBS:
    i = len(pts)
    pts += [(*m, mr), (*t, tr), (*f, fr)]
    eds += [(3, i), (i, i + 1), (i, i + 2)]
pts, eds = tree_skin(pts, eds, rng, 7, 7.0, 3.6)
oak = skin_at("OakTrunk", pts, eds, "wood", 40.0, subdiv=1)
carve(oak, 0, 0.35, 0.9)
cb = C.Builder()
cb.add(*canopy((1.5, 0, 36), [((0, 0, 36), 9.0), ((8, 6, 38), 8.0), ((-6, -6, 35), 9.0), ((9, -7, 37), 7.0),
                              ((-4, 4, 40), 9.0), ((2, 0, 41), 8.0)], subdiv=5))
co = build(cb, "OakCanopy", "leaf", 40.0, smooth=True, normals=False)
carve(co, 0, 1.8, 2.2)

# --- Mossy Stones (x = 60) ----------------------------------------------------------
H = 7.0


def stone_half(z):
    t = z / H
    return 1.2 - 0.25 * t, 0.8 - 0.22 * t


secs = []
for i in range(8):
    z = H * i / 7
    w, d = stone_half(z)
    if i == 7:
        w, d = w * 0.7, d * 0.75
    secs.append(((rng.uniform(-0.05, 0.05), 0, z), w, d, 4.0))
sb = C.Builder()
sb.add(*C.loft(secs, sides=16, up_hint=(0, 1, 0)))
so = build(sb, "StandingStone", "stone", 60.0)
carve(so, 1, 0.18, 0.7)

mb = C.Builder()  # moss cap over the top and a mossy collar at the foot
cap_secs = []
for z, k in ((5.6, 1.06), (6.3, 1.1), (H * 0.98, 0.85), (H + 0.25, 0.4)):
    w, d = stone_half(min(z, H))
    cap_secs.append(((0, 0, z), w * k + 0.05, d * k + 0.05, 3.0))
mb.add(*C.loft(cap_secs, sides=16, up_hint=(0, 1, 0)))
mb.add(*C.loft([((0, 0, -0.1), 1.55, 1.15, 2.6), ((0, 0, 0.45), 1.38, 1.0, 2.6), ((0, 0, 0.8), 1.22, 0.86, 3.0)],
               sides=16, up_hint=(0, 1, 0), cap_start=False, cap_end=False))
mo = build(mb, "StoneMoss", "moss", 60.0)
carve(mo, 1, 0.25, 0.5, simple=False)

rb = C.Builder()  # three glyphs stacked on each broad face


def stroke(face_y, x0, z0, x1, z1, width=0.09):
    p0, p1 = Vector((x0, 0, z0)), Vector((x1, 0, z1))
    along = (p1 - p0).normalized()
    side = Vector((-along.z, 0, along.x)) * width
    zmid = (z0 + z1) / 2
    _, d = stone_half(zmid)
    y = math.copysign(d + 0.16, face_y)
    quad = [p0 - side, p1 - side, p1 + side, p0 + side]
    v = [(q.x, y, q.z) for q in quad] + [(q.x, y - math.copysign(0.2, face_y), q.z) for q in quad]
    f = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    if face_y < 0:
        f = [tuple(reversed(x)) for x in f]
    rb.add(v, f)


GLYPHS = [
    [(-0.3, 0, 0.3, 0), (0, 0, 0, 0.7), (-0.3, 0.7, 0.3, 0.7)],
    [(-0.3, 0, 0, 0.7), (0, 0.7, 0.3, 0), (-0.2, 0.3, 0.2, 0.3)],
    [(0, 0, 0, 0.7), (0, 0.45, 0.3, 0.7), (0, 0.25, -0.3, 0.0)],
]
for face in (-1, 1):
    for gi, glyph in enumerate(GLYPHS):
        zb = 1.6 + gi * 1.25
        for x0, z0, x1, z1 in glyph:
            stroke(face, x0, zb + z0, x1, zb + z1)
build(rb, "StoneRunes", "glow", 60.0, normals=False)

# --- Mushrooms (x = 70, 76, 90) -----------------------------------------------------


def mushroom(stems, caps, x, y, h, r, lean=(0, 0)):
    top = Vector((x + lean[0], y + lean[1], h))
    base = Vector((x, y, -0.2))
    mid = (base + top) / 2 + Vector((lean[0] * 0.2, lean[1] * 0.2, 0))
    sr = max(0.12, r * 0.22)
    stems.add(*C.cone_along([tuple(base), tuple(mid), tuple(top)], [sr * 1.25, sr, sr * 0.85], sides=6))
    secs = []
    for dz, k in ((-0.18, 0.35), (-0.12, 1.0), (0.12, 0.98), (0.38, 0.78), (0.55, 0.42), (0.6, 0.08)):
        secs.append(((top.x, top.y, top.z + dz * r), r * k, r * k, 2.0))
    caps.add(*C.loft(secs, sides=12, up_hint=(0, 1, 0)))


st, cp = C.Builder(), C.Builder()
for x, y, h, r in ((0, 0, 2.2, 1.05), (0.9, 0.7, 1.5, 0.75), (-0.8, 0.5, 1.2, 0.6), (0.3, -0.9, 1.0, 0.55), (-0.6, -0.6, 0.7, 0.4)):
    mushroom(st, cp, x, y, h, r, lean=(x * 0.25, y * 0.25))
build(st, "MushroomStemsA", "stem", 70.0, smooth=True, normals=False)
build(cp, "MushroomCapsA", "cap", 70.0, smooth=True, normals=False)
st, cp = C.Builder(), C.Builder()
for x, y, h, r in ((0, 0, 1.7, 0.9), (0.8, -0.4, 1.1, 0.6), (-0.6, 0.6, 0.8, 0.45)):
    mushroom(st, cp, x, y, h, r, lean=(x * 0.3, y * 0.3))
build(st, "MushroomStemsB", "stem", 76.0, smooth=True, normals=False)
build(cp, "MushroomCapsB", "cap2", 76.0, smooth=True, normals=False)

st, ca, cb2 = C.Builder(), C.Builder(), C.Builder()
for k in range(12):
    a = 2 * math.pi * k / 12 + rng.uniform(-0.06, 0.06)
    rr = 5.5 + rng.uniform(-0.2, 0.2)
    h = rng.uniform(1.1, 1.6)
    mushroom(st, ca if k % 2 == 0 else cb2, math.cos(a) * rr, math.sin(a) * rr, h, rng.uniform(0.6, 0.75))
build(st, "FairyStems", "stem", 90.0, smooth=True, normals=False)
build(ca, "FairyCapsA", "cap", 90.0, smooth=True, normals=False)
build(cb2, "FairyCapsB", "cap2", 90.0, smooth=True, normals=False)

# --- Moonwell (x = 110) -------------------------------------------------------------
wb = C.Builder()
R = 4.2
for course in range(3):
    n = 14 if course < 2 else 12
    hh = 0.42 if course < 2 else 0.2
    zc = 0.45 + course * 0.9 if course < 2 else 1.95
    for k in range(n):
        a0 = 2 * math.pi * (k + 0.5 * course) / n + 0.03
        a1 = 2 * math.pi * (k + 1 + 0.5 * course) / n - 0.03
        r = R + (0.1 if course == 2 else rng.uniform(-0.05, 0.05))
        p0 = (math.cos(a0) * r, math.sin(a0) * r, zc)
        p1 = (math.cos(a1) * r, math.sin(a1) * r, zc)
        half_w = 0.48 if course < 2 else 0.62
        wb.add(*C.loft([(p0, half_w, hh * rng.uniform(0.92, 1.05), 5.0), (p1, half_w, hh * rng.uniform(0.92, 1.05), 5.0)],
                       sides=8, up_hint=(0, 0, 1)))
build(wb, "WellStone", "stone", 110.0)

wa = C.Builder()
wa.add(*C.loft([((0, 0, 1.55), 3.75, 3.75, 2.0), ((0, 0, 1.75), 3.75, 3.75, 2.0)], sides=24, up_hint=(0, 1, 0)))
build(wa, "WellWater", "water", 110.0)

ww = C.Builder()
for sx in (-1, 1):
    x = sx * (R + 0.1)
    ww.add(*C.box((x, 0, 1.0 + 3.1), (0.3, 0.3, 3.1)))  # post from the top course up
    ww.add(*C.box((x, 0, 6.85), (0.36, 2.0, 0.14)))  # roof bearer across the post
ww.add(*C.cone_along([(-(R + 0.5), 0, 5.6), (R + 1.0, 0, 5.6)], [0.24, 0.24], sides=8))  # windlass
ww.add(*C.box((R + 1.0, 0, 5.2), (0.08, 0.08, 0.45)))  # crank arm
ww.add(*C.cone_along([(R + 1.0, 0, 4.8), (R + 1.0, 0.55, 4.8)], [0.07, 0.07], sides=5))  # handle
ww.add(*C.cone_along([(0.3, 0, 5.4), (0.3, 0, 3.7)], [0.04, 0.04], sides=4))  # rope
ww.add(*C.loft([((0.3, 0, 3.0), 0.38, 0.38, 2.0), ((0.3, 0, 3.7), 0.46, 0.46, 2.0)], sides=10, up_hint=(0, 1, 0)))  # bucket
build(ww, "WellWood", "wood", 110.0)

wr = C.Builder()
RIDGE_Z, EAVE_Z, EAVE_Y, HALF_X = 9.0, 6.9, 2.9, 5.3
for side in (-1, 1):
    top = Vector((0, 0, RIDGE_Z))
    eave = Vector((0, side * EAVE_Y, EAVE_Z))
    slope = (eave - top)
    length = slope.length
    down = slope.normalized()
    normal = Vector((0, -down.z, down.y)) * side
    if normal.z < 0:
        normal = -normal
    rows = 4
    for k in range(rows):
        t0 = k / rows
        t1 = (k + 1.25) / rows
        c = top + down * (length * (t0 + t1) / 2) + normal * (0.1 + 0.06 * k)
        w = length * (t1 - t0) / 2
        p0 = (-HALF_X, c.y, c.z)
        p1 = (HALF_X, c.y, c.z)
        # loft along X: up_hint is the roof normal, so the section's side axis runs down the slope
        wr.add(*C.loft([(p0, w, 0.09, 8.0), (p1, w, 0.09, 8.0)], sides=8, up_hint=tuple(normal)))
wr.add(*C.cone_along([(-HALF_X - 0.1, 0, RIDGE_Z + 0.18), (HALF_X + 0.1, 0, RIDGE_Z + 0.18)], [0.24, 0.24], sides=8))
build(wr, "WellRoof", "plank", 110.0)

# --- Hedge segment (x = 130) ----------------------------------------------------------
hb = C.Builder()
secs = []
N = 11
for i in range(N):
    y = -13.0 + 26.0 * i / (N - 1)
    secs.append(((rng.uniform(-0.1, 0.1), y, 3.0 + rng.uniform(-0.1, 0.1)), 1.55 * rng.uniform(0.95, 1.05), 3.05, 3.2))
hb.add(*C.loft(secs, sides=12, up_hint=(0, 0, 1)))
ho = build(hb, "HedgeSegment", "leaf", 130.0)
carve(ho, 1, 0.7, 0.9, simple=False)

# --- Archway pillar (x = 150) -------------------------------------------------------
pb = C.Builder()
pb.add(*C.loft([((0, 0, 0), 2.6, 2.6, 6.0), ((0, 0, 1.8), 2.6, 2.6, 6.0), ((0, 0, 2.1), 2.3, 2.3, 6.0)],
               sides=16, up_hint=(0, 1, 0)))  # plinth
z = 2.1
COURSE = 2.2
while z < 41.5:
    z1 = min(z + COURSE, 41.6)
    w = 2.0 + rng.uniform(-0.04, 0.06)
    ox, oy = rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)
    tilt = rng.uniform(-3, 3)
    pb.add(*C.loft([((ox, oy, z + 0.02), w - 0.12, w - 0.12, 5.0, tilt), ((ox, oy, z + 0.16), w, w, 5.0, tilt),
                    ((ox, oy, z1 - 0.16), w, w, 5.0, tilt), ((ox, oy, z1 - 0.02), w - 0.12, w - 0.12, 5.0, tilt)],
                   sides=16, up_hint=(0, 1, 0)))
    z = z1
pb.add(*C.loft([((0, 0, 41.6), 2.15, 2.15, 6.0), ((0, 0, 42.2), 2.45, 2.45, 6.0), ((0, 0, 43.0), 2.45, 2.45, 6.0)],
               sides=16, up_hint=(0, 1, 0)))  # capital, top at 43 (Roblox y 44, the lintel's underside)
build(pb, "ForestPillar", "stone", 150.0)


def pillar_radius(theta, half=2.0, n=5.0):
    c, s = abs(math.cos(theta)), abs(math.sin(theta))
    return half / max(1e-6, (c**n + s**n)) ** (1.0 / n)


ib = C.Builder()
for v in range(3):
    phase = 2 * math.pi * v / 3 + rng.uniform(-0.3, 0.3)
    top = rng.uniform(26, 36)
    turns = rng.uniform(0.9, 1.3)
    path, steps = [], 40
    for i in range(steps + 1):
        t = i / steps
        th = phase + turns * 2 * math.pi * t
        rr = pillar_radius(th) + 0.18
        path.append((math.cos(th) * rr, math.sin(th) * rr, 0.6 + t * top))
    ib.add(*C.cone_along(path, [0.16 - 0.1 * i / steps for i in range(steps)] + [0.0], sides=4))
    for i in range(2, steps, 1):
        p = Vector(path[i])
        out = Vector((p.x, p.y, 0)).normalized()
        tang = (Vector(path[i + 1]) - Vector(path[i - 1])).normalized()
        for sgn in (-1, 1):
            if rng.random() < 0.25:
                continue
            side = tang.cross(out).normalized() * sgn
            base = p + side * 0.1
            tip = base + (side * 0.75 + tang * 0.25 + Vector((0, 0, -0.15))).normalized() * rng.uniform(0.55, 0.8)
            mid = (base + tip) / 2
            wv = tang.cross(side).normalized()
            wide = side.cross(wv).normalized() * 0.24
            thick = out * 0.05
            verts = [tuple(base + out * 0.05), tuple(mid + wide + thick), tuple(tip + out * 0.08), tuple(mid - wide + thick),
                     tuple(mid + out * 0.14)]
            faces = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (0, 3, 2, 1)]
            ib.add(verts, faces)
moss_secs = []
for zz, rr in ((-0.1, 3.05), (0.9, 2.95), (2.2, 2.65), (3.4, 2.35), (4.2, 2.12)):
    moss_secs.append(((0, 0, zz), rr, rr, 3.2))
ib.add(*C.loft(moss_secs, sides=20, up_hint=(0, 1, 0), cap_start=False, cap_end=False))
io = build(ib, "ForestPillarIvy", "moss", 150.0, normals=False)

bpy.context.view_layer.update()
report = {}
for o in coll.objects:
    lo, hi = C.world_extents([o])
    report[o.name] = {"tris": C.triangle_count(o), "min": tuple(round(c, 2) for c in lo), "max": tuple(round(c, 2) for c in hi)}
print(report)
print("total", sum(r["tris"] for r in report.values()))
