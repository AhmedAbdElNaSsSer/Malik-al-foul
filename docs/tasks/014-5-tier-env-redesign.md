# Task 014 — 5-Tier Shop Environment Redesign (Part 1)

## Goal and Context
Replace the per-stage world layouts for stages 2+ with the approved 5-tier shop architecture (`docs/design/env-redesign-final/notes.md`), while preserving Stage 1's gameplay coordinates and updating its visuals (striped umbrella and second round table).

Stage-to-tier mapping across the 16-stage layout range:
- Stage 1 → Tier 1 (`عربية الفول`)
- Stages 2–3 → Tier 2 (`محل شعبي`)
- Stages 4–5 → Tier 3 (`مطعم متوسط`)
- Stages 6–7 → Tier 4 (`مطعم كبير`)
- Stages 8–16 → Tier 5 (`مطعم فاخر`)

## What Was Done

### 1. Stage-to-Tier Mapping and Parametric Layouts (`scripts/world/stage_layouts.gd`)
- Added `StageLayouts.tier_for_stage(s: int) -> int`, `StageLayouts.get_tier_spec(tier: int) -> Dictionary`, and exposed `"tier"` in `get_layout(stage_num)` (clamping `1..16`).
- Kept Stage 1 (`tier == 1`) gameplay positions intact while adding a second round table at `(4.3, 0.0, -1.1)` and exposing `"cook_spot"`, `"waiting_area_center"`, `"table_approach"`, `"table_wait_spot"`, and `"camera_bias_xz"`.
- Rewrote `get_layout()` for Tiers 2–5 (`stages 2..16`) around the shared shop layout (`z_back = -5.0`):
  - Tier 2: `9.3 x 14.85 m` (`kitchen_d = 6.6`, `rd = 2.2`, `zd = 1.6`, `z_front = 9.85`, 4 round tables)
  - Tier 3: `10.9 x 14.85 m` (`kitchen_d = 6.6`, `rd = 2.2`, `zd = 1.6`, `z_front = 9.85`, 8 round tables)
  - Tier 4: `13.2 x 16.05 m` (`kitchen_d = 7.8`, `rd = 2.6`, `zd = 2.8`, `z_front = 11.05`, 12 round tables)
  - Tier 5: `13.2 x 18.40 m` (`kitchen_d = 7.8`, `rd = 2.6`, `zd = 2.8`, `z_front = 13.40`, 12 round + 4 rectangular VIP marble tables)
- Positioned all stations inside their rooms (`cart_pos`/`cook_spot` in `فول`, `bakery_pos` in `عيش`, `taameya_pos` in `طعمية`, `egg` in `شاي وعصير`, `potato` in `بطاطس`, `pickles` in `مخلل وسلطة`), `platter` near the handoff counter, `delivery` by the front door sidewalk, `trash_pos` at the kitchen corridor back center, `counter_slots` and `counter_serve_spot` at the `تسليم أكل` counter, `player_spawn` right of the walk-through threshold, and `pad_positions` on clear floor (with station-unlock pads placed at locked room doorways in Stages 4 and 5).

### 2. Parametric Shop Builder (`scripts/world/env_tiers.gd`)
- Created `EnvTiers` (`class_name EnvTiers`) using `LowPolyBuilder` batching (`matte`, `metal`, `glass`) and `MultiMeshInstance3D` instancing (`MM_RoundTables`, `MM_VIPTables`, `MM_TablePlates`, `MM_Planters`, `MM_LanternBodies`, `MM_LanternGlass`, `MM_LanternHalos`).
- Built the back kitchen with a wide central corridor (`3.3–3.6 m`), `1.0 m` low outer tiled walls, `0.45 m` room partitions, `1.4–1.5 m` doorways, flat green RTL `Label3D` room plaques (`فول`, `شاي وعصير`, `بطاطس`, `مخلل وسلطة`, `عيش`, `طعمية`), and live `Game.is_station_unlocked(...)` state driving Locked (dark grey floor + padlock marker) vs Open (station-colored floor + perimeter props) rooms.
- Built the corridor mouth (`z = zd`) with the `1.75 m` `تسليم أكل` counter (`1.72 x 0.56 m` `#9A2E24` sign with `#FFF1D2` text) on the left and a `1.5+ m` open walk-through with marble threshold on the right.
- Built the dining hall with wide horizontal rug (`zd + 5.0`), front wall with `3.0 m` central door gap and marble threshold, `1.9 m` sidewalk, street, bench, vegetable crate stand, street lamps, and rear limestone facade with green shutters, iron balcony, striped awning, and main shop sign.
- Added Tier 4 extras (brass sign frame, awning gold fringe, 10 lanterns + additive halos, 6 terracotta planters, front `صالة VIP · 3.2M` floor marking) and Tier 5 extras (cream-and-vein marble floor with brass inlay & teal/gold border, gold/crimson accents, 14 lanterns, 8 planters, alpha-scissor wooden mashrabiya lattice screens).

