"""Stone dragon statue guarding the hoard at Dragon's Hoard (Section3_Volcano.Volcano.DragonsHoard).

A carved guardian statue on a cracked plinth: haunches down, forelegs braced, S-curved
neck, a chiselled head lowered toward the last shot spot with its jaws open on a glowing
throat, wings spread wide and facing the court, tail curled round to its left (-X).
Lava veins run through the stone, as through the forge's basalt archway.

Placement in Roblox: pivot (plinth bottom) at (0, 1, 313), facing -Z. Blender y = 313 - Roblox z.
Fitted to the space it has:
- the back cliff starts at Roblox z 320.6 (Blender y -7.6); only the haunches reach it;
- the side cliffs are at Roblox x +-30; the wings reach +-22;
- the last shot spot is at Roblox z 300 (Blender y 13); the plinth stops at y 9.75;
- the shooter's stance camera at Dragon's Hoard sits near Roblox (9, 6.5, 304)
  (Blender (9, 9, 5.5)); nothing above the plinth is built near it.

Objects -> MeshParts: Plinth, Body, BellyPlates, Head, WingBones, Wings (all Slate), Bone (Marble:
horns, teeth, spikes, claws), Lava (Neon orange: veins, throat, nostrils), Eye (Neon).
"""

import importlib
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import bpy  # noqa: E402

PLINTH_H = 1.6  # the statue stands on the plinth; everything above it is raised by this

coll = C.fresh_collection("SFAM_Dragon")
stone = C.flat_material("SFAM_Stone", (0.19, 0.07, 0.08))
bone = C.flat_material("SFAM_Bone", (0.55, 0.5, 0.42))
lava_mat = C.flat_material("SFAM_Lava", (1.0, 0.25, 0.02))
eye_mat = C.flat_material("SFAM_Eye", (1.0, 0.7, 0.05))


def scales_texture(name, size):
    """Voronoi F2 - F1: zero along the cell borders, so displacing by it cuts grooves
    between raised scales (or between flagstones on the plinth)."""
    tex = bpy.data.textures.get(name) or bpy.data.textures.new(name, "VORONOI")
    tex.distance_metric = "DISTANCE"
    tex.color_mode = "INTENSITY"
    tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = -1.0, 1.0, 0.0, 0.0
    tex.noise_scale = size
    tex.noise_intensity = 2.5
    return tex


def carve(obj, levels, strength, size, simple=False):
    """Subdivide, then displace with Voronoi cells: carved scales on the stone."""
    sub = obj.modifiers.get("Subdivision") or obj.modifiers.new("Subdivision", "SUBSURF")
    sub.subdivision_type = "SIMPLE" if simple else "CATMULL_CLARK"
    sub.levels = levels
    sub.render_levels = levels
    disp = obj.modifiers.new("Scales", "DISPLACE")
    disp.texture = scales_texture(f"SFAM_Scales_{size}", size)
    disp.texture_coords = "OBJECT"
    disp.strength = strength
    disp.mid_level = 0.35


# --- Body: spine, neck, legs and tail as one skinned network -----------------------
P, E = [], []


def add(p):
    P.append(p)
    return len(P) - 1


def chain(points, start=None):
    idx = [add(p) for p in points]
    if start is not None:
        E.append((start, idx[0]))
    for a, b in zip(idx, idx[1:]):
        E.append((a, b))
    return idx


spine = chain(
    [
        (0.0, -4.5, 5.0, 3.6, 3.2),  # 0 hips (root)
        (0.0, -0.8, 7.0, 4.2, 4.0),  # belly
        (0.0, 3.0, 9.2, 4.0, 3.8),  # chest
        (0.0, 4.8, 12.0, 3.1, 2.9),  # neck base
        (0.0, 5.0, 14.8, 2.5, 2.4),
        (0.0, 5.6, 17.0, 2.2, 2.1),  # top of the neck, inside the head
    ]
)
hips, chest = spine[0], spine[2]

