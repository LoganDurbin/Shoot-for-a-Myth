"""Stone dragon guarding the hoard at Dragon's Hoard (Section3_Volcano.Volcano.DragonsHoard).

Crouched guardian statue over its gold: haunches down, forelegs braced among the
coins, S-curved neck, head lowered toward the last shot spot, wings spread wide and
facing the court, tail curled round to its left (-X).

Placement in Roblox: pivot (feet) at (0, 1, 313), facing -Z. Blender y = 313 - Roblox z.
Fitted to the space it has:
- the back cliff starts at Roblox z 320.6 (Blender y -7.6); only the haunches reach it;
- the side cliffs are at Roblox x +-30; the wings reach +-22;
- the shooter's stance camera at Dragon's Hoard sits near Roblox (9, 6.5, 304)
  (Blender (9, 9, 5.5)), so nothing is built at x 6..12, y 6..12, z 2..9 here.

Objects -> MeshParts: Body (Slate), WingBones (Slate), Wings (Fabric), Bone (Marble:
horns, back spikes, claws), Eye (Neon, both eyes).
"""

import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)

coll = C.fresh_collection("SFAM_Dragon")
stone = C.flat_material("SFAM_Stone", (0.19, 0.07, 0.08))
wing_mat = C.flat_material("SFAM_Wing", (0.11, 0.03, 0.03))
bone = C.flat_material("SFAM_Bone", (0.55, 0.5, 0.42))
eye_mat = C.flat_material("SFAM_Eye", (1.0, 0.7, 0.05))

# --- Body: spine, neck, head, jaw, legs and tail as one skinned network -----------
P = []
E = []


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
        (0.0, 6.0, 17.2, 2.2, 2.1),
        (0.0, 7.8, 18.7, 2.6, 2.3),  # skull
        (0.0, 10.0, 18.3, 2.2, 1.8),
        (0.0, 12.0, 17.6, 1.75, 1.35),  # snout
        (0.0, 13.6, 17.2, 1.45, 1.0),  # nose
    ]
)
hips, belly, chest, skull = spine[0], spine[1], spine[2], spine[6]

# lower jaw, slightly open
chain([(0.0, 9.6, 16.8, 1.7, 1.1), (0.0, 11.6, 16.0, 1.35, 0.75), (0.0, 13.2, 15.9, 1.0, 0.55)], start=skull)

