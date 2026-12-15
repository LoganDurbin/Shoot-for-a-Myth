"""Shared helpers for the Shoot for a Myth Blender asset scripts.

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
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [o for o in coll.objects if o.type == "MESH"]
    for obj in meshes:
        clash = bpy.data.meshes.get(obj.name)
        if clash is not None and clash is not obj.data:
            if not any(o.data == clash for o in bpy.data.objects):
                bpy.data.meshes.remove(clash, do_unlink=True)
        obj.data.name = obj.name
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
        export_materials="EXPORT",
    )
    return path
