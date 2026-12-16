"""Shared helpers for the Mythical Basketball Blender asset scripts.

Run an asset script inside Blender (Scripting tab, or the MCP add-on) with:
    exec(open(r"<repo>/art/blender/<asset>.py").read())

Conventions (see CLAUDE.md "Unit art" / "Map"):
- 1 Blender unit = 1 stud. Studio rescales on import, so the size is checked there.
- Z is up. The asset faces +Y in Blender, which becomes -Z in Roblox after the glTF
  axis conversion (Blender (x, y, z) -> Roblox (x, z, -y)).
- The origin is at the feet (ground level, centre of the footprint).
- One mesh object per Roblox material. Each object is named after the MeshPart it
  becomes; the Roblox Material and Color are set in Studio, not baked into textures.
"""

import bpy
import bmesh
from mathutils import Vector


def fresh_collection(name):
    """Create (or empty) a top-level collection named `name` and return it."""
    coll = bpy.data.collections.get(name)
    if coll is None:
        coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(coll)
    for obj in list(coll.objects):
        mesh = obj.data if obj.type == "MESH" else None
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh is not None and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    return coll


def flat_material(name, rgb):
    """A plain Principled material, for previews in Blender only."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    return mat


def skin_object(coll, name, points, edges, root=0, subdiv=1, mat=None):
    """Build a skinned tube network.

    points: list of (x, y, z, radius) or (x, y, z, rx, ry).
    edges:  list of (i, j) index pairs.
    """
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([p[:3] for p in points], edges, [])
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    skin = obj.modifiers.new("Skin", "SKIN")
    skin.use_smooth_shade = True
    layer = mesh.skin_vertices[0].data
    for i, p in enumerate(points):
        if len(p) == 4:
            layer[i].radius = (p[3], p[3])
        else:
            layer[i].radius = (p[3], p[4])
        layer[i].use_root = i == root
    if subdiv:
        sub = obj.modifiers.new("Subdivision", "SUBSURF")
        sub.levels = subdiv
        sub.render_levels = subdiv
    if mat is not None:
        mesh.materials.append(mat)
    return obj


def mesh_object(coll, name, verts, faces, mat=None, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.validate()
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    if mat is not None:
        mesh.materials.append(mat)
    return obj


def cone_along(points, radii, sides=6):
    """Verts and faces for a tapered tube through `points` (a horn, claw or spike).

    The last radius may be 0 for a sharp tip.
    """
    verts, faces = [], []
    pts = [Vector(p) for p in points]
    rings = []
    for i, (p, r) in enumerate(zip(pts, radii)):
        nxt = pts[min(i + 1, len(pts) - 1)]
        prv = pts[max(i - 1, 0)]
        axis = (nxt - prv).normalized()
        side = axis.orthogonal().normalized()
        up = axis.cross(side).normalized()
        if r <= 0.0:
            verts.append(tuple(p))
            rings.append([len(verts) - 1])
            continue
        ring = []
        for k in range(sides):
            import math

            a = 2 * math.pi * k / sides
            v = p + (side * math.cos(a) + up * math.sin(a)) * r
            verts.append(tuple(v))
            ring.append(len(verts) - 1)
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        if len(b) == 1:
            for k in range(len(a)):
                faces.append((a[k], a[(k + 1) % len(a)], b[0]))
        else:
            for k in range(len(a)):
                faces.append((a[k], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k]))
    if len(rings[0]) > 1:
        faces.append(tuple(reversed(rings[0])))
    return verts, faces


def mirror_x(points):
    return [(-p[0], *p[1:]) for p in points]


class Builder:
    """Accumulates verts and faces from several pieces into one mesh."""

    def __init__(self):
        self.verts = []
        self.faces = []

    def add(self, verts, faces):
        off = len(self.verts)
        self.verts.extend(tuple(v) for v in verts)
        self.faces.extend(tuple(off + k for k in f) for f in faces)

    def build(self, coll, name, mat=None, smooth=False):
        return mesh_object(coll, name, self.verts, self.faces, mat=mat, smooth=smooth)


def loft(sections, sides=16, up_hint=(0.0, 0.0, 1.0), cap_start=True, cap_end=True):
    """Verts and faces for a tube through superellipse cross-sections.

    sections: list of (centre, half_width, half_height, exponent[, tilt_degrees]).
    half_width runs along the section's side axis (horizontal), half_height along its up
    axis (nearest to up_hint). exponent 2 is an ellipse; 3-5 gives the squarer, chiselled
    sections a carved statue needs. Rings are aligned so a twisted loft can't happen.
    """
    import math

    pts = [Vector(s[0]) for s in sections]
    hint = Vector(up_hint)
    verts, faces, rings = [], [], []
    for i, sec in enumerate(sections):
        c, w, h, n = Vector(sec[0]), sec[1], sec[2], sec[3]
        tilt = math.radians(sec[4]) if len(sec) > 4 else 0.0
        nxt = pts[min(i + 1, len(pts) - 1)]
        prv = pts[max(i - 1, 0)]
        axis = (nxt - prv).normalized()
        up = hint - axis * hint.dot(axis)
        if up.length < 1e-4:
            up = axis.orthogonal()
        up.normalize()
        side = axis.cross(up).normalized()
        if tilt:
            side, up = (
                side * math.cos(tilt) + up * math.sin(tilt),
                up * math.cos(tilt) - side * math.sin(tilt),
            )
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            ca, sa = math.cos(a), math.sin(a)
            x = w * math.copysign(abs(ca) ** (2.0 / n), ca)
            y = h * math.copysign(abs(sa) ** (2.0 / n), sa)
            verts.append(tuple(c + side * x + up * y))
            ring.append(len(verts) - 1)
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            faces.append((a[k], b[k], b[(k + 1) % sides], a[(k + 1) % sides]))
    if cap_start:
        verts.append(tuple(pts[0]))
        ci = len(verts) - 1
        r = rings[0]
        for k in range(sides):
            faces.append((r[(k + 1) % sides], ci, r[k]))
    if cap_end:
        verts.append(tuple(pts[-1]))
        ci = len(verts) - 1
        r = rings[-1]
        for k in range(sides):
            faces.append((r[k], ci, r[(k + 1) % sides]))
    return verts, faces


def box(centre, half):
    """Verts and faces for an axis-aligned box (outward normals)."""
    cx, cy, cz = centre
    hx, hy, hz = half
    v = [(cx + sx * hx, cy + sy * hy, cz + sz * hz) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    f = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    return v, f


def set_origin(obj, origin):
    """Move obj's origin to `origin` (world) without moving its geometry."""
    from mathutils import Matrix

    o = Vector(origin) - obj.location
    obj.data.transform(Matrix.Translation(-o))
    obj.location = Vector(origin)