### 3. World, Camera, Loop, Helper, and Debug Integration
- **`scripts/world/stage1_world.gd`**:
  - Dispatched `stages >= 2` in `build_stage()` to `EnvTiers.build(...)` (keeping old `_build_stage_2..10` functions in place for rollback, and skipping `_build_unlocked_decor` and `StageDressing` for Tiers 2–5).
  - Connected `Game.pad_completed` so unlocking a station room rebuilds the world immediately.
  - Added the green-and-white striped umbrella (`#466E5A` / `#E4D9C2`) in `_build_stage_1()`.
  - Added `_rebuild_tier_shop_collision()` leaving the walk-through, 3.0 m front door, and all 6 room doorways open while blocking low walls, partitions, counters, and tables.
- **`scripts/world/camera_rig.gd`**: Read per-tier `camera_distance` and `camera_bias_xz` from `StageLayouts`, centered default-zoom clamping on the Tier 2–5 shop footprint while keeping follow/pinch-zoom/pan behavior intact, and raised stage clamp to `1..16`.
- **`scripts/loop/loop.gd`**, **`cooking_station.gd`**, **`bakery_station.gd`**, **`taameya_station.gd`**, **`customer_manager.gd`**:
  - Added optional per-stage standing offsets, rotations (inverse-rotated into local space in `loop.gd`), compact assembly zone Z offsets, and `counter_serve_radius`.
  - Restricted Stage-1-specific `t_idx == 0` table waypoints in `customer_manager.gd` to `_stage_num == 1`.
- **`scripts/helpers/helper_manager.gd`**, **`helper_worker.gd`**, **`conveyor_belt.gd`**: Clamped stages `1..16`, read `helper_homes` from layout, and adjusted Tier 2+ conveyor endpoints to cross the corridor from right-side `عيش`/`طعمية` to left-side `فول`.
- **`scripts/main.gd`**: Added `OS.is_debug_build()` F1–F5 shortcuts calling `Game.debug_jump_to_stage` for stages `1, 2, 4, 6, 8`.

## Files Touched
- Created: `scripts/world/env_tiers.gd`, `docs/tasks/014-5-tier-env-redesign.md`
- Modified: `scripts/world/stage_layouts.gd`, `scripts/world/stage1_world.gd`, `scripts/world/camera_rig.gd`, `scripts/loop/loop.gd`, `scripts/loop/cooking_station.gd`, `scripts/loop/bakery_station.gd`, `scripts/loop/taameya_station.gd`, `scripts/loop/customer_manager.gd`, `scripts/helpers/helper_manager.gd`, `scripts/helpers/helper_worker.gd`, `scripts/helpers/conveyor_belt.gd`, `scripts/main.gd`, `docs/tasks/README.md`, `docs/stages-and-world.md`

## Problems Hit and Fixes
1. **Rotated station standing offsets**: `loop.gd` previously assigned `st.set_standing_offset(standing - pos)` before applying `rot_y`, which rotated local `StandingSpot` markers out of the room when `rot_y != 0`. Fixed by applying `rot_y` first and transforming `(standing - pos)` by `Basis(Vector3.UP, -rot_y)`.
2. **Stage-1 customer table waypoints**: `customer_manager.gd` hardcoded Stage-1 alley coordinates for `t_idx == 0`. Gated those special waypoints to `_stage_num == 1` so Tiers 2–5 route cleanly through `_table_approach`.
3. **Portrait camera framing**: Perspective `unproject_position` checks at `1080x1920` showed initial distances clipping the left/right edges. Tuned `camera_distance` (`50.5`, `55.5`, `64.0`, `68.5`) and `camera_bias_xz` per tier so all 8 shop corners fit within `[14..1045] x [482..1528]` at default zoom.