chain(  # tail, curling round to the dragon's left (-X), away from the stance camera
    [
        (0.0, -8.0, 2.6, 2.0),
        (-4.5, -9.5, 1.5, 1.5),
        (-9.5, -7.0, 1.0, 1.15),
        (-12.0, -2.5, 0.8, 0.85),
        (-11.5, 1.5, 0.6, 0.6),
        (-8.5, 3.5, 0.5, 0.35),
    ],
    start=hips,
)
for s in (1, -1):
    chain(  # haunch and hind leg, folded under
        [
            (s * 3.8, -5.0, 4.4, 3.3),
            (s * 4.8, -1.2, 3.0, 2.3),
            (s * 4.8, -5.0, 1.3, 1.4),
            (s * 4.7, -2.4, 0.7, 1.4, 0.8),
            (s * 4.7, -0.4, 0.5, 1.1, 0.5),
        ],
        start=hips,
    )
    chain(  # foreleg, braced
        [
            (s * 3.4, 4.2, 7.6, 2.4),
            (s * 4.0, 4.0, 4.4, 1.8),
            (s * 4.0, 5.4, 1.4, 1.35),
            (s * 4.0, 7.0, 0.6, 1.4, 0.7),
        ],
        start=chest,
    )

body = C.skin_object(coll, "Body", P, E, root=0, subdiv=0, mat=stone)

# ribbed belly plates down the front of the neck and chest (MeshPart BellyPlates)
BELLY_PATH = [(0.0, 7.4, 16.6), (0.0, 7.7, 14.5), (0.0, 7.5, 12.2), (0.0, 7.3, 9.6), (0.0, 5.9, 6.6), (0.0, 3.0, 4.0), (0.0, -1.0, 3.0)]
BELLY_W = [1.3, 1.7, 2.2, 2.8, 3.0, 2.8, 2.2]


def belly_plates():
    from mathutils import Vector

    sections = []
    pts = [Vector(p) for p in BELLY_PATH]
    for a, b, wa, wb in zip(pts, pts[1:], BELLY_W, BELLY_W[1:]):
        for k in range(3):  # three plates per span; each is a raised band then a groove
            for t, lift, scale in ((k / 3, 0.15, 0.92), (k / 3 + 0.06, 0.45, 1.0), (k / 3 + 0.27, 0.45, 1.0), (k / 3 + 0.32, 0.15, 0.92)):
                c = a.lerp(b, t)
                w = (wa + (wb - wa) * t) * scale
                sections.append((tuple(c), w, lift, 4.0))
    return C.loft(sections, sides=12, up_hint=(0.0, 1.0, -0.3))


belly = C.Builder()
belly.add(*belly_plates())
belly_obj = belly.build(coll, "BellyPlates", mat=stone, smooth=True)
carve(body, levels=2, strength=0.8, size=1.7)

# --- Head: chiselled lofts ---------------------------------------------------------
SKULL = [  # (centre, half width, half height, squareness)
    ((0.0, 5.4, 18.3), 2.2, 2.2, 2.5),
    ((0.0, 7.2, 18.9), 2.5, 2.2, 2.8),
    ((0.0, 9.0, 18.8), 2.2, 1.85, 3.2),
    ((0.0, 10.8, 18.35), 1.7, 1.45, 3.6),
    ((0.0, 12.6, 17.95), 1.45, 1.15, 4.0),
    ((0.0, 14.0, 17.75), 1.25, 0.95, 4.0),
    ((0.0, 14.8, 17.6), 0.95, 0.7, 3.5),
]
JAW = [  # lower jaw, hanging open
    ((0.0, 7.4, 17.1), 2.0, 1.2, 3.0),
    ((0.0, 9.5, 16.4), 1.75, 0.85, 3.5),
    ((0.0, 11.8, 15.7), 1.4, 0.65, 4.0),
    ((0.0, 13.6, 15.2), 1.15, 0.5, 4.0),
    ((0.0, 14.4, 15.05), 0.85, 0.4, 3.5),
]


