# Task 015 — Stage 1 («عربية الفول») Exact Visual & Camera Match to `stage1.png`

Prompt reference: `prompts/prompt-014-stage1.md` · Visual reference: `docs/design/env-redesign-final/stage1.png`.

## What Was Done

### 1. Orthographic Camera Angle & Framing (`scripts/world/camera_rig.gd`, `scripts/world/stage_layouts.gd`)
- Updated `CameraRig` (`_ready()` and `_on_stage_changed()`) to read `_use_ortho = bool(layout.get("camera_use_ortho", true))` instead of `tier >= 2`, and updated `_rig_min_from_layout()` / `_rig_max_from_layout()` to center orthographic layouts consistently while still relaxing clamp/bias during zoom-in (`_current_zoom < 1.0`). Updated `set_zoom_factor(..., immediate=true)` to sync `_camera.size` immediately when `_use_ortho` is active.
- Updated `StageLayouts._get_stage_1_layout()` with:
  - `camera_use_ortho: true`, `camera_elevation_deg: 54.0`, `camera_azimuth_deg: -10.0`, `camera_ortho_size: 16.0`, `camera_target_y: 0.0`, `camera_bias_xz: Vector2(0.05, -0.35)`.

### 2. Stage 1 Gameplay Layout & Station Alignment (`scripts/world/stage_layouts.gd`, `scripts/loop/*.gd`, `scripts/pads/pad_manager.gd`, `scripts/player/player.gd`, `scenes/main.tscn`)
- Aligned Stage 1 bounds (`bounds_min_xz: Vector2(-3.6, -3.0)`, `bounds_max_xz: Vector2(3.6, 3.4)`) onto the `7.2m x 6.4m` checkered tile mat:
  - `cart_pos: Vector3(-0.9, 0.0, -1.4)`, `cook_spot: Vector3(-0.9, 0.0, -0.35)`, `cart_compact_z: 1.05`, `cart_zone_spread: 0.65`
  - `player_spawn: Vector3(-0.9, 0.0, 1.25)` (applied in `player.gd` `_ready()` as well as `_on_stage_changed()`, and updated in `scenes/main.tscn`)
  - `bakery_pos: Vector3(-2.35, 0.0, -1.55)` (`bakery_standing: Vector3(-2.35, 0.0, -0.55)`) and `taameya_pos: Vector3(0.35, 0.0, -1.55)` (`taameya_standing: Vector3(0.35, 0.0, -0.60)`), with compact Stage 1 stand meshes (`set_compact_stage1(true)`) in `bakery_station.gd`, `taameya_station.gd`, and `cooking_station.gd` so they sit neatly beside the cart without overlapping or spawning oversized alley structures.
  - `_tables_for_tier_1()`: 2 round cream café tables with 3 stools each (`#9A4C3C` and `#4E6C86`) at `(2.0, 0.0, -0.3)` and `(2.0, 0.0, 1.9)`.
  - `pad_positions`: neatly aligned along `z = 2.95` inside the mat (`(2.25, 0.0, 2.95)`, `(-2.5, 0.0, 2.95)`, `(0.65, 0.0, 2.95)`, `(-0.9, 0.0, 2.95)`), scaled cleanly (`0.72`) and unrotated on Stage 1 in `pad_manager.gd`.
  - Updated `counter_slots`, `counter_serve_spot`, `waiting_area_center`, `table_approach`, `table_wait_spot`, `trash_pos`, `extra_stations`, `street_entry` (`(4.6, 0.0, 3.8)`), `street_exit` (`(-4.6, 0.0, 3.8)`), and Stage-1-specific stool entry/exit waypoints in `customer_manager.gd`.

