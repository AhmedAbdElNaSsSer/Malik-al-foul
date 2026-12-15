# Worker B3 (`loop_delivery`) Status Report

## Summary of Changes

1. **Delivery Point Station (`scripts/loop/delivery_station.gd`, `scripts/loop/loop_meshes.gd`, `scripts/loop/loop.gd`)**:
   - Created `DeliveryStation` (`نقطة الدليفري`), active when `Game.get_stage_number() >= 6` and either `Game.is_helper_unlocked("delivery_rider")` or `Game.is_station_unlocked("delivery")` is true.
   - Added flat-shaded low-poly `LoopMeshes.build_delivery_station_mesh()` (teal/red/cream counter, red/cream striped delivery awning with box emblem, order clipboard, packing mat) and `LoopMeshes.build_delivery_box_mesh()` plus teal/cream floor ring.
   - Registers/unregisters zone `"delivery_point"` (`radius = 1.35`) with `Loop` based on active state.
   - Positioned from `StageLayouts.get_layout(stage_num)["extra_stations"]["delivery"]` (`pos` and `standing`), with `get_standing_spot()`, `is_active()`, and `get_delivery_bay_pos()` exposed.
   - When `"delivery_point"` is the active zone, accepts `"platter"` or `"sandwich"` from the player's back stack, animates packed delivery boxes, spawns cash equal to `int(Game.get_item_price(item) * 1.35)` via `CashManager.spawn_cash(...)` (with `Game.add_cash` fallback), calls `Game.record_delivery_completed()`, and emits `delivery_completed(item_kind, payout)`.
   - Wired into `Loop` (`_ensure_delivery_station()`, `get_delivery_station()`, layout application on `stage_changed`, and unlock refresh on `pad_completed` and `helper_unlocked`; also fixed `ExtraStation` layout application to resolve `"standing"` world coordinates in addition to `"standing_offset"`).

2. **Customer & CustomerManager (`scripts/loop/customer.gd`, `scripts/loop/customer_manager.gd`, `scripts/loop/loop_meshes.gd`)**:
   - Kept `Customer.get_ordered_item() -> String` returning the exact ordered item kind.
   - Added distinct `"delivery_guest"` character rig in `LoopMeshes` (red/cream courier helmet/cap with dark visor + teal jacket + red/cream insulated takeout backpack) spawned in Stages 6+.
   - Enhanced `"vip"` customers (Stages 9–10, gold lapel/tie/sunglasses, `2.5x` payout) with a golden-trimmed & warm gold-tinted order bubble (`_bake_bubble_texture(..., is_vip=true)`).
   - Added Rush Hour integration in `Customer`: when `Game.is_rush_hour_active()` is true, customers walk 30% faster (`walk_speed * 1.3`) and eat 25% faster (`eat_duration * 0.75`, via `1.0 / 0.75` eat rate), with `get_effective_walk_speed()` and `get_effective_eat_duration()` helpers.
   - Verified `CustomerManager.serve_front_from_helper(item_kind: String)` supports `"sandwich"`, `"potato"`, `"egg"`, `"pickles"`, and `"platter"` while preserving Stage 1's approved cycle. Added `get_front_ordered_item()`.

3. **CashManager (`scripts/loop/cash_manager.gd`)**:
   - Verified `CashManager.collect_one_for_helper()` calls `_award_cash(amt)` and emits `cash_collected.emit(amt, pos + Vector3(0.0, 0.4, 0.0))`.

4. **GuideArrow (`scripts/loop/guide_arrow.gd`)**:
   - Preserved all Stage 1 guide steps unchanged.
   - Added `"delivery_point"` guidance in Stage 6+ when `DeliveryStation.is_active()` is true and the player carries deliverable `"platter"` or `"sandwich"` not currently requested at the front counter, alongside existing extra-station support (`"extra_" + wanted_item`).

## Verification

- Ran `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`: exit code `0`, zero parse errors.
- Ran headless verification script (`verify_b3.gd`) instantiating `res://scenes/loop/loop.tscn` and testing all `scripts/loop/*.gd` scripts, `DeliveryStation` activation/positioning/1.35x payout/`CashManager` spawn+collect signal, `delivery_guest` & `vip` meshes/2.5x payout, Rush Hour `1.3x` walk / `0.75x` eat modifiers, and `serve_front_from_helper` across all 5 item kinds: printed `VERIFY_B3_OK`, exit code `0`.