def profile(sections, y, edge):
    """Interpolated centre z, half width, half height of a loft at y; edge -1 bottom, +1 top."""
    for a, b in zip(sections, sections[1:]):
        if a[0][1] <= y <= b[0][1]:
            t = (y - a[0][1]) / (b[0][1] - a[0][1])
            z = a[0][2] + (b[0][2] - a[0][2]) * t
            w = a[1] + (b[1] - a[1]) * t
            h = a[2] + (b[2] - a[2]) * t
            return z + edge * h, w, h
    raise ValueError(y)


head = C.Builder()
head.add(*C.loft(SKULL, sides=16))
head.add(*C.loft(JAW, sides=16))
for s in (1, -1):
    # heavy brow ridge over each eye
    head.add(
        *C.loft(
            [
                ((s * 1.3, 7.6, 20.5), 0.55, 0.45, 3.0),
                ((s * 1.65, 9.2, 20.15), 0.7, 0.5, 3.0),
                ((s * 1.75, 10.6, 19.6), 0.45, 0.35, 3.0),
            ],
            sides=8,
        )
    )
    # cheekbone flaring out below the eye
    head.add(
        *C.loft(
            [((s * 1.9, 7.0, 17.9), 0.6, 0.6, 2.5), ((s * 2.35, 8.8, 18.0), 0.55, 0.45, 3.0), ((s * 2.0, 10.3, 17.8), 0.3, 0.25, 3.0)],
            sides=8,
        )
    )
    # nostril ridges on the snout
    head.add(*C.loft([((s * 0.65, 13.0, 18.75), 0.35, 0.3, 3.0), ((s * 0.6, 14.5, 18.35), 0.3, 0.25, 3.0)], sides=8))
head_obj = head.build(coll, "Head", mat=stone, smooth=True)
carve(head_obj, levels=1, strength=0.3, size=0.9)

# --- Bone: horns, teeth, spikes, claws ------------------------------------------
bones = C.Builder()
for s in (1, -1):
    bones.add(  # great horns, swept back
        *C.cone_along(
            [(s * 1.6, 6.8, 20.2), (s * 2.3, 5.0, 22.2), (s * 2.8, 2.6, 23.2), (s * 3.0, 0.4, 23.0), (s * 2.9, -1.2, 22.3)],
            [0.8, 0.62, 0.45, 0.28, 0.0],
            sides=7,
        )
    )
    bones.add(  # lesser horns
        *C.cone_along([(s * 2.2, 6.4, 19.2), (s * 3.4, 4.6, 19.8), (s * 4.0, 3.0, 19.5)], [0.42, 0.26, 0.0], sides=6)
    )
    for k, (dy, dz) in enumerate(((0.0, 0.0), (-0.9, -0.7), (-1.6, -1.5))):  # jaw frill
        base = (s * 2.1, 7.2 + dy, 17.2 + dz)
        bones.add(
            *C.cone_along(
                [base, (s * 3.2, 5.9 + dy, 17.0 + dz), (s * 3.9, 5.0 + dy, 16.8 + dz)], [0.3 - 0.05 * k, 0.17, 0.0], sides=5
            )
        )
    # teeth: down from the upper jaw, up from the lower; a fang near the front
    for y in (10.6, 11.5, 12.4, 13.3, 14.1):
        z, w, _ = profile(SKULL, y, -1)
        long = 0.95 if y == 13.3 else 0.5
        x = s * w * 0.78
        bones.add(*C.cone_along([(x, y, z + 0.25), (x, y + 0.05, z - long * 0.5), (x, y + 0.1, z - long)], [0.16, 0.1, 0.0], 5))
    for y in (10.2, 11.2, 12.2, 13.2):
        z, w, _ = profile(JAW, y, 1)
        x = s * w * 0.78
        bones.add(*C.cone_along([(x, y, z - 0.25), (x, y + 0.05, z + 0.2), (x, y + 0.1, z + 0.45)], [0.14, 0.09, 0.0], 5))
    for dx in (-0.6, 0.0, 0.6):  # three claws on each forepaw
        x = s * 4.0 + dx
        bones.add(*C.cone_along([(x, 7.6, 0.5), (x, 8.5, 0.35), (x, 9.0, 0.05)], [0.22, 0.14, 0.0], sides=5))
    for dx in (-0.45, 0.45):  # two on each hind foot
        x = s * 4.7 + dx
        bones.add(*C.cone_along([(x, 0.0, 0.4), (x, 0.8, 0.25), (x, 1.2, 0.05)], [0.2, 0.12, 0.0], sides=5))