# tail curling round to the dragon's left (-X), away from the stance camera
chain(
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
    # haunch and hind leg, folded under
    chain(
        [
            (s * 3.8, -5.0, 4.4, 3.3),  # thigh
            (s * 4.8, -1.2, 3.0, 2.3),  # knee forward
            (s * 4.8, -5.0, 1.3, 1.4),  # hock back down
            (s * 4.7, -2.4, 0.7, 1.4, 0.8),  # foot
            (s * 4.7, -0.4, 0.5, 1.1, 0.5),
        ],
        start=hips,
    )
    # foreleg, braced
    chain(
        [
            (s * 3.4, 4.2, 7.6, 2.4),  # shoulder
            (s * 4.0, 4.0, 4.4, 1.8),  # elbow
            (s * 4.0, 5.4, 1.4, 1.35),  # wrist
            (s * 4.0, 7.0, 0.6, 1.4, 0.7),  # paw
        ],
        start=chest,
    )
    # brow ridge
    chain([(s * 1.4, 9.0, 20.0, 0.9), (s * 1.2, 11.0, 19.4, 0.6)], start=skull)

C.skin_object(coll, "Body", P, E, root=0, subdiv=1, mat=stone)

# --- Wings: spread wide, membrane facing the court (-Y) ---------------------------
# 0 shoulder, 1 elbow, 2 wrist, 3..5 finger tips, 6 trailing point on the back
WING = [
    (2.8, 1.5, 12.0),
    (10.0, 1.5, 19.0),
    (17.0, -0.5, 23.0),
    (22.0, -3.0, 13.0),
    (18.0, -4.5, 7.5),
    (11.0, -4.0, 8.0),
    (3.0, -2.5, 9.0),
]
# scalloped trailing edge: dips between the finger tips
DIPS = [
    (20.0, -2.0, 16.5),
    (19.0, -3.2, 11.0),
    (14.0, -3.8, 9.8),
    (6.5, -2.8, 9.6),
]

wing_verts, wing_faces = [], []
for s in (1, -1):
    base = len(wing_verts)
    wing_verts += [(s * x, y, z) for x, y, z in WING + DIPS]

    def i(k):
        return base + k

    def d(k):
        return base + 7 + k

    faces = [
        (i(0), i(1), i(6)),
        (i(1), i(2), d(0)),
        (i(1), d(0), i(3)),
        (i(1), i(3), d(1)),
        (i(1), d(1), i(4)),
        (i(1), i(4), d(2)),
        (i(1), d(2), i(5)),
        (i(1), i(5), d(3)),
        (i(1), d(3), i(6)),
    ]
    if s < 0:
        faces = [tuple(reversed(f)) for f in faces]
    wing_faces += faces
wings = C.mesh_object(coll, "Wings", wing_verts, wing_faces, mat=wing_mat)
solid = wings.modifiers.new("Solidify", "SOLIDIFY")
solid.thickness = 0.35
solid.offset = 0.0

# wing arm and finger bones
WB, WE = [], []
for s in (1, -1):
    b0 = len(WB)
    radii = [0.8, 0.6, 0.5, 0.14, 0.14, 0.14]
    WB += [(s * x, y, z, r) for (x, y, z), r in zip(WING[:6], radii)]
    WE += [(b0, b0 + 1), (b0 + 1, b0 + 2), (b0 + 2, b0 + 3), (b0 + 2, b0 + 4), (b0 + 1, b0 + 5)]
C.skin_object(coll, "WingBones", WB, WE, root=0, subdiv=0, mat=stone)

# --- Bone: horns, back spikes, claws --------------------------------------------
bv, bf = [], []


def add_cone(points, radii, sides=6):
    v, f = C.cone_along(points, radii, sides)
    off = len(bv)
    bv.extend(v)
    bf.extend(tuple(off + k for k in face) for face in f)


for s in (1, -1):
    # swept-back horns
    add_cone(
        [(s * 1.5, 7.8, 20.4), (s * 2.1, 6.2, 22.2), (s * 2.5, 4.0, 23.0), (s * 2.6, 2.0, 22.8)],
        [0.7, 0.5, 0.28, 0.0],
    )
    # cheek horns
    add_cone([(s * 2.4, 8.2, 18.0), (s * 3.4, 6.8, 18.4), (s * 3.8, 5.8, 18.2)], [0.35, 0.2, 0.0])
    # claws: three on each forepaw, two on each hind foot
    for dx in (-0.6, 0.0, 0.6):
        x = s * 4.0 + dx
        add_cone([(x, 7.6, 0.5), (x, 8.5, 0.35), (x, 9.0, 0.05)], [0.22, 0.14, 0.0], sides=5)
    for dx in (-0.45, 0.45):
        x = s * 4.7 + dx
        add_cone([(x, 0.0, 0.4), (x, 0.8, 0.25), (x, 1.2, 0.05)], [0.2, 0.12, 0.0], sides=5)

# dorsal spikes along the neck and back, shrinking toward the tail
spikes = [
    ((0.0, 6.2, 20.4), 0.9, 0.35),
    ((0.0, 5.4, 17.6), 1.1, 0.4),
    ((0.0, 4.4, 15.4), 1.2, 0.45),
    ((0.0, 3.6, 13.4), 1.3, 0.5),
    ((0.0, 2.0, 12.6), 1.4, 0.55),
    ((0.0, -1.0, 11.0), 1.5, 0.6),
    ((0.0, -4.0, 8.6), 1.3, 0.55),
    ((0.0, -7.0, 5.4), 1.0, 0.45),
    ((-3.0, -9.6, 3.0), 0.7, 0.35),
]
for (x, y, z), h, r in spikes:
    add_cone([(x, y, z - 0.4), (x, y - 0.5, z + h * 0.55), (x, y - 1.0, z + h)], [r, r * 0.5, 0.0], sides=5)

C.mesh_object(coll, "Bone", bv, bf, mat=bone)

# --- Eyes -------------------------------------------------------------------------
ev, ef = [], []
for s in (1, -1):
    v, f = C.cone_along(
        [(s * 1.75, 10.0, 19.3), (s * 1.95, 10.7, 19.2), (s * 1.85, 11.4, 19.0)], [0.0, 0.38, 0.0], sides=8
    )
    off = len(ev)
    ev.extend(v)
    ef.extend(tuple(off + k for k in face) for face in f)
C.mesh_object(coll, "Eye", ev, ef, mat=eye_mat, smooth=True)

objs = [o for o in coll.objects if o.type == "MESH"]
lo, hi = C.world_extents(objs)
print(
    {
        "tris": {o.name: C.triangle_count(o) for o in objs},
        "min": tuple(round(c, 2) for c in lo),
        "max": tuple(round(c, 2) for c in hi),
    }
)