## How to Test (Headless)
```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path . --quit
& $godot --headless --path . --quit-after 120
```

## Results
- `--headless --path . --quit`: exit code `0`, zero `SCRIPT ERROR` or `ERROR:` lines.
- `--headless --path . --quit-after 120`: exit code `0`, zero `SCRIPT ERROR` or `ERROR:` lines.
- Custom headless verification script (`verify_env_tiers.gd`): `VERIFY_SUMMARY passed=86 failed=0 total=86` (verified 16-stage tier mapping/table counts/layout keys, F1–F5 debug jump, `1080x1920` portrait framing for Tiers 2–5, open collision through walk-through/front door/6 room doorways, solid walls/counter, Tier 5 triangle count `12704 < 60000`, and `pad_completed` locked-to-open rebuild).
- Note: `tests/flowtest.gd` and the other round-2/3 suites listed in `.agents/skills/run-tests/SKILL.md` are not present on `main` following the `a8f6066` rollback (`backup/round3-dbd4f65`).

---

# Part 2 — Render Parity, Camera Fitter, Detail Density & Capture Tool

## What Was Done

### 1. Orthographic Camera Fitter & Angle (`scripts/world/stage_layouts.gd`, `scripts/world/camera_rig.gd`)
- Added `StageLayouts.fit_ortho_camera(half_w, z_back, z_front, wall_h = 2.2)` projecting the 8 shop footprint corners (`[-half_w, +half_w] x [0, 2.2] x [z_back, z_front]`) at `pitch = -54 deg`, `yaw = -10 deg` (`elevation_deg = 54.0`, `azimuth_deg = -10.0`) into the `540x960` HUD-safe box (`x 14..526, y 110..868`).
- Updated `CameraRig` to switch Tiers 2–5 to `Camera3D.PROJECTION_ORTHOGONAL` (`KEEP_HEIGHT`), tweening `camera_ortho_size`, `elevation_deg`, `azimuth_deg`, `target_y`, and `camera_bias_xz` over `0.8 s` (`TRANS_SINE`, `EASE_IN_OUT`) on stage changes while preserving Tier 1 perspective alley framing.
- Preserved player follow behavior when zooming in (`_current_zoom < 1.0`) by smoothly relaxing clamp bounds and look-ahead bias toward the player.

### 2. Conveyor Belt & Delivery Stand Cleanup (`scripts/helpers/conveyor_belt.gd`, `scripts/world/stage_layouts.gd`, `scripts/loop/loop_meshes.gd`)
- Hid `ConveyorBelt` lane meshes and item MultiMeshes for `tier >= 2` (`_sync_visual_visibility()`) while keeping belt transfer timers, slots, and buffer logic fully active.
- Moved `delivery` (`pos` and `standing`) to `(deliv_x, 0.0, z_front + 0.95)` and `(deliv_x - 1.00, 0.0, z_front + 0.95)` with `rot_y = 0.0` (where `deliv_x = minf(half_w - 0.85, 3.45)`), keeping the stand, standing spot, and `DeliveryBaySpot` completely clear of the `3.0 m` front door gap `[-1.50, +1.50]`.
- Compacted `LoopMeshes.build_delivery_station_mesh()` into a neat `0.86 x 0.66 m` green/cream/brass stand beside the doorway and shifted the right sidewalk vegetable stand to `x = minf(half_w - 0.72, 5.15)` in Tiers 4–5.

