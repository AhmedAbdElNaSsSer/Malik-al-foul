# Worker B2 (`helpers_ai`) Status Report

## Files Created
- `scripts/helpers/helper_worker.gd` — Pooled low-poly flat-shaded helper NPC (`HelperWorker`) using `LoopMeshes` shared matte/metal materials, zero `NavigationServer3D`, and zero per-frame heap allocations in `_physics_process`.
- `scripts/helpers/conveyor_belt.gd` — Flat-shaded low-poly `ConveyorBelt` (Stage 3+) with Lane 1 (Bakery -> Bread Drop-off, level 1+) and Lane 2 (Taameya -> Cart Assembly, level 2+) positioned along the rear counter edge, using `MultiMeshInstance3D` pools (8 items per lane) and automatic station transfer calls.
- `scripts/helpers/helper_manager.gd` — Pooled `HelperManager` managing all helper roles and `ConveyorBelt`, reacting to `Game.helper_unlocked`, `Game.pad_completed`, `Game.stage_changed`, and `Game.upgrade_changed`, and exposing `get_active_helper_ids()` and `get_helper(id)`.
- `scenes/helpers/helpers.tscn` — Root `Node3D` named `Helpers` in group `"helpers"` with `helper_manager.gd`.

## Implemented Helper Roles
- `shop_boy` (`صبي المحل`): Teal apron & cap; balances lower CookingStation buffer between `BakeryStation.take_bread_for_helper` -> `CookingStation.deposit_bread_from_helper` and `TaameyaStation.take_taameya_for_helper` -> `CookingStation.deposit_taameya_from_helper` with visible carried item stack; speed & capacity scale with `Game.helper_level("shop_boy")`.
- `server` (`عامل التقديم`): Mustard apron & cap; checks front customer's `get_ordered_item()`, picks from `CookingStation.take_sandwich_for_helper` or matching `ExtraStation.take_item_for_helper`, and serves via `CustomerManager.serve_front_from_helper`.
- `waiter` (`جرسون`): Burgundy apron & cap; collects table cash via `CashManager.has_cash()` / `get_nearest_cash_pos()` / `collect_one_for_helper()`, and patrols dining table perimeters when idle.
- `manager_bakery`, `manager_cart`, `manager_kitchen` (`معلم`): Dark vest, white cap, gold badge; inspects/nods beside assigned station and boosts buffers every `max(2.0, 5.0 - level * 0.5)`s via safe helper calls.
- `delivery_rider` (`دليفري`): Red helmet & teal jacket riding a flat-shaded low-poly delivery scooter; loads from `ExtraStation("platter")` or `CookingStation` output tray (or packs fresh order when busy), drives to `street_exit`, waits off-street, returns, awards `Game.add_cash(payout)` + `Game.record_delivery_completed()`, and bounces.
- `branch_manager` (`مدير فرع`): Navy jacket & tie standing near shop entrance when `branch_manager_<stage>` is unlocked for the current stage.

## Verification
- Ran `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit` -> exit code `0`, zero parse errors.
- Ran `--check-only --script` on `helper_worker.gd`, `conveyor_belt.gd`, `helper_manager.gd`, and headless scene load on `res://scenes/helpers/helpers.tscn` -> all exited `0` with zero errors.
- Note: `scenes/main.tscn` was not edited (orchestrator will instance `scenes/helpers/helpers.tscn` into `scenes/main.tscn` after Phase B).
