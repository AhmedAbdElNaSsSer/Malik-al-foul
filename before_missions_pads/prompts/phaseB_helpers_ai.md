You are Worker B2 (`helpers_ai`) for Phase B of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\scripts\loop\loop.gd`, `D:\game\scripts\loop\loop_meshes.gd`, `D:\game\scripts\loop\bakery_station.gd`, `D:\game\scripts\loop\taameya_station.gd`, `D:\game\scripts\loop\cooking_station.gd`, `D:\game\scripts\loop\customer_manager.gd`, `D:\game\scripts\loop\cash_manager.gd`, `D:\game\scripts\world\stage_layouts.gd`, and `D:\game\scripts\autoload\game.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\helpers\`
- `D:\game\scenes\helpers\`
Do NOT edit any other files. (The orchestrator will add `Helpers` to `scenes/main.tscn` after Phase B!) Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Create `D:\game\scripts\helpers\helper_worker.gd` — cheap, pooled, low-poly flat-shaded helper NPC (using `LoopMeshes` shared matte/metal materials, NO NavigationServer3D, zero per-frame allocations in `_physics_process`):
   Supports roles:
   - `"shop_boy"` (`صبي المحل`, Stage 2+): teal apron + cap. Alternates picking bread from `BakeryStation.take_bread_for_helper(cap)` -> depositing at `CookingStation.deposit_bread_from_helper(n)` and picking taameya from `TaameyaStation.take_taameya_for_helper(cap)` -> depositing at `CookingStation.deposit_taameya_from_helper(n)` (intelligently picks whichever buffer is lower!). Shows small visible carried item prop on back/tray. Speed & carry scale with `Game.helper_level("shop_boy")`.
   - `"server"` (`عامل التقديم`, Stage 2+): mustard apron + cap. Checks front customer's ordered item (`front.get_ordered_item()` if available, else `"sandwich"`). Walks to `CookingStation` output tray (`take_sandwich_for_helper`) or matching `ExtraStation` (`take_item_for_helper`), carries it to counter, and serves via `CustomerManager.serve_front_from_helper(item_kind)`.
   - `"waiter"` (`جرسون`, Stage 4+): burgundy apron + cap. Checks `CashManager.has_cash()`; walks to `CashManager.get_nearest_cash_pos(global_position)` and collects via `CashManager.collect_one_for_helper()`. When no cash is waiting, patrols smoothly near dining tables.
   - `"manager_bakery"`, `"manager_cart"`, `"manager_kitchen"` (`معلم`, Stage 5-6+): dark vest + white cap + gold badge. Stands beside assigned station (bakery / cart / extra stations), gently animates inspecting/nodding, and periodically boosts station buffers (e.g. every `max(2.0, 5.0 - level*0.5)`s adds +1 bread/taameya/sandwich buffer or speeds cooking via safe method calls).
   - `"delivery_rider"` (`دليفري`, Stage 6+): red helmet + teal delivery jacket riding a chunky flat-shaded low-poly **delivery scooter**! Parks near `StageLayouts["extra_stations"]["delivery"]["pos"]`. Periodically loads an order (prefers platter from `ExtraStation("platter")` or sandwich from `CookingStation` output tray, or packs a fresh delivery order if busy), drives smoothly to `street_exit`, waits briefly off-street, returns to delivery bay, and awards `Game.add_cash(payout)` + calls `Game.record_delivery_completed()` + spawns a cash drop or directly awards with visual bounce!
   - `"branch_manager"` (`مدير فرع`, Stage 7+): smart navy jacket + tie standing near shop entrance when `branch_manager_<stage>` is unlocked for the current stage.

2. Create `D:\game\scripts\helpers\conveyor_belt.gd` — flat-shaded low-poly **Conveyor Belt** (Stage 3+ when `Game.is_helper_unlocked("conveyor")`):
   - Lane 1 (level 1+): visually connects Bakery standing area -> Bread Drop-off area (positioned neatly along the back counter/sidewalk edge so it NEVER blocks player walking!).
   - Lane 2 (level 2+): connects Taameya area -> Cart Assembly area.
   - Uses a `MultiMeshInstance3D` (pool of 8 items) to visually slide bread loaves / taameya patties smoothly along the belt!
   - Automatically calls `BakeryStation.take_bread_for_helper(1)` -> slides along belt -> `CookingStation.deposit_bread_from_helper(1)` at interval scaled by `Game.helper_level("conveyor")`.

3. Create `D:\game\scripts\helpers\helper_manager.gd` and `D:\game\scenes\helpers\helpers.tscn` (root `Node3D` named `Helpers` in group `"helpers"`):
   - Instantiates & pools all helper workers (`shop_boy`, `server`, `waiter`, `manager_bakery`, `manager_cart`, `manager_kitchen`, `delivery_rider`, `branch_manager`) and `ConveyorBelt`.
   - Connects to `Game.helper_unlocked`, `Game.pad_completed`, `Game.stage_changed`, `Game.upgrade_changed`.
   - Automatically activates/deactivates each helper based on `Game.is_helper_unlocked(id)` and repositions them cleanly to match `StageLayouts.get_layout(stage_num)` on `stage_changed`.
   - Exposes `get_active_helper_ids() -> Array[String]` and `get_helper(id: String) -> Node` for testing!

4. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\B2_helpers_ai.md`.
