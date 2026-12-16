"""Court arena kit: the seated crowd, in row segments.

A segment is 22.5 studs of one stand row (along Y in Blender) with up to 9 seated fans,
2.5 studs apart, facing +X (the court, for the -X stands; the +X stands use copies
turned 180 degrees). The origin is on the bench top under the middle seat.

Each segment is split by colour group so every placed copy can be recoloured in Studio:
- CrowdShirts1..4: torso and sleeves of fans 0,4,8 / 1,5 / 2,6 / 3,7 (seat index mod 4).
- CrowdSkin1..2: heads of the even / odd seats.
- CrowdHair1..2: hair of the even / odd seats.
- CrowdPants: legs of every fan.
Two variants: A (calmer: hands on knees, clapping) and B (cheering, arms up), with
different empty seats. Names are CrowdA_<group> and CrowdB_<group>.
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

coll = C.fresh_collection("SFAM_ArenaKit")
M = {
    "shirt": C.flat_material("SFAM_Shirt", (0.9, 0.35, 0.1)),
    "skin": C.flat_material("SFAM_Skin", (0.8, 0.55, 0.4)),
    "hair": C.flat_material("SFAM_Hair", (0.1, 0.06, 0.04)),
    "pants": C.flat_material("SFAM_Pants", (0.1, 0.12, 0.2)),
}
SEATS = 9
SPACING = 2.5

POSES = {
    # (elbow, hand) offsets from the shoulder, for the +Y arm; the -Y arm mirrors Y.
    "knees": ((0.25, 0.04, -0.65), (0.7, -0.1, -1.05)),
    "clap": ((0.38, 0.02, -0.5), (0.62, -0.32, -0.08)),
    "up": ((0.08, 0.14, 0.62), (0.14, 0.2, 1.38)),
    "wave": ((0.15, 0.2, 0.45), (0.05, 0.42, 1.1)),
}


def fan(groups, y, rng, pose_l, pose_r):
    s = rng.uniform(0.92, 1.08)  # body size
    lean = rng.uniform(-0.08, 0.1)
    # Legs: thigh forward, shin down to the step below.
    for side in (-1, 1):
        yy = y + side * 0.19 * s
        groups["pants"].add(*C.cone_along([(-0.05, yy, 0.12), (0.95 * s, yy, 0.14), (1.02 * s, yy, -1.3)],
                                          [0.17 * s, 0.16 * s, 0.13 * s], sides=4))
    # Torso: hips to shoulders, slightly leaning.
    secs = [((0.0, y, 0.0), 0.36 * s, 0.22 * s, 2.6), ((lean * 0.5, y, 0.8 * s), 0.34 * s, 0.21 * s, 2.6),
            ((lean, y, 1.42 * s), 0.42 * s, 0.22 * s, 3.0), ((lean, y, 1.6 * s), 0.2 * s, 0.14 * s, 2.0)]
    shirt = groups["shirt"]
    shirt.add(*C.loft(secs, sides=6, up_hint=(1, 0, 0)))
    # Arms (sleeves, in the shirt colour).
    for side, pose in ((1, pose_l), (-1, pose_r)):
        elbow, hand = POSES[pose]
        sh = (lean, y + side * 0.44 * s, 1.36 * s)
        el = (sh[0] + elbow[0] * s, sh[1] + side * elbow[1] * s, sh[2] + elbow[2] * s)
        ha = (sh[0] + hand[0] * s, sh[1] + side * hand[1] * s, sh[2] + hand[2] * s)
        shirt.add(*C.cone_along([sh, el, ha], [0.13 * s, 0.12 * s, 0.11 * s], sides=4))
    # Head and hair.
    hx, hz = lean + rng.uniform(-0.03, 0.05), 1.62 * s
    r = 0.4 * s
    head = [((hx, y, hz + 0.05), r * 0.45, r * 0.45, 2.0), ((hx, y, hz + 0.3 * r * 2), r * 0.95, r * 0.9, 2.0),
            ((hx, y, hz + 0.62 * r * 2), r, r * 0.95, 2.0), ((hx, y, hz + 0.95 * r * 2), r * 0.55, r * 0.5, 2.0)]
    groups["skin"].add(*C.loft(head, sides=6, up_hint=(1, 0, 0)))
    style = rng.random()
    top = hz + 0.95 * r * 2
    if style < 0.8:  # a cap of hair over the crown and back of the head
        hair = [((hx - 0.06, y, hz + 0.5 * r * 2), r * 1.04, r * 1.0, 2.0),
                ((hx - 0.04, y, hz + 0.85 * r * 2), r * 0.85, r * 0.8, 2.0),
                ((hx - 0.02, y, top + 0.1), r * 0.35, r * 0.3, 2.0)]
        groups["hair"].add(*C.loft(hair, sides=6, up_hint=(1, 0, 0)))
    else:  # a beanie-like puff
        groups["hair"].add(*C.loft([((hx, y, top - 0.15), r * 0.75, r * 0.7, 2.0), ((hx, y, top + 0.25), r * 0.5, r * 0.5, 2.0)],
                                   sides=6, up_hint=(1, 0, 0)))


def segment(variant, empty, pose_pick, seed):
    rng = random.Random(seed)
    shirts = [C.Builder() for _ in range(4)]
    skins = [C.Builder() for _ in range(2)]
    hairs = [C.Builder() for _ in range(2)]
    pants = C.Builder()
    for i in range(SEATS):
        if i in empty:
            continue
        y = (i - (SEATS - 1) / 2) * SPACING + rng.uniform(-0.25, 0.25)
        groups = {"shirt": shirts[i % 4], "skin": skins[i % 2], "hair": hairs[i % 2], "pants": pants}
        pl, pr = pose_pick(rng)
        fan(groups, y, rng, pl, pr)
    at_x = {"A": 0.0, "B": 8.0}[variant]
    objs = []
    for k, b in enumerate(shirts):
        objs.append(build(b, f"Crowd{variant}_Shirts{k + 1}", "shirt", at_x))
    for k, b in enumerate(skins):
        objs.append(build(b, f"Crowd{variant}_Skin{k + 1}", "skin", at_x))
    for k, b in enumerate(hairs):
        objs.append(build(b, f"Crowd{variant}_Hair{k + 1}", "hair", at_x))
    objs.append(build(pants, f"Crowd{variant}_Pants", "pants", at_x))
    return objs


def build(builder, name, mat, at_x):
    obj = builder.build(coll, name, mat=M[mat], smooth=False)
    C.recalc_normals(obj)
    C.set_origin(obj, (0, 0, 0))
    obj.location.x = at_x
    return obj


def calm(rng):
    roll = rng.random()
    if roll < 0.55:
        return "knees", "knees"
    if roll < 0.85:
        return "clap", "clap"
    return ("wave", "knees") if rng.random() < 0.5 else ("knees", "wave")


def cheer(rng):
    roll = rng.random()
    if roll < 0.45:
        return "up", "up"
    if roll < 0.7:
        return ("up", "knees") if rng.random() < 0.5 else ("knees", "up")
    if roll < 0.85:
        return "clap", "clap"
    return "wave", "wave"


segment("A", {2, 7}, calm, 21)
segment("B", {1, 6}, cheer, 22)

bpy.context.view_layer.update()
report = {}
for o in coll.objects:
    lo, hi = C.world_extents([o])
    report[o.name] = {"tris": C.triangle_count(o), "min": tuple(round(c, 2) for c in lo), "max": tuple(round(c, 2) for c in hi)}
print(report)
print("total", sum(r["tris"] for r in report.values()))
