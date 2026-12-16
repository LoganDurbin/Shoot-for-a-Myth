"""Shape helpers shared by the beast scripts (beasts_*.py).

Call target(collection, material) once, then build each part with the
helpers. Every beast stands on the origin and faces Blender -Y.
"""

import math

import sfam_common as C
from mathutils import Vector

_target = {"coll": None, "mat": None}


def target(coll, mat):
    """Sets the collection and material that build() and eyes() use."""
    _target["coll"], _target["mat"] = coll, mat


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
    obj = builder.build(_target["coll"], name, mat=_target["mat"], smooth=smooth)
    C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


def mirror(fn):
    for s in (-1, 1):
        fn(s)


def disc(b, centre, normal, r, thick, sides=8):
    """A closed flat disc (a coin, a spot) facing along `normal`."""
    c, n = Vector(centre), Vector(normal).normalized()
    h = thick / 2
    pts = [c - n * h, c - n * (h * 0.9), c + n * (h * 0.9), c + n * h]
    b.add(*C.cone_along([tuple(p) for p in pts], [0.0, r, r, 0.0], sides=sides))


# --- detail helpers (the dragon statue's methods, for creatures) ----------------------
def skin(name, at_x, points, edges, roots=(0,), subdiv=2):
    """A sculpted, organic body from a network of (x, y, z, r) or (x, y, z, rx, ry)
    nodes joined by edges (the Skin modifier, then subdivision). One root per
    connected piece."""
    import bpy

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([p[:3] for p in points], edges, [])
    obj = bpy.data.objects.new(name, mesh)
    _target["coll"].objects.link(obj)
    mod = obj.modifiers.new("Skin", "SKIN")
    mod.use_smooth_shade = True
    layer = mesh.skin_vertices[0].data
    for i, p in enumerate(points):
        layer[i].radius = (p[3], p[3]) if len(p) == 4 else (p[3], p[4])
        layer[i].use_root = i in roots
    if subdiv:
        sub = obj.modifiers.new("Subdivision", "SUBSURF")
        sub.levels = sub.render_levels = subdiv
    mesh.materials.append(_target["mat"])
    obj.location.x = at_x
    return obj


def _texture(kind, size):
    import bpy

    name = f"SFAM_{kind}_{size}"
    tex = bpy.data.textures.get(name)
    if tex is None:
        if kind == "scales":
            tex = bpy.data.textures.new(name, "VORONOI")
            tex.distance_metric = "DISTANCE"
            tex.color_mode = "INTENSITY"
            tex.weight_1, tex.weight_2, tex.weight_3, tex.weight_4 = -1.0, 1.0, 0.0, 0.0
            tex.noise_intensity = 2.5
        else:  # "lumps": soft cloudy bumps (skin, cloth, bark, sacking)
            tex = bpy.data.textures.new(name, "CLOUDS")
            tex.noise_depth = 2
        tex.noise_scale = size
    return tex


def roughen(obj, kind, strength, size, stretch=(1.0, 1.0, 1.0), levels=0, mid=0.5):
    """Surface detail by displacement: "lumps" (wrinkled skin, cloth, sacking) or
    "scales" (Voronoi plates). `stretch` scales the pattern along X, Y, Z: a tall Z
    stretch turns lumps into hanging cloth folds. `levels` adds subdivision first."""
    import bpy

    if levels:
        sub = obj.modifiers.new("Detail", "SUBSURF")
        sub.levels = sub.render_levels = levels
    disp = obj.modifiers.new(f"Displace_{kind}", "DISPLACE")
    disp.texture = _texture(kind, size)
    disp.strength = strength
    disp.mid_level = mid
    disp.texture_coords = "OBJECT"
    if stretch != (1.0, 1.0, 1.0):
        helpers = bpy.data.collections.get("SFAM_TexSpace")
        if helpers is None:  # kept out of every exported collection
            helpers = bpy.data.collections.new("SFAM_TexSpace")
            bpy.context.scene.collection.children.link(helpers)
        name = f"{obj.name}_TexSpace"
        old = bpy.data.objects.get(name)
        if old is not None:
            bpy.data.objects.remove(old, do_unlink=True)
        space = bpy.data.objects.new(name, None)
        helpers.objects.link(space)
        space.location = obj.location
        space.scale = stretch
        disp.texture_coords_object = space
    return obj


