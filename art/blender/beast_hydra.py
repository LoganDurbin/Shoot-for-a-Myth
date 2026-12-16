"""Hydra (Legendary): a low-poly, faceted three-headed dragon with blue fire.

Built after Logan's reference sheet (2026-12-16): dark navy-purple faceted scales, three
horned heads on long necks with glowing blue eyes and blue fire in the jaws, bat wings
spread wide whose trailing edges burn with blue flame, glowing claws, and glowing spikes
along the back and the curled tail.

Conventions (sfam_common): 1 BU = 1 stud, Z up, faces +Y, origin at the feet. Flat
shading and low side counts give the faceted look; no subdivision.

Uploaded as asset 98611326633687 (2026-12-16), installed as ServerStorage.UnitModels.Hydra.

Objects -> MeshParts (Roblox Material / Color set in Studio):
  Body   Slate   (48, 44, 78)   torso, legs, necks, heads, tail, feet
  Plates Slate   (92, 96, 140)  chest and neck plates
  Horns  Slate   (66, 62, 98)   horns and wing bones
  Wings  Slate   (52, 46, 86)   wing membranes
  Flame  Neon    (30, 120, 255) wing-edge flames
  Glow   Neon    (60, 190, 255) eyes, jaw fire, claws, spikes
  FlameInner Neon (90, 220, 255) the brighter inner wing flames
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

rng = random.Random(3)
coll = C.fresh_collection("SFAM_Hydra")
mats = {
    "Body": C.flat_material("Hydra_Body", (0.06, 0.055, 0.11)),
    "Plates": C.flat_material("Hydra_Plates", (0.16, 0.17, 0.3)),
    "Horns": C.flat_material("Hydra_Horns", (0.1, 0.1, 0.18)),
    "Wings": C.flat_material("Hydra_Wings", (0.08, 0.07, 0.15)),
    "Flame": C.flat_material("Hydra_Flame", (0.1, 0.4, 1.0)),
    "Glow": C.flat_material("Hydra_Glow", (0.25, 0.75, 1.0)),
    "FlameInner": C.flat_material("Hydra_FlameInner", (0.35, 0.85, 1.0)),
}
parts = {name: C.Builder() for name in mats}
UP = Vector((0, 0, 1))


def tube(name, points, radii, sides=6, exponent=2.0):
    """A faceted tube through points with round-ish sections of the given radii."""
    secs = [(p, r, r, exponent) for p, r in zip(points, radii)]
    parts[name].add(*C.loft(secs, sides=sides))


def spike(name, base, direction, length, radius, sides=4):
    b = Vector(base)
    d = Vector(direction).normalized()
    parts[name].add(*C.cone_along([tuple(b), tuple(b + d * length * 0.55), tuple(b + d * length)], [radius, radius * 0.55, 0.0], sides))


# --- Torso ------------------------------------------------------------------------
parts["Body"].add(
    *C.loft(
        [
            ((0, -2.1, 2.6), 0.85, 0.75, 2.4),
            ((0, -1.0, 2.85), 1.25, 1.05, 2.4),
            ((0, 0.2, 3.05), 1.35, 1.15, 2.4),
            ((0, 1.1, 3.35), 1.15, 1.0, 2.4),
            ((0, 1.65, 3.85), 0.85, 0.75, 2.4),
        ],
        sides=8,
    )
)

# --- Legs, feet and claws -----------------------------------------------------------
for sx in (-1, 1):
    front = [(sx * 1.0, 0.95, 2.7), (sx * 1.3, 1.35, 1.45), (sx * 1.22, 1.45, 0.45)]
    back = [(sx * 1.1, -1.3, 2.7), (sx * 1.45, -0.7, 1.55), (sx * 1.38, -1.35, 0.75), (sx * 1.32, -1.05, 0.35)]
    tube("Body", front, [0.62, 0.42, 0.32])
    tube("Body", back, [0.72, 0.5, 0.36, 0.3])
    for ankle in (front[-1], back[-1]):
        x, y, _ = ankle
        parts["Body"].add(*C.box((x, y + 0.3, 0.2), (0.38, 0.48, 0.2)))
        for off in (-0.24, 0.0, 0.24):
            parts["Glow"].add(*C.cone_along([(x + off, y + 0.68, 0.24), (x + off, y + 0.95, 0.16), (x + off * 1.2, y + 1.18, 0.0)], [0.11, 0.07, 0.0], 4))

# --- Tail with spikes ----------------------------------------------------------------
tail = [(0, -2.0, 2.6), (0, -3.0, 2.0), (-0.6, -4.0, 1.25), (-1.6, -4.7, 0.65), (-2.8, -4.85, 0.38), (-3.7, -4.45, 0.3)]
tail_r = [0.72, 0.58, 0.45, 0.32, 0.2, 0.06]
tube("Body", tail, tail_r)
for i in range(1, len(tail) - 1):
    p = Vector(tail[i]) + UP * tail_r[i] * 0.85
    spike("Glow", p, (0, 0, 1), 0.9 * tail_r[i] + 0.25, 0.16 * tail_r[i] + 0.08)
# back ridge
for k in range(6):
    y = 1.0 - k * 0.6
    z = 4.15 - k * 0.12
    spike("Glow", (0, y, z), (0, -0.35, 1), 0.55 - k * 0.04, 0.17)

# --- Chest plates ---------------------------------------------------------------------
for k in range(5):
    z = 2.35 + k * 0.38
    y = 1.55 + k * 0.1
    w = 0.7 - k * 0.06
    parts["Plates"].add(*C.box((0, y + 0.55, z), (w, 0.12, 0.16)))

# --- Necks and heads ------------------------------------------------------------------
necks = {
    0: [(0, 1.5, 4.0), (0, 1.95, 5.0), (0, 1.8, 6.0), (0, 2.1, 6.75)],
    -1: [(-0.7, 1.4, 3.9), (-1.4, 1.75, 4.6), (-1.95, 1.8, 5.4), (-2.2, 2.1, 5.85)],
    1: [(0.7, 1.4, 3.9), (1.4, 1.75, 4.6), (1.95, 1.8, 5.4), (2.2, 2.1, 5.85)],
}
for side, path in necks.items():
    radii = [0.58, 0.5, 0.44, 0.4]
    tube("Body", path, radii)
    # plates down the front of the neck, spikes down its back
    for a, b, r in zip(path, path[1:], radii):
        m = (Vector(a) + Vector(b)) / 2
        parts["Plates"].add(*C.box(tuple(m + Vector((0, r * 0.9, 0))), (r * 0.6, 0.1, 0.18)))
        spike("Glow", m + Vector((0, -r * 0.85, r * 0.2)), (0, -0.6, 0.8), 0.45, 0.12)

    base = Vector(path[-1])
    yaw = math.radians(-22 * side)  # the side heads look a little outward
    d = Vector((math.sin(-yaw), math.cos(yaw), -0.12)).normalized()
    s = d.cross(UP).normalized()  # head's right
    u = s.cross(d).normalized()

    def at(f, up=0.0, right=0.0):
        return base + d * f + u * up + s * right

    scale = 1.15 if side == 0 else 1.0
    head = [
        (tuple(at(-0.15)), 0.44 * scale, 0.42 * scale, 2.2),
        (tuple(at(0.35, 0.06)), 0.5 * scale, 0.46 * scale, 2.2),
        (tuple(at(0.85, -0.02)), 0.36 * scale, 0.3 * scale, 2.2),
        (tuple(at(1.35 * scale, -0.06)), 0.27 * scale, 0.19 * scale, 2.2),
    ]
    parts["Body"].add(*C.loft(head, sides=6, up_hint=tuple(u)))
    jaw = [
        (tuple(at(0.25, -0.32)), 0.34 * scale, 0.14, 2.0),
        (tuple(at(0.8, -0.5)), 0.27 * scale, 0.11, 2.0),
        (tuple(at(1.25 * scale, -0.62)), 0.2 * scale, 0.08, 2.0),
    ]
    parts["Body"].add(*C.loft(jaw, sides=6, up_hint=tuple(u)))
    # teeth
    for f in (0.55, 0.85, 1.1):
        for r in (-1, 1):
            parts["Horns"].add(*C.cone_along([tuple(at(f, -0.22, r * 0.2)), tuple(at(f, -0.4, r * 0.2))], [0.05, 0.0], 3))
    # blue fire between the jaws, spilling out
    parts["Glow"].add(*C.cone_along([tuple(at(0.45, -0.3)), tuple(at(1.15, -0.4)), tuple(at(1.75 * scale, -0.62))], [0.17, 0.22, 0.0], 5))
    # eyes
    for r in (-1, 1):
        parts["Glow"].add(*C.cone_along([tuple(at(0.62, 0.2, r * 0.36 * scale)), tuple(at(0.85, 0.17, r * 0.31 * scale))], [0.09, 0.0], 4))
    # horns: a pair swept back, and a small one between them
    for r in (-1, 1):
        p0 = at(0.15, 0.32, r * 0.26)
        parts["Horns"].add(
            *C.cone_along(
                [tuple(p0), tuple(p0 - d * 0.45 + u * 0.55 + s * r * 0.15), tuple(p0 - d * 1.05 + u * 0.75 + s * r * 0.3)],
                [0.14 * scale, 0.08, 0.0],
                5,
            )
        )
        # cheek frill
        parts["Horns"].add(*C.cone_along([tuple(at(0.1, -0.05, r * 0.42)), tuple(at(-0.4, 0.05, r * 0.75))], [0.1, 0.0], 4))
    parts["Horns"].add(*C.cone_along([tuple(at(0.45, 0.42)), tuple(at(0.15, 0.75))], [0.09, 0.0], 4))

# --- Wings ---------------------------------------------------------------------------------


def flame(name, p0, p1, out, length, sx, sway):
    """One curved flame tongue: a wide base on the wing edge, bending to a sharp tip."""
    side = (p1 - p0).normalized()
    tip = (p0 + p1) / 2 + out * length + side * sway
    l1 = p0 + (tip - p0) * 0.55 + side * (sway * 0.6 - 0.12)
    r1 = p1 + (tip - p1) * 0.55 + side * (sway * 0.6 + 0.12)
    verts = [tuple(p0), tuple(p1), tuple(r1), tuple(tip), tuple(l1)]
    faces = [(0, 1, 2, 4), (4, 2, 3)]
    if sx < 0:
        faces = [tuple(reversed(f)) for f in faces]
    parts[name].add(verts, faces)


def wing(sx):
    S = Vector((sx * 1.0, 0.1, 3.9))
    E = Vector((sx * 2.9, -0.55, 5.8))
    W = Vector((sx * 4.6, -0.5, 7.1))
    tips = [
        Vector((sx * 6.7, -0.8, 6.1)),
        Vector((sx * 7.1, -0.95, 3.9)),
        Vector((sx * 5.6, -1.0, 1.9)),
        Vector((sx * 3.4, -0.9, 1.5)),
    ]
    A = Vector((sx * 1.05, -1.7, 3.0))
    # bones
    parts["Horns"].add(*C.cone_along([tuple(S), tuple(E), tuple(W)], [0.28, 0.2, 0.14], 5))
    spike("Horns", W, (sx * 0.2, 0, 1), 0.8, 0.13)
    for t in tips:
        parts["Horns"].add(*C.cone_along([tuple(W), tuple(W + (t - W) * 0.5), tuple(t)], [0.12, 0.08, 0.02], 4))
    # membrane: scalloped edge between the finger tips, out to the flank
    edge = []
    ends = tips + [A]
    for a, b in zip(ends, ends[1:]):
        mid = (a + b) / 2
        mid = mid + (W - mid) * 0.18
        edge += [a, mid]
    edge.append(A)
    verts = [tuple(W)] + [tuple(p) for p in edge] + [tuple(E), tuple(S)]
    faces = [(0, i, i + 1) for i in range(1, len(edge))]
    n = len(verts)
    faces.append((0, len(edge), n - 2))  # W, A, E
    faces.append((n - 2, len(edge), n - 1))  # E, A, S
    if sx < 0:
        faces = [tuple(reversed(f)) for f in faces]
    parts["Wings"].add(verts, faces)
    # flames: an outer ring of deep-blue tongues licking outward and down from the
    # trailing edge (and up from the leading edge), with brighter inner tongues
    burning = [(W + (tips[0] - W) * 0.35, tips[0])] + list(zip(edge, edge[1:]))
    for a, b in burning:
        count = max(2, round((b - a).length / 0.55))
        for k in range(count):
            p0 = a + (b - a) * (k / count)
            p1 = a + (b - a) * ((k + 1) / count)
            pm = (p0 + p1) / 2
            out = (pm - W).normalized()
            out = (out + Vector((0, 0, -0.35 if pm.z < W.z - 1.0 else 0.5))).normalized()
            inset = 0.1
            q0, q1 = p0 + (W - p0).normalized() * inset, p1 + (W - p1).normalized() * inset
            flame("Flame", q0, q1, out, rng.uniform(0.9, 1.9), sx, rng.uniform(-0.35, 0.35))
            if k % 2 == 0:
                c0, c1 = p0 + (W - p0).normalized() * 0.5, p1 + (W - p1).normalized() * 0.5
                flame("FlameInner", c0, c1, out, rng.uniform(0.7, 1.2), sx, rng.uniform(-0.25, 0.25))


for sx in (-1, 1):
    wing(sx)

# --- Build ------------------------------------------------------------------------------------
objs = []
for name, b in parts.items():
    obj = b.build(coll, name, mat=mats[name], smooth=False)
    C.recalc_normals(obj)
    if name in ("Wings", "Flame", "FlameInner"):
        sol = obj.modifiers.new("Thickness", "SOLIDIFY")
        sol.thickness = 0.07
        sol.offset = 0
    objs.append(obj)

lo, hi = C.world_extents(objs)
tris = sum(C.triangle_count(o) for o in objs)
print(f"Hydra extents {tuple(round(v, 2) for v in lo)} .. {tuple(round(v, 2) for v in hi)}, {tris} triangles")
