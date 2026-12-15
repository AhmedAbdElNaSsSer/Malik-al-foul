# Worker A1 (`world`) Status Report

## Files Created / Modified
- Created `D:\game\scripts\world\stage_layouts.gd` (`class_name StageLayouts`, extends `RefCounted`)
- Updated `D:\game\scripts\world\stage1_world.gd`
- Updated `D:\game\scripts\world\camera_rig.gd`
- Updated `D:\game\scenes\world\stage1_world.tscn`

## Summary of Changes
1. **`StageLayouts` (`scripts/world/stage_layouts.gd`)**:
   - Implemented `static get_layout(stage_num: int) -> Dictionary` for Stages `1..10` with `camera_distance` (`24.0`..`29.5`), expanding `bounds_min_xz`/`bounds_max_xz`, `player_spawn`, `bakery_pos`, `cart_pos`, `taameya_pos` (`(1.85, 0.12, -5.2)`), `trash_pos`, `counter_slots`, `counter_serve_spot`, `tables` (1 table in Stages 1–3, 2 tables in Stages 4–5 with Stage 5 shifting Table 1 to `(5.8, 0.0, -4.4)` for pickles clearance, 3 tables in Stages 6–10), `extra_stations` (`potato`, `egg`, `pickles`, `platter`, `delivery` with `>= 2.2m` spacing and unobstructed standing spots), 4 `pad_positions`, `street_entry`/`street_exit`, and Arabic signage (`sign_cart`, `sign_street`, `sign_sub`).
2. **Multi-Stage World Builder (`scripts/world/stage1_world.gd`)**:
   - `@tool`-safe `_ready()` connecting to `Game.stage_changed`, `Game.decor_unlocked`, and `Game.station_upgraded` via `get_node_or_null("/root/Game")` and `is_inside_tree()` guards.
   - `build_stage(stage_num, animate_transform)` rebuilds `GeneratedArt` batched into 3 `ArrayMesh` nodes (`WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`) sharing `mat_matte`, `mat_metal`, `mat_glass`, plus procedural textures and `Label3D` signs.
   - Preserved Stage 1 alley look, implemented distinct architecture for Stage 2 (`الكشك`), Stage 3 (`المحل الصغير`), Stage 4 (`محل الحي`), and themed base layouts for Stages 5–10.
   - Dynamically rebuilds `WorldCollision` walls, station colliders, and per-table colliders to match `StageLayouts.get_layout(stage_num)`.
   - Renders unlocked decor props (`lights`, `plants`, `banners`, `lanterns`) when `Game.is_decor_unlocked` returns true.
   - Added smooth transformation effect (`SweepQuad` golden sweep `x = -10 -> +10` over `0.85s`, `SunLight.light_energy` pulse `1.45 -> 1.85 -> 1.45` over `0.85s`, and `GeneratedArt` Y-scale bounce `0.08 -> 1.0` over `0.55s` with `TRANS_BACK`/`EASE_OUT`; zero camera shake, zero extra lights, zero bloom).
3. **Camera Rig (`scripts/world/camera_rig.gd`)**:
   - Connects to `Game.stage_changed` and tweens `distance`, `clamp_min_xz`, and `clamp_max_xz` over `0.8s` to match `StageLayouts`.
   - Added `pan_briefly_to(world_pos: Vector3, hold_sec: float = 0.7)` for smooth focus shifts without camera shake.
4. **Scene (`scenes/world/stage1_world.tscn`)**:
   - Aligned `PanStandCollider` (`(1.85, 0.75, -5.2)`) and `TableCollider` (`(4.4, 0.6, -4.2)`) with Stage 1 layout; verified strictly 1 `DirectionalLight3D` (`SunLight`).

## Verification
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`: exited with code `0`, zero parse or runtime errors.
- Headless 10-stage verification script (`verify_world.gd`): passed `ALL_10_STAGES_VERIFIED_OK` across Stages `1..10` (all layout keys present, 3 batched meshes built, 1 `DirectionalLight3D`, `extra_stations` `>= 2.2m` apart, zero collider overlap on standing spots/counter slots/pads).
