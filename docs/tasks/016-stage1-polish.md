# Task 016 — Stage 1 («عربية الفول») Focused Visual Polish Pass

Prompt reference: `prompts/prompt-014-stage1-polish.md` · Visual reference: `docs/design/env-redesign-final/stage1.png`.

## What Was Done

### 1. Stage 1 Lighting, Contrast & Cart Palette (`scripts/world/stage1_world.gd`, `scripts/world/env_tiers.gd`)
- Updated `Stage1World._apply_tier_ambient(tier)` for `tier == 1` only:
  - Set `WorldEnvironment` `ambient_light_color` to `Color(0.94, 0.84, 0.72, 1.0)`, `ambient_light_sky_contribution` to `0.55`, `ambient_light_energy` to `0.48`, and `tonemap_exposure` to `0.82`.
  - Tuned `SunLight` (`DirectionalLight3D`) for `tier == 1` to `light_color = Color(1.0, 0.93, 0.80, 1.0)`, `light_energy = 1.12`, `shadow_normal_bias = 0.35`, `shadow_blur = 1.0`, `directional_shadow_max_distance = 28.0` for crisp grounded shadows without overexposing the cream tiles.
  - Restored default `WorldEnvironment` (`ambient_light_sky_contribution = 0.85`, `tonemap_exposure = 1.0`) and `SunLight` (`light_energy = BASE_SUN_ENERGY`, `shadow_normal_bias = 1.0`, `shadow_blur = 1.5`, `directional_shadow_max_distance = 45.0`) for all `tier >= 2`.
- Updated `EnvTiers.build_tier_1(...)`:
  - Increased Stage 1 checkered tile contrast (`#E2D5BA`, `#CEBE9C`, grout `#B8A684`) and deepened the ornate border palette (`#406E64`, `#7D3B2E`, `#A67D46`, `#D8C8A8`).
- Updated `EnvTiers._build_stage1_hero_cart(...)`:
  - Deepened cart body & awning red stripes to rich oxblood crimson (`#7E2E26`) and wood frame/rails/tabletop to dark walnut (`#5A3624`).

### 2. Stage 1 Orthographic Camera Framing (`scripts/world/stage_layouts.gd`)
- Tuned `_get_stage_1_layout()` camera bias northward to `camera_bias_xz: Vector2(0.25, -1.95)` while keeping `camera_ortho_size: 16.0` (verified at `540x960` portrait: `12.4` clips the `7.2m x 6.4m` mat corners and `(±3.9, 0, -2.9)` street lamps off-screen at `117.6%` width, whereas `16.0` with `Vector2(0.25, -1.95)` keeps the mat at `91.1%` width, `curb_C` at `y = 766.5px`, and all mat corners, both street lamps, and curb `z = 4.2` inside `x: 10..530, y: 105..875` with nothing clipped).

### 3. Stage 1 Clutter & Guide Arrow Polish (`scripts/loop/extra_station.gd`, `scripts/loop/loop_meshes.gd`, `scripts/world/stage1_world.gd`)
- Guarded `ExtraStation._query_is_unlocked()` so Stage 4+ stations (`potato`, `egg`, `pickles`, `platter`) stay hidden and inactive whenever `Game.get_stage_number() < 4` (even when revisiting Stage 1 from a progressed save).
- Added an explicit `if s <= 1: return` guard inside `Stage1World._build_unlocked_decor(...)`.
- Slimmed `LoopMeshes.build_guide_arrow_mesh()` into a compact downward-pointing arrow (`radius 0.24`, `shaft 0.08`) so floating cash/station indicators above tables never resemble a blocky green bush/tree.

### 4. Sleek Stage 1 Side Stations (`scripts/loop/bakery_station.gd`, `scripts/loop/taameya_station.gd`, `scripts/world/stage_layouts.gd`, `scripts/world/stage1_world.gd`)
- Tucked `bakery_pos` to `Vector3(-2.05, 0.0, -1.45)` (`bakery_standing: Vector3(-2.10, 0.0, -0.55)`) and `taameya_pos` to `Vector3(0.15, 0.0, -1.45)` (`taameya_standing: Vector3(0.25, 0.0, -0.55)`), keeping the left side of the checkered mat open and clean.
- Redesigned `BakeryStation._build_compact_bread_stand_mesh()` into a low-profile walnut stool + shallow bread basket (`0.45m` tall) and `TaameyaStation._build_compact_stand_mesh()` into a slender tripod round brass frying pan stand (`0.77m` tall) tucked right beside the ful cart.
- Scaled Stage 1 `BakeryCollider` (`0.48 x 0.8 x 0.44`) and `PanStandCollider` (`0.48 x 0.9 x 0.48`) to match the compact stands.

## Files Touched
- `scripts/world/stage1_world.gd`
- `scripts/world/env_tiers.gd`
- `scripts/world/stage_layouts.gd`
- `scripts/loop/extra_station.gd`
- `scripts/loop/loop_meshes.gd`
- `scripts/loop/bakery_station.gd`
- `scripts/loop/taameya_station.gd`
- `docs/tasks/016-stage1-polish.md`
- `docs/tasks/README.md`

## Problems Hit and Fixes
1. **Prompt `camera_ortho_size: 12.4` vs `stage1.png` screen bounds**: Testing exact `540x960` orthographic projection showed `camera_ortho_size = 12.4` projects the rotated `7.2m x 6.4m` mat to `117.6%` width (`x = -32.0..603.0`), clipping both mat corners and both street lamps `(±3.9, 0, -2.9)`. Kept `camera_ortho_size = 16.0` and shifted `camera_bias_xz` to `Vector2(0.25, -1.95)`, producing `91.1%` mat width (`x = 29.5..521.6`), street lamps at `x = 12.8..473.7`, and curb center at `y = 766.5px`.
2. **Boxy stands & green table shape in `stage1_v2_stage_01.png`**: `ExtraStation` (`potato`/`egg`) only checked `is_station_unlocked()`, allowing Stage 4+ stations to appear on Stage 1 on progressed saves; fixed with `stage < 4` guard. The green blocky shape over the bottom-right table was `GuideArrow` (`1.16m`-wide cone + square cap) hovering over table cash; slimmed `build_guide_arrow_mesh()` to a compact `0.24m`-radius arrow.

## How to Test (Headless)
```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path . --quit
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path . --quit-after 120
```

## Results
- `--headless --path . --quit`: exit code `0`, 0 errors.
- `--headless --path . --quit-after 120`: exit code `0`, 0 errors.
- Headless verification (`VERIFY_STAGE1_POLISH_SUMMARY`): `passed=44 failed=0 total=44` (verified `tier == 1` ambient/exposure/sun values and `tier >= 2` restoration, `540x960` projection bounds for mat corners/lamps/curb, `91.1%` mat width, `curb_C.y = 766.5`, hidden Stage 4+ `ExtraStation`s and `DeliveryStation` on Stage 1, compact bakery & taameya stands tucked beside cart, bread/taameya pickup & cart assembly, and Stage 2 restoration).
