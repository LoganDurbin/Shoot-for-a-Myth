"""Volcanic Forge kit A: cliff walls, the far volcano, archway pillars.

One GLB, several MeshParts, copied and placed in Studio (see CLAUDE.md "Map"):
- CliffWallA, CliffWallB: columnar basalt, 32 studs long (Blender Y), about 15 deep.
  The face toward the play area is at Blender x = 0, the wall extends to -X, so in
  Roblox the face looks along the part's RightVector... placement handles it (see
  the Studio placement code in the PR notes). Origin: front edge, bottom, centre.
- CliffLavaA: glowing seams between CliffWallA's front columns (Neon).
- VolcanoCone, VolcanoLava, VolcanoCrater: the volcano on the horizon (Roblox z 450).
- ArchPillar, ArchPillarLava: the archway's two pillars (one mesh, placed twice).

Each object's origin is at its base, at the centre of its footprint (cliffs: the
front edge). Objects are laid out apart along X so they don't overlap in Blender.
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

coll = C.fresh_collection("SFAM_VolcanoKitA")
basalt = C.flat_material("SFAM_Basalt", (0.03, 0.025, 0.022))
lava = C.flat_material("SFAM_Lava", (1.0, 0.25, 0.02))
rock = C.flat_material("SFAM_Rock", (0.06, 0.04, 0.035))


def scales_texture(name, size):
    tex = bpy.data.textures.get(name) or bpy.data.textures.new(name, "VORONOI")
    tex.distance_metric = "DISTANCE"
    tex.color_mode = "INTENSITY"
    tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = -1.0, 1.0, 0.0, 0.0
    tex.noise_scale = size
    tex.noise_intensity = 2.5
    return tex


def carve(obj, levels, strength, size, simple=False):
    if levels:
        sub = obj.modifiers.new("Subdivision", "SUBSURF")
        sub.subdivision_type = "SIMPLE" if simple else "CATMULL_CLARK"
        sub.levels = levels
        sub.render_levels = levels
    disp = obj.modifiers.new("Carve", "DISPLACE")
    disp.texture = scales_texture(f"SFAM_Carve_{size}", size)
    disp.texture_coords = "OBJECT"
    disp.strength = strength
    disp.mid_level = 0.35


def hex_column(centre, radius, z0, top, tilt, rng):
    """A basalt column: hexagonal prism from z0 to `top`, with a slanted, faceted top."""
    cx, cy = centre
    rot = rng.uniform(0, math.pi / 3)
    tx, ty = tilt
    ring_lo, ring_hi = [], []
    for k in range(6):
        a = rot + k * math.pi / 3
        r = radius * rng.uniform(0.9, 1.05)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        ring_lo.append((x, y, z0))
        ring_hi.append((x, y, top + (x - cx) * tx + (y - cy) * ty))
    verts = ring_lo + ring_hi + [(cx, cy, top + rng.uniform(-0.15, 0.35))]
    faces = [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)]
    faces += [(6 + k, 6 + (k + 1) % 6, 12) for k in range(6)]  # faceted cap
    return verts, faces


def cliff_wall(name, seed, length, depth, front_h, back_h, offset_x, seams=False):
    rng = random.Random(seed)
    b = C.Builder()
    seam = C.Builder()
    step = 2.7
    rows = int(depth / (step * 0.87)) + 1
    for row in range(rows):
        x = -row * step * 0.87  # into the wall (-X)
        t = row / max(rows - 1, 1)
        y = -length / 2 + (step / 2 if row % 2 else 0)
        while y <= length / 2:
            hmin, hmax = front_h[0] + (back_h[0] - front_h[0]) * t, front_h[1] + (back_h[1] - front_h[1]) * t
            # a slow wave along the wall so the skyline isn't uniform noise
            wave = 0.5 + 0.5 * math.sin(y * 0.21 + seed)
            top = hmin + (hmax - hmin) * (0.35 * rng.random() + 0.65 * wave)
            tilt = (rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25))
            b.add(*hex_column((x + rng.uniform(-0.3, 0.3), y + rng.uniform(-0.3, 0.3)), 1.55, -1.0, top, tilt, rng))
            if seams and row == 0 and rng.random() < 0.35:
                # a lava seam in the gap beside this front column
                sy = y + step / 2
                h = rng.uniform(3, min(top, 9))
                seam.add(*C.box((0.15, sy, h / 2), (0.25, 0.22, h / 2)))
            y += step
        # broken column pieces lying in front of the wall
    for _ in range(int(length / 6)):
        y = rng.uniform(-length / 2, length / 2)
        v, f = hex_column((0, 0), rng.uniform(0.9, 1.3), 0, rng.uniform(1.2, 2.2), (0.3, 0.0), rng)
        ang = rng.uniform(0, math.pi)
        rot = [(x * math.cos(ang) - yy * math.sin(ang), x * math.sin(ang) + yy * math.cos(ang), z) for x, yy, z in v]
        b.add([(x + rng.uniform(1.5, 3.5), yy + y, z) for x, yy, z in rot], f)
    obj = b.build(coll, name, mat=basalt)
    obj.location.x = offset_x
    seam_obj = None
    if seams:
        seam_obj = seam.build(coll, name.replace("CliffWall", "CliffLava"), mat=lava)
        seam_obj.location.x = offset_x
    return obj, seam_obj


cliff_a, _ = cliff_wall("CliffWallA", 3, 32, 15, (9, 20), (24, 40), 0.0, seams=True)
cliff_b, _ = cliff_wall("CliffWallB", 11, 32, 15, (12, 26), (30, 46), 40.0)

# --- Volcano on the horizon -------------------------------------------------------
rng = random.Random(21)
cone_sections = []
for z, r in ((-12, 82), (5, 70), (25, 56), (50, 42), (75, 31), (100, 22), (120, 17.5), (128, 16.5)):
    cone_sections.append(((0.0, 0.0, z), r * rng.uniform(0.97, 1.03), r * rng.uniform(0.97, 1.03), 2.0))
# the crater: back down inside the rim
cone_sections += [((0.0, 0.0, 127.0), 14.0, 14.0, 2.0), ((0.0, 0.0, 122.0), 10.0, 10.0, 2.0)]
cone = C.Builder()
cone.add(*C.loft(cone_sections, sides=40, up_hint=(0.0, 1.0, 0.0), cap_start=False, cap_end=True))
cone_obj = cone.build(coll, "VolcanoCone", mat=rock)
C.recalc_normals(cone_obj)
carve(cone_obj, levels=1, strength=6.0, size=14.0, simple=True)
# ridges running down the flanks
ridge_disp = cone_obj.modifiers.new("Ridges", "DISPLACE")
ridge_tex = bpy.data.textures.get("SFAM_Ridges") or bpy.data.textures.new("SFAM_Ridges", "WOOD")
ridge_tex.wood_type = "RINGS"
ridge_tex.noise_basis_2 = "SAW"
ridge_tex.noise_scale = 4.0
ridge_disp.texture = ridge_tex
ridge_disp.texture_coords = "OBJECT"
ridge_disp.strength = 2.5
cone_obj.location.x = 200.0

crater = C.Builder()
crater.add(*C.loft([((0, 0, 123.5), 11.5, 11.5, 2.0), ((0, 0, 124.0), 11.5, 11.5, 2.0)], sides=24, up_hint=(0, 1, 0)))
crater_obj = crater.build(coll, "VolcanoCrater", mat=lava)
C.recalc_normals(crater_obj)
crater_obj.location.x = 200.0
bpy.context.view_layer.update()

flows = C.surface_veins(
    cone_obj,
    [
        ((200 + 15 * math.cos(a), 15 * math.sin(a), 126.0), (math.cos(a), math.sin(a), -1.2))
        for a in (math.radians(d) for d in (-150, -100, -40, 35, 120))
    ],
    random.Random(5),
    steps=18,
    step_len=6.0,
    radius=2.2,
    lift=0.4,
    sides=5,
)
flows_obj = flows.build(coll, "VolcanoLava", mat=lava)
C.set_origin(flows_obj, cone_obj.location)

# --- Archway pillar ------------------------------------------------------------------
pillar = C.Builder()
pillar.add(*C.box((0, 0, 1.5), (3.6, 3.6, 1.5)))  # base block
pillar.add(*C.box((0, 0, 3.4), (3.1, 3.1, 0.4)))  # step
shaft = [((0, 0, 3.6), 2.7, 2.7, 2.0)]
z = 3.6
while z < 40.5:  # carved rings every 6 studs, slight taper
    r = 2.7 - (z - 3.6) * 0.008
    shaft += [((0, 0, z + 0.3), r + 0.35, r + 0.35, 2.0), ((0, 0, z + 0.8), r + 0.35, r + 0.35, 2.0), ((0, 0, z + 1.1), r, r, 2.0)]
    z += 6.0
shaft += [((0, 0, 41.0), 2.45, 2.45, 2.0), ((0, 0, 42.6), 3.3, 3.3, 2.0), ((0, 0, 44.0), 3.5, 3.5, 2.0)]
pillar.add(*C.loft(shaft, sides=8, up_hint=(0, 1, 0)))
pillar_obj = pillar.build(coll, "ArchPillar", mat=basalt)
C.recalc_normals(pillar_obj)
carve(pillar_obj, levels=1, strength=0.5, size=1.6, simple=True)
pillar_obj.location.x = -40.0
bpy.context.view_layer.update()
pv = C.surface_veins(
    pillar_obj,
    [((-40 + sx * 2.8, sy * 2.8, 36.0), (0.0, 0.0, -1.0)) for sx, sy in ((0, -1), (0, 1), (-1, 0), (1, 0))],
    random.Random(9),
    steps=26,
    step_len=1.25,
    radius=0.2,
    lift=0.05,
)
C.set_origin(pv.build(coll, "ArchPillarLava", mat=lava), pillar_obj.location)

objs = [o for o in coll.objects if o.type == "MESH"]
report = {}
dg = bpy.context.evaluated_depsgraph_get()
for o in objs:
    lo, hi = C.world_extents([o])
    report[o.name] = {
        "tris": C.triangle_count(o),
        "origin": tuple(round(c, 2) for c in o.location),
        "min": tuple(round(c, 2) for c in lo),
        "max": tuple(round(c, 2) for c in hi),
    }
print(report)