### 3. Stage 1 Visuals & Colliders (`scripts/world/env_tiers.gd`, `scripts/world/stage1_world.gd`)
- Updated `stage1_world.gd` so `s == 1` dispatches to `EnvTiersScript.build_tier_1(...)` without calling `StageDressingScript.dress(...)` or `_build_unlocked_decor(...)`, and updated `_rebuild_world_collision()` for `stage_num == 1` to match the `7.2m x 6.4m` mat and compact cart/stands/tables.
- Implemented `EnvTiers.build_tier_1(...)` with:
  - Stone-slab paved sidewalk (`#B7A88E` / `#A39479`, `x: -24..24, z: -4.0..4.2`), raised curb (`#C8BA9E`, `z = 4.2`), and asphalt street (`#6F675F`, `z = 4.2..16.0`) with lane dashes.
  - `7.2m x 6.4m` cream/beige checkered tile mat (`#E2D5BA` / `#D9CAAD`) with `0.22m` ornate green/terracotta/ochre border frame.
  - Classic Cairo limestone facade (`z = -3.5, x = -12..12, h = 12.0m`) with ashlar texture, plinth, string courses (`y = 3.3, 6.1`), pilasters, 2 ground-floor arched shuttered windows (`x = ±3.2, sill y = 0.55`), 1st-floor stone balcony (`w = 8.4m, x = -0.1, y = 3.62`) with wrought-iron railing, 8 upper arched windows with louvered green shutters (`#4D6B57`), and 2 iron street lantern posts (`h = 1.95m`) with emissive heads and additive halos at `(±3.9, 0.0, -2.9)`.
  - Hero wooden/oxblood ful cart (`(-0.9, 0.0, -1.4)`) with «فول وطعمية» front panel, «عم حسن» green awning sign, 4 brass posts, red-and-white striped awning, brass rail, glass taameya display case, copper qidra, bread basket, wooden spoked wheels with brass hubs, and push handles.
  - Green-and-white striped café umbrella at `(1.9, 0.0, -1.9)`, red Egyptian kilim carpet (`1.45m x 1.05m`) at `(-0.9, 0.008, 1.2)`, 2 round cream café tables with stools and ful bowls/plates, wooden crate at `(-3.1, 0.0, -2.2)`, 2 MultiMesh terracotta potted plants at `(3.2, 0.0, -2.4)` and `(-3.2, 0.0, 2.7)`, and a sitting ginger cat at `(0.9, 0.0, 0.4)`.

## Files Touched
- `scripts/world/camera_rig.gd`
- `scripts/world/stage_layouts.gd`
- `scripts/world/env_tiers.gd`
- `scripts/world/stage1_world.gd`
- `scripts/loop/loop.gd`
- `scripts/loop/bakery_station.gd`
- `scripts/loop/taameya_station.gd`
- `scripts/loop/cooking_station.gd`
- `scripts/loop/customer_manager.gd`
- `scripts/pads/pad_manager.gd`
- `scripts/player/player.gd`
- `scenes/main.tscn`
- `docs/tasks/015-stage1-visual-camera-match.md`
- `docs/tasks/README.md`

## Problems Hit and Fixes
1. **`loop.gd` `cooking_pos` precedence**: `_fetch_stage_layout()` merged `StageLayouts` (`cart_pos`) on top of `_get_fallback_layout()` (`cooking_pos`), and `_apply_stage_layout()` checked `layout.get("cooking_pos", layout.get("cart_pos", null))`, causing `CookingStation` to stay at the old fallback `(-1.6, 0.12, -5.6)`. Fixed by preferring `"cart_pos"` first in `loop.gd`.
2. **Station `StandingSpot` Y-offset**: `loop.gd` and `cooking_station.gd` previously hardcoded `-0.12` local Y offset for Stage 1's old `y = 0.12` sidewalk. Changed to compute relative Y from `global_position.y` so standing spots stay at `y = 0.0` in both Stage 1 (`y = 0.0`) and Tiers 2–5 (`y = 0.12`).

## How to Test (Headless)
```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path . --quit
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path . --quit-after 120
```

## Results
- `--headless --path . --quit`: exit code `0`, zero script/parse/runtime errors.
- `--headless --path . --quit-after 120`: exit code `0`, zero script/parse/runtime errors.
- Headless verification (`VERIFY_STAGE1_SUMMARY`): `passed=46 failed=0 total=46` (verified `540x960` portrait orthographic framing at `size=16.0, elev=54, az=-10`, all mat corners/lamps/cart/umbrella/pads inside viewport, zoom controls, player spawn, compact stations, assembly + serving, pad alignment, no `StageDressing`, and clean transition to Stage 2).
