# Adding a stage

Stages run back from the court along +Z, each in its own `Workspace.Map.ShootingArea.Section<N>_<Name>`. This note records what a new stage must move, what limits it, and the order of work. Measurements are from 2026-12-15 (rim at y 13).

## Layout of a stage

| Stage | Section | Divider z | Floor z | Spots (z) | SpotIndex |
|---|---|---|---|---|---|
| 1 Court | `Section1_Court` | — | 0–104 | 26, 30.5, 36, 43, 54, 97 | 1–6 |
| 2 Enchanted Forest | `Section2_Forest` | 104 | 104–208 | 116, 138, 162, 188 | 7–10 |
| 3 Volcanic Forge | `Section3_Volcano` | 210 | 210–318 | 222, 246, 272, 300 | 11–14 |
| 4 (next) | `Section4_<Name>` | about 320 | about 320–428 | about +12, +36, +62, +90 from the divider | 15–18 |

Each section has: a `Divider` (a `Line` and an `Archway` whose lintel underside is at least y 45), a `Floor` 64 wide, invisible solid `WallLeft`/`WallRight` at x ±33, a `Path`, a `ShotSpots` folder (tagged `ShotSpot` markers with `SpotIndex` and `SpotId`, a `<SpotId>Label`, and a `<SpotId>Pad` shot circle), and themed decor kept outside the shooting line. The game reads spots by tag only, so nothing in code depends on the section's name or position. Add the spots and the stage's name and Roll Luck bonus to `src/shared/Config/Spots.luau` (`Spots.Stages`).

## The ball's arc

`BallFlight` draws the arc's peak at 2.5 + 0.1 × distance above the line from release (y 7.5) to the rim (y 13), capped at 32 (`MAX_APEX`). Without the cap, every new stage would raise arcs along the whole line: spots past z 325 would hit the court's `LightRig` trusses and the volcano archway. With the cap:

- No arc goes above about y 42.2, however far back the spot is.
- Existing structures keep a margin of at least 0.8 studs at z 300, and more for spots further back (arcs flatten near the court as the spot moves away).
- **Rule:** anything built over the shooting line (x within about 2 of 0) needs its underside above y 45. Check each new stage with the sampled-arc test in CLAUDE.md ("Map").

Flight time is 0.75 + 0.011 s per stud of distance: 5.4 s from z 430 and 6.6 s from z 540. A cap on flight time is a pacing decision still to be made.

## What has to move when stage 4 is added

These pieces mark the current end of the stage line and are in the way of the next stage:

1. **`Section3_Volcano.WallEnd`** (z 319): moves to the new stage's end.
2. **The back row of `Volcano.Cliffs`** (z about 320–344): moves to the new end, or is replaced by the new stage's own end scenery.
3. **The stone dragon** (`Volcano.DragonsHoard.Dragon`, z 298–324, on the shooting line, underside y 17): it blocks every shot from further back. Move it to the side of Dragon's Hoard (for example x ±18, facing the path) or out of the line behind a wall. The gold heaps and chests (x ±19) can stay.
4. **The horizon volcano** (`Volcano.Volcano`, z 367–532): it would stand inside stage 4. Move it back past the new end (it is a backdrop), or move it to the side.
5. **`Scenery.Boundary.Wall`**: the far wall is at z about 339, so stage 4 (to z 428) crosses it. Extend the side walls at x ±112 and move the far wall and its lamp pillars back. The `Skyline` buildings at z 353–399 move back with it.
6. **The `Baseplate`** is 1024 square, centred at the origin, so it ends at z 512. Stage 5 would need a larger baseplate or grass under its own floor.
7. The forest's `Moon` (y 85, x 30, z 330) is clear of every arc and can stay.

To make later stages a single move, group items 1, 2 and 4 into a `StageEnd` model (and the far boundary wall with its skyline into `Boundary.FarEnd`), so each new stage moves those two models back by the stage length with one `PivotTo` each.

## Order of work for a new stage

1. Model the stage kit in Blender (`art/blender/<stage>_kit.py`, using `sfam_common.py`), plus its shot circle in `art/blender/spot_pads.py` (same 6-stud size and origin as the others).
2. Move the end pieces listed above.
3. Build the section: divider, floor, walls, path, spot markers (tag `ShotSpot`, `SpotIndex`, `SpotId`), labels and pads, then decor.
4. Add the spots and stage to `Config/Spots.luau`; run `tools/economy_sim.luau`.
5. Run the sampled-arc check from every spot, then measure performance from the new stage looking back toward the court (triangles and draw calls, as in CLAUDE.md "Map").
6. Update CLAUDE.md "Map" and this note.
