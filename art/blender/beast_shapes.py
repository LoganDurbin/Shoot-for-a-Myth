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
