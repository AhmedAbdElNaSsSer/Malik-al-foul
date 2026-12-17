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
