# Status Report — Worker A4 (`loop_core`)

## Scope & Ownership
Modified/created files exclusively under `scripts/loop/` and `scenes/loop/`:
- `scripts/loop/loop.gd`
- `scripts/loop/loop_meshes.gd`
- `scripts/loop/bakery_station.gd`
- `scripts/loop/taameya_station.gd`
- `scripts/loop/cooking_station.gd`
- `scripts/loop/trash_bin.gd`
- `scripts/loop/extra_station.gd` *(new)*
- `scripts/loop/customer.gd`
- `scripts/loop/customer_manager.gd`
- `scripts/loop/cash_manager.gd`
- `scripts/loop/guide_arrow.gd`
- `scenes/loop/loop.tscn`

## Implemented Changes

1. **Task 0 — Global Closest-Zone-Wins Arbitration (`loop.gd` & all stations)**:
   - Added zero-allocation zone arbitrator in `loop.gd` using `PackedStringArray`, `PackedVector3Array`, and `PackedFloat32Array` (`register_zone`, `unregister_zone`, `get_active_zone_id`, `is_zone_active`, `is_any_zone_active`).
   - Updated station standing spots and radii:
     - `BakeryStation`: `"bakery"` at `(-5.15, 0, -3.85)` `r=1.40`, `"bakery_side"` at oven center `r=1.35`.
     - `CookingStation`: `"bread_dropoff"` at local `(-1.10, -0.12, 1.75)` / world `(-2.70, 0, -3.85)` `r=1.30`, `"cart_assembly"` at local `(-0.05, -0.12, 1.75)` / world `(-1.65, 0, -3.85)` `r=1.30`, `"output_tray"` at local `(0.92, -0.12, 1.75)` / world `(-0.68, 0, -3.85)` `r=1.25`, keeping standalone closest-zone fallback when `Loop` is absent.
     - `CustomerManager`/`Customer`: `"counter_serve"` always registered at `(0.45, 0, -3.55)` `r=1.35`.
     - `TaameyaStation`: `(1.85, 0.12, -5.2)` with standing spot `(2.00, 0, -3.85)`, `"taameya_fryer"` `r=1.30` and `"taameya_side"` `r=1.30`.
     - `TrashBin`: `(-5.4, 0, -1.0)`, `"trash_bin"` `r=1.30`.

2. **Extra Stations & Multi-Stage Reconfiguration (`extra_station.gd`, `loop.gd`)**:
   - Created `ExtraStation` supporting `"potato"`, `"egg"`, `"pickles"`, and `"platter"`.
   - Visibility and `"station_<kind>"` (`r=1.30`) zone registration track `Game.is_station_unlocked(kind)` on `_ready()`, `Game.pad_completed`, `Game.stage_changed`, and `Game.station_upgraded`.
   - Auto-production rate and capacity scale with `Game.station_level(kind, "speed" / "capacity")`.
   - Instantiated all 4 `ExtraStation` nodes under `Loop` and wired `Game.stage_changed` to reposition all stations via `StageLayouts.get_layout(stage_num)` (safely loaded with Stage 1..10 fallback layouts).

3. **Character Variants, Multi-Table & Multi-Item Orders (`loop_meshes.gd`, `customer.gd`, `customer_manager.gd`)**:
   - Added cached flat-shaded low-poly builds for 6 customer types (`"effendi"`, `"schoolkid"` 0.76x, `"grandmother"` 0.92x, `"tuktuk_driver"`, `"elderly_man"`, `"vip"` 2.5x payout) and dynamic `set_character_type()` without per-frame allocations.
   - Added on-demand cached order bubble textures per `(item_kind, qty)` (`1..4`) for `"sandwich"`, `"potato"`, `"egg"`, `"pickles"`, and `"platter"` (Stage 1 strictly preserves `"effendi"`/`"schoolkid"` ordering `"sandwich"` only; customer 0 at start is `"effendi"` ordering `"sandwich"` 1..3).
   - Extended `CustomerManager` to up to 6 pooled customers and multi-table seating (1 table / 3 stools in stages 1–3, 2 tables / 6 stools in 4–5, 3 tables / 9 stools in 6–10).
   - Wired `Game.get_item_price()` and `Game.record_customer_served()`.

4. **Helper Hooks & Guide Arrow (`cash_manager.gd`, `guide_arrow.gd`, stations, `loop.gd`)**:
   - Added `Loop` getters (`get_bakery`, `get_taameya`, `get_cooking`, `get_customer_manager`, `get_cash_manager`, `get_extra_station`, `get_delivery_station`) and station helper methods (`take_bread_for_helper`, `take_taameya_for_helper`, `deposit_bread_from_helper`, `deposit_taameya_from_helper`, `take_sandwich_for_helper`, `take_item_for_helper`, `serve_front_from_helper`, `collect_one_for_helper`).
   - Updated `guide_arrow.gd` to guide to unlocked extra stations when needed by the front customer and to ignore hidden or soft-gated pads while preserving the Stage 1 guide sequence.

## Verification
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit` -> exit code `0`, zero parse/scene errors.
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit-after 5` -> exit code `0`, zero runtime/parse errors.