for (x, y, z), h, r in [  # dorsal spikes, shrinking toward the tail
    ((0.0, 6.2, 20.7), 1.0, 0.4),
    ((0.0, 5.2, 18.0), 1.1, 0.4),
    ((0.0, 4.4, 15.6), 1.2, 0.45),
    ((0.0, 3.6, 13.4), 1.3, 0.5),
    ((0.0, 2.0, 12.6), 1.4, 0.55),
    ((0.0, -1.0, 11.0), 1.5, 0.6),
    ((0.0, -4.0, 8.6), 1.3, 0.55),
    ((0.0, -7.0, 5.4), 1.0, 0.45),
    ((-3.0, -9.6, 3.0), 0.7, 0.35),
]:
    bones.add(*C.cone_along([(x, y, z - 0.4), (x, y - 0.5, z + h * 0.55), (x, y - 1.0, z + h)], [r, r * 0.5, 0.0], 5))
bones.build(coll, "Bone", mat=bone)

# --- Wings: carved stone membrane, spread wide, facing the court (-Y) -------------
WING = [  # 0 shoulder, 1 elbow, 2 wrist, 3..5 finger tips, 6 trailing point on the back
    (2.8, 1.5, 12.0),
    (10.0, 1.5, 19.0),
    (17.0, -0.5, 23.0),
    (22.0, -3.0, 13.0),
    (18.0, -4.5, 7.5),
    (11.0, -4.0, 8.0),
    (3.0, -2.5, 9.0),
]
DIPS = [(20.0, -2.0, 16.5), (19.0, -3.2, 11.0), (14.0, -3.8, 9.8), (6.5, -2.8, 9.6)]
wing = C.Builder()
for s in (1, -1):
    pts = [(s * x, y, z) for x, y, z in WING + DIPS]
    faces = [(0, 1, 6), (1, 2, 7), (1, 7, 3), (1, 3, 8), (1, 8, 4), (1, 4, 9), (1, 9, 5), (1, 5, 10), (1, 10, 6)]
    if s < 0:
        faces = [tuple(reversed(f)) for f in faces]
    wing.add(pts, faces)
wings = wing.build(coll, "Wings", mat=stone)
carve(wings, levels=3, strength=0.9, size=1.6, simple=True)
solid = wings.modifiers.new("Solidify", "SOLIDIFY")
solid.thickness = 0.45
solid.offset = 0.0

WB, WE = [], []
for s in (1, -1):
    b0 = len(WB)
    radii = [0.85, 0.65, 0.55, 0.16, 0.16, 0.16]
    WB += [(s * x, y, z, r) for (x, y, z), r in zip(WING[:6], radii)]
    WE += [(b0, b0 + 1), (b0 + 1, b0 + 2), (b0 + 2, b0 + 3), (b0 + 2, b0 + 4), (b0 + 1, b0 + 5)]
C.skin_object(coll, "WingBones", WB, WE, root=0, subdiv=0, mat=stone)

# --- Eyes, throat and nostrils -----------------------------------------------------
eyes = C.Builder()
for s in (1, -1):
    eyes.add(
        *C.loft(
            [
                ((s * 1.95, 9.3, 19.3), 0.12, 0.06, 2.0),
                ((s * 2.05, 10.0, 19.22), 0.32, 0.2, 2.0),
                ((s * 1.95, 10.7, 19.05), 0.12, 0.06, 2.0),
            ],
            sides=10,
        )
    )