### 3. Visual Detail & Triangle Density (`scripts/world/env_tiers.gd`, `scripts/world/stage1_world.gd`)
- **Facade**: Added arched windows with stone arch surrounds, keystones, radial fanlight muntins, and 7-slat louvered green shutters; added stone cornice dentils, pilaster capitals, balcony scroll rings & corbels, scalloped awning tabs with iron support arms, and mounted the main shop sign cleanly on the front awning edge.
- **Low walls & floors**: Added molded wall plinths, raised patterned dado tile bands, and cream caps; added patterned rosette dining cement tiles, geometric mosaic perimeter borders, high-res `512x128` diamond-medallion rugs, and Tier 5 polished marble with brass inlay lines.
- **Rooms**: Added inlaid locked-room floor plaques with 3D padlocks, Latin-digit unlock prices (`6,500`, `14,000`, `24,000`, `96,000`), and RTL room labels (`غرفة ...`); enriched open rooms with lathed copper ful qidras, wall shelves, brass tea samovar + green juice press, potato fryer + burlap sacks, pickle barrels + tiered glass jars, multi-tier bread racks with loaves, and taameya batter bowls + oil tins.
- **Furniture & lighting**: Upgraded MultiMesh round tables (cream marble tops across Tiers 2–5, lathed pedestals, 4-legged stools), VIP marble tables + 6 upholstered chairs, plate/cup clusters, lathed planters, ornate wall lanterns, Tier 5 carved mashrabiya crossbars, and Tier 4–5 `WorldEnvironment` warm ambient boosts (`#FFB46A` / `1.10` and `#FFC27A` / `1.20`) in `stage1_world.gd`.

### 4. Capture Tool (`tools/capture_world.gd`)
- Added `_close_open_modals()` using group `ui_modal` (`close_drawer` / `close` / `visible = false`) and `hud.close_all_modals()` before each capture without claiming offline earnings or granting coins.
- Expanded `CAPTURE_STAGES` clamping and default range to `1..16`, and added `TRIS_WITH_MM` reporting for combined static + MultiMesh triangle counts.

## Files Touched (Part 2)
- `scripts/world/stage_layouts.gd`, `scripts/world/camera_rig.gd`, `scripts/world/env_tiers.gd`, `scripts/world/stage1_world.gd`
- `scripts/helpers/conveyor_belt.gd`, `scripts/loop/loop_meshes.gd`
- `tools/capture_world.gd`, `docs/tasks/014-5-tier-env-redesign.md`

## Results (Headless Verification)
- `--headless --path . --quit`: exit code `0`, zero errors.
- `--headless --path . --quit-after 120`: exit code `0`, zero errors.
- `--headless --path . --check-only --script tools/capture_world.gd`: exit code `0`.
- `logs/tmp/verify_p2.gd` (`--headless --resolution 540x960`): `VERIFY_P2_SUMMARY passed=232 failed=0 total=232`:
  - Stage 2 (Tier 2): `STATIC_TRIS=19980`, `MM_TRIS=5744`, `COMBINED=25724`, footprint projected to `X=[22..517]`, `Y=[182..791]` (540x960)
  - Stage 4 (Tier 3): `STATIC_TRIS=20892`, `MM_TRIS=10544`, `COMBINED=31436`, `X=[21..518]`, `Y=[213..761]`
  - Stage 6 (Tier 4): `STATIC_TRIS=24232`, `MM_TRIS=16948`, `COMBINED=41180`, `X=[20..519]`, `Y=[235..739]`
  - Stages 8 & 16 (Tier 5): `STATIC_TRIS=24964`, `MM_TRIS=22676`, `COMBINED=47640`, `X=[20..520]`, `Y=[212..762]`

## Stage 1 («عربية الفول») Exact Match to stage1.png (18 Dec 2026)
- **Commits:** 2733b7e (full Stage 1 orthographic camera, Cairo facade, checkered tile mat, wooden ful cart, umbrella, tables, kilim carpet, props, compact stations) and c564623 (warm Cairo daylight exposure/lighting polish, tighter framing, table decor clutter guard, sleek compact side stands).
- **Camera:** Orthographic (PROJECTION_ORTHOGONAL, KEEP_HEIGHT) at pitch -54°, yaw -10°, matching Tiers 2–5 and docs/design/env-redesign-final/stage1.png, with pinch/+/- zoom preserved.
- **Verification:** Godot_v4.8-stable_win64_console.exe --headless --path . --quit (exit 0, 0 errors), --quit-after 120 (exit 0, 0 errors), 46/46 Stage 1 headless checks passing, stage1_v2 captured cleanly (14,506 tris combined), save.json hash preserved.
