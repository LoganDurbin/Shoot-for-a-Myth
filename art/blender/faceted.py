"""Faceted low-poly creature helpers (the Hydra's style), shared by beasts_faceted.py.

Conventions (sfam_common): 1 BU = 1 stud, Z up, the creature faces +Y, origin at its
feet. Flat shading and low side counts give the faceted look; nothing is subdivided.
Each part becomes one MeshPart; its Roblox Material and Color come from `look`.
"""

import importlib
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfam_common as C  # noqa: E402

importlib.reload(C)
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

UP = Vector((0, 0, 1))
EXPORTS = r"D:\Projects\Mythical Basketball\SFAM_Exports"


def rgb(c):
    return tuple(v / 255 for v in c)


class Beast:
    """look: {part: (Roblox material name, (r, g, b))}. `sheets` are thin parts
    (membranes, feathers, flames) that get a Solidify modifier."""

    def __init__(self, name, look, sheets=()):
        self.name = name
        self.look = look
        self.sheets = set(sheets)
        self.coll = C.fresh_collection("SFAM_" + name)
        self.parts = {p: C.Builder() for p in look}

    # --- primitives ---------------------------------------------------------------
    def loft(self, part, secs, sides=6, up=(0, 0, 1)):
        self.parts[part].add(*C.loft(secs, sides=sides, up_hint=tuple(up)))

    def tube(self, part, pts, radii, sides=6, exponent=2.0):
        self.loft(part, [(p, r, r, exponent) for p, r in zip(pts, radii)], sides)

    def cone(self, part, pts, radii, sides=5):
        self.parts[part].add(*C.cone_along([tuple(p) for p in pts], radii, sides))

    def spike(self, part, base, direction, length, r, sides=4):
        b = Vector(base)
        d = Vector(direction).normalized()
        self.cone(part, [b, b + d * length * 0.55, b + d * length], [r, r * 0.55, 0.0], sides)

    def box(self, part, centre, half):
        self.parts[part].add(*C.box(tuple(centre), tuple(half)))

    def ball(self, part, centre, rx, ry=None, rz=None, sides=8, rings=5):
        ry = rx if ry is None else ry
        rz = rx if rz is None else rz
        cx, cy, cz = centre
        secs = []
        for k in range(rings + 1):
            a = -math.pi / 2 + math.pi * k / rings
            s = max(math.cos(a), 0.04)
            secs.append(((cx, cy, cz + rz * math.sin(a)), ry * s, rx * s, 2.0))
        self.loft(part, secs, sides, up=(1, 0, 0))

    def crystal(self, part, base, direction, length, r):
        """A hexagonal prism with a pointed tip."""
        b = Vector(base)
        d = Vector(direction).normalized()
        self.cone(part, [b, b + d * length * 0.7, b + d * length], [r, r, 0.0], 6)

    def lathe(self, part, profile, sides=12, centre=(0, 0, 0), closed=True):
        """A solid of revolution about Z through `profile` [(r, z)], e.g. a basin
        wall going up the outside and down the inside. closed joins the last point
        back to the first."""
        cx, cy, cz = centre
        verts, faces = [], []
        for r, z in profile:
            for k in range(sides):
                a = 2 * math.pi * k / sides
                verts.append((cx + r * math.cos(a), cy + r * math.sin(a), cz + z))
        n = len(profile)
        last = n if closed else n - 1
        for i in range(last):
            j = (i + 1) % n
            for k in range(sides):
                k2 = (k + 1) % sides
                faces.append((i * sides + k, i * sides + k2, j * sides + k2, j * sides + k))
        if not closed:
            for ring, rev in ((0, True), (n - 1, False)):
                verts.append((cx, cy, cz + profile[ring][1]))
                c = len(verts) - 1
                for k in range(sides):
                    f = (ring * sides + k, ring * sides + (k + 1) % sides, c)
                    faces.append(tuple(reversed(f)) if rev else f)
        self.parts[part].add(verts, faces)

    def sheet(self, part, verts, faces, flip=False):
        if flip:
            faces = [tuple(reversed(f)) for f in faces]
        self.parts[part].add([tuple(v) for v in verts], faces)

    def tongue(self, part, p0, p1, out, length, sway, flip=False):
        """A curved flat blade (flame, feather, fin ray) from a wide base to a tip."""
        p0, p1, out = Vector(p0), Vector(p1), Vector(out).normalized()
        side = (p1 - p0).normalized()
        tip = (p0 + p1) / 2 + out * length + side * sway
        l1 = p0 + (tip - p0) * 0.55 + side * (sway * 0.6 - 0.1)
        r1 = p1 + (tip - p1) * 0.55 + side * (sway * 0.6 + 0.1)
        self.sheet(part, [p0, p1, r1, tip, l1], [(0, 1, 2, 4), (4, 2, 3)], flip)

    # --- output ---------------------------------------------------------------------
    def finish(self, thickness=0.07):
        objs = []
        for name, b in self.parts.items():
            if not b.verts:
                continue
            mat = C.flat_material(f"{self.name}_{name}", rgb(self.look[name][1]))
            # Object names are unique across the file, so prefix the beast's Id; the
            # Studio install step strips it from the MeshPart names.
            obj = b.build(self.coll, f"{self.name}_{name}", mat=mat, smooth=False)
            C.recalc_normals(obj)
            if name in self.sheets:
                sol = obj.modifiers.new("Thickness", "SOLIDIFY")
                sol.thickness = thickness
                sol.offset = 0
            objs.append(obj)
        lo, hi = C.world_extents(objs)
        tris = sum(C.triangle_count(o) for o in objs)
        print(f"{self.name}: {tuple(round(v, 2) for v in lo)} .. {tuple(round(v, 2) for v in hi)}, {tris} tris")
        return objs

    def export(self):
        """Exports SFAM_<name> as <name>.glb and writes <name>.json: each part's
        bounding-box centre (Blender) and its Roblox material and colour, which the
        Studio install step reads."""
        path = os.path.join(EXPORTS, self.name + ".glb")
        C.export_glb(self.coll, path)
        dg = bpy.context.evaluated_depsgraph_get()
        info = {}
        for o in self.coll.objects:
            ev = o.evaluated_get(dg)
            me = ev.to_mesh()
            ws = [o.matrix_world @ v.co for v in me.vertices]
            lo = Vector((min(v.x for v in ws), min(v.y for v in ws), min(v.z for v in ws)))
            hi = Vector((max(v.x for v in ws), max(v.y for v in ws), max(v.z for v in ws)))
            c = (lo + hi) / 2
            part = o.name[len(self.name) + 1 :]
            info[o.name] = {"part": part, "centre": [round(c.x, 4), round(c.y, 4), round(c.z, 4)], "material": self.look[part][0], "color": list(self.look[part][1])}
            ev.to_mesh_clear()
        with open(os.path.join(EXPORTS, self.name + ".json"), "w") as f:
            json.dump(info, f)
        return path


