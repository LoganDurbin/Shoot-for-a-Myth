"""Volcanic Forge kit B: the spot features and the dragon's hoard.

One GLB, several MeshParts, copied and placed in Studio:
- Cinderfall: LavafallRock (spire with a pouring ledge, Rock), LavafallStream (Neon),
  CinderCone (Rock), CinderVent (Neon).
- Obsidian Steps: ObsidianShards (crystal cluster, Glass), BasaltCluster (Basalt).
- Dwarven Forge: Furnace (stone furnace and chimney, Slate), FurnaceGlow (Neon mouth),
  Anvil (Metal), AnvilStump (Wood), HammerHead (Metal), HammerHandle (Wood),
  RackWood (Wood), RackBlades (Metal).
- Hoard: CoinHeapA, CoinHeapB (Foil), TreasureChest (Wood), ChestTrim (Metal), ChestGold (Foil).

Objects sharing a feature share an origin (base, footprint centre), so they stay put
relative to each other; features are laid out apart along X in Blender.
Front: the side that faces the path is -X for features on the +X side of the stage
(the Furnace mouth, the lava stream) and is mirrored in Studio for the other side.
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

coll = C.fresh_collection("SFAM_VolcanoKitB")
M = {
    "rock": C.flat_material("SFAM_Rock", (0.06, 0.04, 0.035)),
    "basalt": C.flat_material("SFAM_Basalt", (0.03, 0.025, 0.022)),
    "lava": C.flat_material("SFAM_Lava", (1.0, 0.25, 0.02)),
    "glass": C.flat_material("SFAM_Obsidian", (0.01, 0.008, 0.012)),
    "slate": C.flat_material("SFAM_Brick", (0.12, 0.08, 0.06)),
    "metal": C.flat_material("SFAM_Iron", (0.05, 0.05, 0.055)),
    "wood": C.flat_material("SFAM_Wood", (0.16, 0.08, 0.035)),
    "gold": C.flat_material("SFAM_Gold", (1.0, 0.6, 0.08)),
}


def scales_texture(name, size):
    tex = bpy.data.textures.get(name) or bpy.data.textures.new(name, "VORONOI")
    tex.distance_metric = "DISTANCE"
    tex.color_mode = "INTENSITY"
    tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = -1.0, 1.0, 0.0, 0.0
    tex.noise_scale = size
    tex.noise_intensity = 2.5
    return tex


def bumps_texture(name, size):
    """Plain Voronoi F1: round domes, for heaps of coins."""
    tex = bpy.data.textures.get(name) or bpy.data.textures.new(name, "VORONOI")
    tex.distance_metric = "DISTANCE"
    tex.color_mode = "INTENSITY"
    tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = 1.0, 0.0, 0.0, 0.0
    tex.noise_scale = size
    tex.noise_intensity = 1.0
    return tex


def carve(obj, levels, strength, size, simple=True, tex=None):
    if levels:
        sub = obj.modifiers.new("Subdivision", "SUBSURF")
        sub.subdivision_type = "SIMPLE" if simple else "CATMULL_CLARK"
        sub.levels = levels
        sub.render_levels = levels
    disp = obj.modifiers.new("Carve", "DISPLACE")
    disp.texture = tex or scales_texture(f"SFAM_Carve_{size}", size)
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


def rock_spire(sections_rng, base_r, top_r, height, lumps=7):
    rng = sections_rng
    secs = []
    n = 6
    for i in range(n + 1):
        t = i / n
        z = height * t
        r = base_r + (top_r - base_r) * t
        secs.append(((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), z), r * rng.uniform(0.85, 1.1), r * rng.uniform(0.85, 1.1), 2.6))
    return C.loft(secs, sides=lumps * 2, up_hint=(0, 1, 0))


# --- Cinderfall (x = 0) -------------------------------------------------------------
rng = random.Random(4)
b = C.Builder()
b.add(*rock_spire(rng, 5.6, 3.4, 23.5))
# the ledge the lava pours from, jutting toward the path (+X here: the feature sits on -X)
b.add(*C.loft([((2.5, 0, 20.4), 1.6, 2.8, 3), ((5.6, 0, 21.0), 1.2, 2.6, 3), ((6.6, 0, 21.4), 0.6, 2.0, 3)], sides=10))
spire = build(b, "LavafallRock", "rock", 0.0)
carve(spire, 1, 0.9, 2.2)

stream = C.Builder()
pts = [(6.0, 0, 22.0), (6.9, 0, 20.5), (7.3, 0, 16.5), (7.5, 0, 10.0), (7.7, 0, 4.0), (8.6, 0, 0.6), (10.0, 0, 0.1)]
secs = [((x, y, z), 1.6 - 0.1 * i, 0.35, 2.0) for i, (x, y, z) in enumerate(pts)]
stream.add(*C.loft(secs, sides=8, up_hint=(1, 0, 0)))
build(stream, "LavafallStream", "lava", 0.0, smooth=True)

cone = C.Builder()
cone.add(*C.loft([((0, 0, 0), 4.8, 4.8, 2), ((0, 0, 3.6), 3.0, 3.0, 2), ((0, 0, 6.0), 1.9, 1.9, 2), ((0, 0, 5.4), 1.2, 1.2, 2)], sides=16, up_hint=(0, 1, 0), cap_start=False))
cc = build(cone, "CinderCone", "rock", 20.0)
carve(cc, 1, 0.5, 1.3)
vent = C.Builder()
vent.add(*C.loft([((0, 0, 5.3), 1.25, 1.25, 2), ((0, 0, 5.5), 1.25, 1.25, 2)], sides=12, up_hint=(0, 1, 0)))
build(vent, "CinderVent", "lava", 20.0)

# --- Obsidian Steps (x = 40) --------------------------------------------------------
rng = random.Random(8)
sh = C.Builder()
for _ in range(9):
    cx, cy = rng.uniform(-3, 3), rng.uniform(-6, 6)
    h = rng.uniform(3.5, 8.5)
    r = rng.uniform(0.6, 1.2)
    lean = (rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35))
    top = (cx + lean[0] * h, cy + lean[1] * h, h)
    mid = (cx + lean[0] * h * 0.75, cy + lean[1] * h * 0.75, h * 0.75)
    sh.add(*C.cone_along([(cx, cy, -0.5), mid, top], [r, r * 0.8, 0.0], sides=rng.choice((4, 5, 6))))
build(sh, "ObsidianShards", "glass", 40.0, normals=False)

bc = C.Builder()
for cx, cy, h in ((0, 0, 14), (-1.6, 2.6, 11), (1.7, 2.2, 9.5), (0.2, 4.6, 10), (-1.8, -1.8, 7), (1.9, -2.0, 6), (0.0, -3.6, 4)):
    v, f = C.cone_along([(cx, cy, -0.5), (cx, cy, h)], [1.3, 1.3], sides=6)
    bc.add(v, f)
    bc.add(*C.loft([((cx, cy, h - 0.01), 1.3, 1.3, 2.0), ((cx, cy, h + 0.25), 1.05, 1.05, 2.0)], sides=6, up_hint=(0, 1, 0)))
bco = build(bc, "BasaltCluster", "basalt", 52.0)
carve(bco, 1, 0.25, 1.0)

# --- Dwarven Forge (x = 80) ---------------------------------------------------------
fu = C.Builder()
fu.add(*C.box((0, 0, 0.5), (5.0, 5.4, 0.5)))  # footing
# body: a squat tapering stone kiln, mouth on -X
fu.add(*C.loft([((0, 0, 1.0), 4.4, 4.9, 4.0), ((0, 0, 6.5), 4.0, 4.4, 4.0), ((0, 0, 9.0), 3.0, 3.2, 3.0), ((0.8, 0, 10.4), 2.3, 2.3, 3.0)], sides=16, up_hint=(0, 1, 0)))
# chimney with banding and a flared cap
ch = []
for z in (10.0, 13.0, 13.4, 17.0, 17.4, 21.0, 21.4, 25.0):
    r = 2.0 if z in (13.4, 17.4, 21.4) else 1.8
    ch.append(((0.8, 0, z), r, r, 4.0))
ch += [((0.8, 0, 25.6), 2.4, 2.4, 4.0), ((0.8, 0, 26.6), 2.4, 2.4, 4.0), ((0.8, 0, 26.8), 1.4, 1.4, 4.0)]
fu.add(*C.loft(ch, sides=12, up_hint=(0, 1, 0)))
# arch stones around the mouth
for k in range(7):
    a = math.pi * k / 6
    fu.add(*C.box((-4.55, 2.4 * math.cos(a), 1.2 + 3.0 * math.sin(a)), (0.45, 0.45, 0.45)))
fo = build(fu, "Furnace", "slate", 80.0)
carve(fo, 1, 0.35, 0.9)
glow = C.Builder()
glow.add(*C.loft([((-4.2, 0, 1.2), 1.9, 0.1, 2.0), ((-4.2, 0, 3.0), 1.9, 0.1, 2.0), ((-4.2, 0, 3.9), 1.0, 0.1, 2.0)], sides=10, up_hint=(1, 0, 0)))
build(glow, "FurnaceGlow", "lava", 80.0, smooth=True)

# anvil on a stump, hammer resting on it (x = 100)
st = C.Builder()
st.add(*C.loft([((0, 0, 0), 1.25, 1.25, 2.0), ((0, 0, 1.9), 1.0, 1.0, 2.0), ((0, 0, 2.0), 0.85, 0.85, 2.0)], sides=10, up_hint=(0, 1, 0)))
build(st, "AnvilStump", "wood", 100.0)
an = C.Builder()
an.add(*C.box((0, 0, 2.25), (0.75, 1.2, 0.25)))  # feet
an.add(*C.loft([((0, 0, 2.5), 0.55, 0.85, 4.0), ((0, 0, 2.9), 0.35, 0.55, 4.0), ((0, 0, 3.2), 0.6, 1.0, 4.0)], sides=12, up_hint=(0, 1, 0)))  # waist
an.add(*C.box((0, -0.15, 3.5), (0.8, 1.45, 0.3)))  # face
an.add(*C.cone_along([(0, 1.3, 3.55), (0, 2.1, 3.5), (0, 2.8, 3.42)], [0.42, 0.25, 0.0], sides=8))  # horn
an.add(*C.box((0, -1.8, 3.55), (0.5, 0.25, 0.22)))  # heel
build(an, "Anvil", "metal", 100.0)
hh = C.Builder()
hh.add(*C.box((0.0, -0.4, 4.15), (0.35, 0.75, 0.35)))
build(hh, "HammerHead", "metal", 100.0)
hd = C.Builder()
hd.add(*C.cone_along([(0.0, 0.25, 4.15), (0.0, 2.6, 4.0)], [0.14, 0.12], sides=6))
build(hd, "HammerHandle", "wood", 100.0)

# weapon rack: two posts, two rails, three swords (x = 110)
rw = C.Builder()
for y in (-2.4, 2.4):
    rw.add(*C.box((0, y, 2.0), (0.3, 0.3, 2.0)))
for z in (1.2, 3.4):
    rw.add(*C.box((0, 0, z), (0.22, 2.4, 0.18)))
build(rw, "RackWood", "wood", 110.0)
bl = C.Builder()
for y in (-1.5, 0.0, 1.5):
    bl.add(*C.loft([((0.35, y, 0.7), 0.06, 0.22, 2.0), ((0.35, y, 3.6), 0.06, 0.2, 2.0), ((0.35, y, 4.3), 0.02, 0.02, 2.0)], sides=6, up_hint=(1, 0, 0)))
    bl.add(*C.box((0.35, y, 3.75), (0.12, 0.6, 0.1)))  # cross-guard
    bl.add(*C.box((0.35, y, 4.35), (0.1, 0.1, 0.45)))  # grip
build(bl, "RackBlades", "metal", 110.0)

# --- Hoard (x = 130) ----------------------------------------------------------------
for name, seed, rx, ry, h in (("CoinHeapA", 2, 4.0, 3.2, 2.2), ("CoinHeapB", 6, 6.5, 4.2, 3.0)):
    rng = random.Random(seed)
    hp = C.Builder()
    secs = [((0, 0, -0.3), rx, ry, 2.2), ((0, 0, h * 0.35), rx * 0.8, ry * 0.8, 2.2), ((0, 0, h * 0.75), rx * 0.45, ry * 0.45, 2.0), ((0, 0, h), rx * 0.12, ry * 0.12, 2.0)]
    hp.add(*C.loft(secs, sides=20, up_hint=(0, 1, 0), cap_start=False))
    # coins lying on the heap, each tilted to the surface under it
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    mound = BVHTree.FromPolygons(hp.verts, hp.faces)
    n_coins = int(rx * ry * 3.2)
    for _ in range(n_coins):
        a = rng.uniform(0, 2 * math.pi)
        d = math.sqrt(rng.random()) * 1.02
        hit, nor, _, _ = mound.ray_cast(Vector((rx * d * math.cos(a), ry * d * math.sin(a), h + 2)), Vector((0, 0, -1)))
        if hit is None:
            hit, nor = Vector((rx * d * math.cos(a), ry * d * math.sin(a), 0.0)), Vector((0, 0, 1))
        if nor.z < 0:
            nor = -nor
        nor = (nor + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))).normalized()
        r = rng.uniform(0.38, 0.5)
        p0 = hit - nor * 0.02
        p1 = hit + nor * 0.12
        hp.add(*C.loft([(tuple(p0), r, r, 2.0), (tuple(p1), r, r, 2.0)], sides=8, up_hint=(1, 0, 0)))
    build(hp, name, "gold", 130.0 + (0 if name.endswith("A") else 16))

ct = C.Builder()
ct.add(*C.box((0, 0, 0.75), (1.9, 1.3, 0.75)))  # chest body
ct.add(*C.loft([((-1.9, 0, 1.5), 1.3, 0.7, 2.0), ((1.9, 0, 1.5), 1.3, 0.7, 2.0)], sides=12, up_hint=(0, 0, 1)))  # domed lid
build(ct, "TreasureChest", "wood", 150.0)
tr = C.Builder()
for x in (-1.3, 1.3):
    tr.add(*C.box((x, 0, 0.75), (0.16, 1.36, 0.8)))
    tr.add(*C.loft([((x - 0.16, 0, 1.5), 1.36, 0.76, 2.0), ((x + 0.16, 0, 1.5), 1.36, 0.76, 2.0)], sides=12, up_hint=(0, 0, 1)))
tr.add(*C.box((0, -1.36, 1.35), (0.3, 0.08, 0.35)))  # lock plate on the front (-Y)
build(tr, "ChestTrim", "gold", 150.0, normals=False)
cg = C.Builder()
cg.add(*C.loft([((0, -1.35, 0.05), 1.4, 1.0, 2.2), ((0, -1.9, 0.25), 1.0, 0.7, 2.2), ((0, -2.5, 0.05), 0.4, 0.3, 2.2)], sides=10, up_hint=(0, 0, 1)))
cgo = build(cg, "ChestGold", "gold", 150.0)
carve(cgo, 1, 0.2, 0.3, tex=bumps_texture("SFAM_Coins", 0.35))

bpy.context.view_layer.update()
report = {}
for o in coll.objects:
    lo, hi = C.world_extents([o])
    report[o.name] = {"tris": C.triangle_count(o), "origin": tuple(round(c, 2) for c in o.location), "min": tuple(round(c, 2) for c in lo), "max": tuple(round(c, 2) for c in hi)}
print(report)
print("total", sum(r["tris"] for r in report.values()))