eyes.build(coll, "Eye", mat=eye_mat, smooth=True)

glow = C.Builder()
glow.add(  # the throat, glowing between the open jaws
    *C.loft(
        [((0.0, 8.5, 16.9), 1.5, 0.9, 2.5), ((0.0, 11.0, 16.6), 1.15, 0.7, 2.5), ((0.0, 13.6, 16.2), 0.7, 0.4, 2.5)],
        sides=10,
    )
)
for s in (1, -1):  # embers in the nostrils
    glow.add(*C.loft([((s * 0.6, 14.55, 18.15), 0.18, 0.14, 2.0), ((s * 0.62, 14.95, 18.1), 0.2, 0.15, 2.0)], sides=8))

# --- Raise the statue onto its plinth --------------------------------------------
for obj in list(coll.objects):
    obj.location.z += PLINTH_H
for v in range(len(glow.verts)):
    x, y, z = glow.verts[v]
    glow.verts[v] = (x, y, z + PLINTH_H)

# two bevelled slabs; boxes subdivide into an even grid, so the flagstone carving is clean
plinth = C.Builder()
plinth.add(*C.box((0.0, 0.25, 0.5), (13.2, 9.8, 0.5)))
plinth.add(*C.box((0.0, 0.25, 1.3), (12.6, 9.3, 0.3)))
plinth_obj = plinth.build(coll, "Plinth", mat=stone)
bev = plinth_obj.modifiers.new("Bevel", "BEVEL")
bev.width = 0.25
bev.segments = 1
carve(plinth_obj, levels=3, strength=0.8, size=2.2, simple=True)
bpy.context.view_layer.update()

# --- Lava veins through the stone ---------------------------------------------------
rng = random.Random(7)
h = PLINTH_H
vein_sets = [
    (body, [
        ((0.0, 7.5, 9.0 + h), (0.3, 0.0, -1.0)),
        ((-4.6, 4.6, 8.5 + h), (0.0, 0.2, -1.0)),
        ((4.6, 4.6, 8.5 + h), (0.0, -0.3, -1.0)),
        ((-7.0, -5.0, 5.5 + h), (0.0, 0.6, -1.0)),
        ((7.0, -5.0, 5.5 + h), (0.0, 0.6, -1.0)),
        ((-2.8, 5.4, 14.5 + h), (0.0, 0.3, -1.0)),
        ((2.8, 5.4, 14.5 + h), (0.0, 0.3, -1.0)),
        ((3.0, -2.0, 11.0 + h), (1.0, 0.2, -0.4)),
        ((-10.5, -6.0, 1.8 + h), (0.2, 1.0, 0.0)),
    ]),
    (head_obj, [((-2.2, 8.0, 18.0 + h), (0.0, 1.0, -0.3)), ((2.2, 8.0, 18.0 + h), (0.0, 1.0, -0.3))]),
    (plinth_obj, [
        ((-12.8, 6.0, 1.4), (0.2, 0.0, -1.0)),
        ((12.8, -4.0, 1.4), (-0.2, 0.0, -1.0)),
        ((-6.0, 9.6, 1.4), (0.0, 0.2, -1.0)),
        ((7.0, 9.6, 1.4), (0.3, 0.0, -1.0)),
        ((0.0, 9.6, 1.0), (1.0, 0.0, -0.2)),
    ]),
]
for target, seeds in vein_sets:
    v = C.surface_veins(target, seeds, rng, steps=9, step_len=0.75, radius=0.15)
    glow.add(v.verts, v.faces)
glow.build(coll, "Lava", mat=lava_mat)

objs = [o for o in coll.objects if o.type == "MESH"]
lo, hi = C.world_extents(objs)
tris = {o.name: C.triangle_count(o) for o in objs}
print({"tris": tris, "total": sum(tris.values()), "min": tuple(round(c, 2) for c in lo), "max": tuple(round(c, 2) for c in hi)})