class Surface:
    """Snaps points onto an object's finished (evaluated) surface."""

    def __init__(self, obj):
        import bpy
        from mathutils.bvhtree import BVHTree

        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(obj.evaluated_get(dg), dg)  # object space

    def at(self, p, lift=0.0):
        """(point, normal) on the surface nearest p, raised `lift` along the normal.
        Points are in the beast's own space (before its X layout offset)."""
        loc, nor, _, _ = self.bvh.find_nearest(Vector(p))
        if loc is None:
            return Vector(p), Vector((0, 0, 1))
        return loc + nor * lift, nor

    def along(self, pts, lift=0.0):
        return [tuple(self.at(p, lift)[0]) for p in pts]


def blade(b, path, widths, thick, face=(0, -1, 0), sides=10):
    """A flat, pointed blade along `path` (ears, leaves, feathers, fins, horns cut
    flat): widths taper to 0 at the tip; its broad side faces `face`."""
    secs = []
    n = len(path)
    for i, (p, w) in enumerate(zip(path, widths)):
        t = thick * (1.0 - 0.7 * i / max(n - 1, 1))
        secs.append((p, max(w, 0.004), max(t, 0.004), 2.0))
    b.add(*C.loft(secs, sides=sides, up_hint=face))


def ring_path(centre, rx, ry, n=16, z_wave=0.0, waves=0):
    """Points round a horizontal ellipse (belts, collars, bands)."""
    cx, cy, cz = centre
    return [
        (cx + rx * math.cos(2 * math.pi * k / n), cy + ry * math.sin(2 * math.pi * k / n),
         cz + z_wave * math.sin(waves * 2 * math.pi * k / n))
        for k in range(n + 1)
    ]


def rope(b, path, r, twists=3.0, strands=2, sides=5):
    """A twisted rope along `path`: `strands` helical tubes."""
    pts = [Vector(p) for p in path]
    total = sum((pts[i + 1] - pts[i]).length for i in range(len(pts) - 1))
    # resample densely so the twist reads
    dense, acc = [], 0.0
    for i in range(len(pts) - 1):
        a, c = pts[i], pts[i + 1]
        seg = (c - a).length
        steps = max(2, int(seg / (r * 2.0)))
        for k in range(steps):
            dense.append((a + (c - a) * (k / steps), acc + seg * k / steps))
        acc += seg
    dense.append((pts[-1], total))
    for s in range(strands):
        out = []
        for i, (p, dist) in enumerate(dense):
            nxt = dense[min(i + 1, len(dense) - 1)][0]
            prv = dense[max(i - 1, 0)][0]
            axis = (nxt - prv).normalized()
            side = axis.orthogonal().normalized()
            up = axis.cross(side)
            a = 2 * math.pi * (twists * dist / max(r * 8, 1e-3) + s / strands)
            out.append(tuple(p + (side * math.cos(a) + up * math.sin(a)) * r * 0.55))
        b.add(*C.cone_along(out, [r * 0.62] * len(out), sides=sides))


def preview(coll, look):
    """Colours each part in Blender from `look`: {part: (hex colour, Roblox material)},
    the same table used when the parts are dressed in Studio."""
    import bpy

    def lin(h):
        c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
        return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

    for o in coll.objects:
        part = o.name.split("_", 1)[1]
        hexc, material = look.get(part, ("c8c8c8", "SmoothPlastic"))
        m = bpy.data.materials.get(f"prev_{o.name}") or bpy.data.materials.new(f"prev_{o.name}")
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (*lin(hexc), 1)
        bsdf.inputs["Metallic"].default_value = 1.0 if material in ("Metal", "Foil") else 0.0
        bsdf.inputs["Roughness"].default_value = 0.35 if material in ("Metal", "Foil", "Neon") else 0.8
        o.data.materials.clear()
        o.data.materials.append(m)