def recalc_normals(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def surface_veins(target, seeds, rng, steps=10, step_len=0.7, radius=0.14, lift=0.06, sides=4):
    """Glowing cracks traced over `target`'s evaluated surface.

    seeds: list of (point near the surface, rough direction). Each vein wanders from its
    seed, snapped back onto the surface every step, and forks once. Returns a Builder.
    """
    from mathutils.bvhtree import BVHTree

    dg = bpy.context.evaluated_depsgraph_get()
    ev = target.evaluated_get(dg)
    bvh = BVHTree.FromObject(ev, dg)
    mw = target.matrix_world
    inv = mw.inverted()
    out = Builder()

    def trace(start, direction, n, r0):
        loc, nor, _, _ = bvh.find_nearest(inv @ Vector(start))
        if loc is None:
            return
        p = mw @ loc
        d = Vector(direction).normalized()
        path, normals = [p], [nor]
        for _ in range(n):
            jitter = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * 0.55
            d = (d + jitter).normalized()
            loc, nor, _, _ = bvh.find_nearest(inv @ (path[-1] + d * step_len))
            if loc is None:
                break
            q = mw @ loc
            d = (q - path[-1]).normalized() if (q - path[-1]).length > 1e-4 else d
            path.append(q)
            normals.append(nor)
        if len(path) < 3:
            return
        lifted = [p + (mw.to_3x3() @ nr).normalized() * lift for p, nr in zip(path, normals)]
        radii = [r0 * (1.0 - 0.75 * i / (len(lifted) - 1)) for i in range(len(lifted))]
        radii[-1] = 0.0
        out.add(*cone_along([tuple(p) for p in lifted], radii, sides))
        return lifted

    for start, direction in seeds:
        main = trace(start, direction, steps, radius)
        if main and len(main) > 4:
            k = rng.randint(2, len(main) - 3)
            side = Vector(direction).cross(Vector((0, 0, 1)))
            if side.length < 1e-3:
                side = Vector((1, 0, 0))
            fork = (Vector(direction) + side.normalized() * rng.choice((-1, 1))).normalized()
            trace(tuple(main[k]), tuple(fork), steps // 2, radius * 0.7)
    return out


def triangle_count(obj):
    """Triangles after modifiers."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = ev.to_mesh()
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    ev.to_mesh_clear()
    return tris


def world_extents(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for obj in objs:
        ev = obj.evaluated_get(dg)
        me = ev.to_mesh()
        for v in me.vertices:
            w = obj.matrix_world @ v.co
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
        ev.to_mesh_clear()
    return lo, hi


def export_glb(coll, path):
    """Export only this collection's meshes as GLB with modifiers applied.

    Mesh data is renamed to match its object, so the MeshParts get clean names.
    """
    meshes = [o for o in coll.objects if o.type == "MESH"]
    for obj in meshes:
        clash = bpy.data.meshes.get(obj.name)
        if clash is not None and clash is not obj.data:
            if not any(o.data == clash for o in bpy.data.objects):
                bpy.data.meshes.remove(clash, do_unlink=True)
        obj.data.name = obj.name
    # Export the collection itself, not the selection: hidden objects in other
    # collections can stay selected and would otherwise be exported too.
    layer = bpy.context.view_layer.layer_collection.children[coll.name]
    was_hidden = layer.hide_viewport
    layer.hide_viewport = False
    bpy.context.view_layer.active_layer_collection = layer
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_active_collection=True,
        use_active_collection_with_nested=False,
        use_selection=False,
        export_apply=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
        export_materials="EXPORT",
    )
    layer.hide_viewport = was_hidden
    return path