# --- body plans ------------------------------------------------------------------------
def frame(base, d):
    """A head frame: at(f, up, right) walks along d from base."""
    base, d = Vector(base), Vector(d).normalized()
    s = d.cross(UP).normalized()
    u = s.cross(d).normalized()

    def at(f, up=0.0, right=0.0):
        return base + d * f + u * up + s * right

    return at, d, u, s


def leg(b, part, pts, radii, foot_part, foot="hoof", claw_part=None, foot_size=1.0):
    b.tube(part, pts, radii)
    x, y, _ = pts[-1]
    k = foot_size
    if foot == "hoof":
        b.loft(foot_part, [((x, y + 0.05, 0.0), 0.2 * k, 0.2 * k, 2.0), ((x, y + 0.05, 0.22 * k), 0.17 * k, 0.16 * k, 2.0)], 6)
    else:
        b.box(foot_part, (x, y + 0.22 * k, 0.15 * k), (0.28 * k, 0.36 * k, 0.15 * k))
        if claw_part:
            for off in (-0.18, 0.0, 0.18):
                o = off * k
                b.cone(claw_part, [(x + o, y + 0.5 * k, 0.18 * k), (x + o, y + 0.72 * k, 0.1 * k), (x + o * 1.2, y + 0.9 * k, 0.0)], [0.08 * k, 0.05 * k, 0.0], 4)


def bat_wing(b, sx, S, E, W, tips, A, bone, membrane, scallop=0.18):
    S, E, W, A = Vector(S), Vector(E), Vector(W), Vector(A)
    tips = [Vector(t) for t in tips]
    b.cone(bone, [S, E, W], [0.2, 0.15, 0.1], 5)
    b.spike(bone, W, (sx * 0.2, 0, 1), 0.5, 0.09)
    for t in tips:
        b.cone(bone, [W, W + (t - W) * 0.5, t], [0.09, 0.06, 0.02], 4)
    edge = []
    ends = tips + [A]
    for a, c in zip(ends, ends[1:]):
        mid = (a + c) / 2
        edge += [a, mid + (W - mid) * scallop]
    edge.append(A)
    verts = [W] + edge + [E, S]
    faces = [(0, i, i + 1) for i in range(1, len(edge))]
    n = len(verts)
    faces += [(0, len(edge), n - 2), (n - 2, len(edge), n - 1)]
    b.sheet(membrane, verts, faces, flip=sx < 0)
    return edge, W


def feather_wing(b, sx, root, part, tip_part, span=3.0, rise=1.6, drop=1.4, count=8, rng=None):
    """A spread bird wing: an arm out from `root`, with long feathers hanging off it."""
    import random

    rng = rng or random.Random(1)
    root = Vector(root)
    elbow = root + Vector((sx * span * 0.45, -0.2, rise * 0.75))
    tip = root + Vector((sx * span, -0.35, rise))
    b.cone(part, [root, elbow, tip], [0.28, 0.2, 0.06], 5)
    arm = [root + (elbow - root) * t for t in (0.2, 0.6)] + [elbow + (tip - elbow) * t for t in (0.0, 0.35, 0.7, 1.0)]
    for i in range(count):
        t = i / (count - 1)
        k = t * (len(arm) - 1)
        j = min(int(k), len(arm) - 2)
        p = arm[j] + (arm[j + 1] - arm[j]) * (k - j)
        out = Vector((sx * (0.25 + 0.9 * t), -0.15, -1.0)).normalized()
        length = drop * (0.75 + 0.5 * t) + rng.uniform(-0.1, 0.1)
        w = 0.32 - 0.1 * t
        side = Vector((sx, 0, 0.25 * t)).normalized()
        b.tongue(part, p - side * w, p + side * w, out, length * 0.62, 0.0, flip=sx < 0)
        b.tongue(tip_part, p - side * w * 0.9 + out * length * 0.45, p + side * w * 0.9 + out * length * 0.45, out, length * 0.55, rng.uniform(-0.08, 0.08), flip=sx < 0)
