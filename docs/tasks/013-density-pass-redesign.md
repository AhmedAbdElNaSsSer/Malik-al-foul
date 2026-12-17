# 013 — Density pass: filling the empty floor (world redesign, step 1)

Ahmed's request (17 Dec 2026): the game shows large empty tiled areas; redesign the
world so the screen is full without changing gameplay.

## Diagnosis

- The world is procedural (`scripts/world/stage1_world.gd`); the old dressing only
  exists along the back wall (cart, bakery, taameya, tables, buildings). Nothing is
  built on the right or in front of the kitchen, so the camera sees bare paving.
- The camera (`scripts/world/camera_rig.gd`, elevation 50 deg, azimuth 22 deg, fov 30,
  fov is centered on the player) always sits at +x/+z of its target. Anything at a
  larger x or z is closer to the camera and hides what is behind it. A tall facade on
  the camera side therefore shows up as a flat roof slab covering the bottom/right of
  the screen (this was the first "blank cream void" seen in testing).
- `PlaneMesh` is already horizontal in Godot 4. Rotating it by -PI/2 (as the first
  draft did) turns floor decals into vertical billboards and they disappear.

## What was done

- New `scripts/world/stage_dressing.gd` (`class StageDressing`), called once from
  `build_stage()` after `_build_unlocked_decor` and before the meshes are committed
  (so every prop still lands in the same 3 batched ArrayMeshes).
  - `_floor_art`: checkered tile zones in the two front corners (stages 1-4), a gate
    lane strip, a patterned runner rug under the customer queue, stains and a puddle.
    All flat (y 0.0036-0.0075), below the pad rings at 0.028, inside the walkable area.
  - `_in_field_clusters`: two low planter clusters (box + flowers, clay jars, potted
    plant) on the front edge inside the bounds; `in_field_cluster_centers()` is also
    used by `_rebuild_world_collision()` to add a matching `ClusterCollider_N` box, so
    the player walks around them and nothing else is blocked.
  - `_sidewalk_strip`: paved sidewalk + curb line outside the front and right bounds.
  - Three stage frames sharing one prop kit: `_alley_frame` (stages 1-2),
    `_shop_frame` (3-4), `_hall_frame` (5-10, themed per stage through `_theme(s)`):
    - low cutaway wall (1.25-1.38 m) along the front and right edge at
      `bmax + 1.25`, with pilasters, cap, a tiled dado band and painted plaques
      (`_wall_run` + `_wall_posters`); a gate gap at `street_entry/exit` with lantern
      posts and string lights;
    - behind the wall: parasols, stalls, bread racks, crates of produce, clay jars,
      sacks, baskets, planters, leafy trees, palms, a chicken and a cat, sized so that
      `z_obj - 0.84 * h >= bmax.y` (right side `x_obj - 0.31 * h >= bmax.x`): the
      tallest parts peek over the low wall without covering the play field.
- `scripts/world/stage1_world.gd`: preload of the dressing script, the `dress()` call,
  `_get_pave_tex()` (cached `_make_paving_texture` wrapper) and the cluster colliders.
- `scripts/world/camera_rig.gd`: `target_bias_xz = (1.0, 2.75)`, added to the clamped
  look target in `_desired_rig_position()`. The player sits higher on screen and the
  front wall/props stay in frame at the default position.
- `tools/capture_world.gd` (dev tool, not part of the game): runs main.tscn with a
  real renderer, jumps through stages, teleports the player (`CAPTURE_PLAYER="x,z"`),
  optional zoom (`CAPTURE_ZOOM`), saves `logs/captures/<prefix>_stage_NN.png` and
  prints `TRIS` / `AABB` / `PROJ` lines.

## Problems hit and fixes

1. First capture looked unchanged: floor decals were vertical (PlaneMesh rotation) and
   the new walls sat just outside the camera frame. Fixed the rotation and added the
   camera bias.
2. Second capture showed a large blank cream slab at the bottom: the 4.4-5.2 m front
   facade row (and the right backdrop facade) stood between the camera and the field.
   Removed both rows; the low wall plus peeking props replaced them. The right backdrop
   was also removed because at the far right the camera passes over its roof.
3. Sign text / tile band did not show at first: the wall face was plain colour. Added
   the dado quad (`_wall_run(..., dado)`) and `_wall_posters()`.

## Verification (headless + captures)

- `godot --headless --path . --quit` -> exit 0, no SCRIPT ERROR.
- Capture sweep stages 1-10 (`TRIS` counts, stage 1 19868 / stage 10 24088 triangles,
  3 world meshes, no ERROR output).
- Reviewed screenshots: stage 1 default view, player at right pad / front pad / far
  right, wide zoom, stages 2, 5, 9 default views. The bottom third is filled by the
  wall, plaques, planted boxes, jars and the checkered zone; pads, queue rug and HUD
  are unchanged and readable.

## APK note

`logs/captures/` (29 MB of PNG screenshots) was being pulled into the debug APK
(all_resources export), which pushed it from ~32 MB to 56 MB. `export_presets.cfg`
now has `exclude_filter="logs/*"` (plus a local `logs/.gdignore`), APK back to 32.4 MB.

## Not done yet

- Stages 4, 6, 7 and 10 still need an individual visual pass (they share the code paths of
  the stages already checked).
- Install the final APK on the phone (it was disconnected at export time).
