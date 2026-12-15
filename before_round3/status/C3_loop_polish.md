# Worker C3 (`loop_polish`) Status Report

## Files Modified
- `D:\game\scripts\loop\bakery_station.gd`
- `D:\game\scripts\loop\taameya_station.gd`
- `D:\game\scripts\loop\cooking_station.gd`
- `D:\game\scripts\loop\extra_station.gd`
- `D:\game\scripts\loop\delivery_station.gd`
- `D:\game\scripts\loop\trash_bin.gd`
- `D:\game\scripts\loop\loop_meshes.gd`
- `D:\game\scripts\loop\customer.gd`
- `D:\game\scripts\loop\customer_manager.gd`
- `D:\game\scripts\loop\cash_manager.gd`
- `D:\game\scripts\loop\guide_arrow.gd`
- `D:\game\scripts\helpers\helper_worker.gd`

## Summary of Changes
1. **Floor Ring Elevation (`y = 0.028` world across all 10 stages)**:
   - Updated `FloorRing` positions in `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd` (`BreadDropoffRing`, `AssemblyRing`, `OutputTrayRing`), `extra_station.gd`, `delivery_station.gd`, and `trash_bin.gd` to `0.028 - global_position.y` (`-0.092` on `y = 0.12` stations, `0.028` on `y = 0.0` stations), kept synced in `update_zones()` and `set_standing_offset()`.
2. **VIP Customer Polish (Stages 9–10)**:
   - Enhanced `"vip"` character mesh in `loop_meshes.gd` with bolder gold lapels/tie/pocket-square/belt-buckle and a low-poly gold crown-band accent (zero extra lights, shared matte material).
   - Added pooled `VipFloorRing` in `customer.gd` at world `y = 0.028` visible only while `WAITING_AT_COUNTER`, and enriched the VIP golden order bubble trim (`_bake_bubble_texture`).
   - Updated `customer_manager.gd` to spawn VIPs at `35%` in Stage 9 and `45%` in Stage 10, ordering `"platter"` (when unlocked) or `"sandwich"` at `2.5x` payout, while preserving Stage 1 (`effendi`/`schoolkid`, `"sandwich"` only) 100%.
3. **Helpers, GuideArrow & Zero-Allocation Audit**:
   - Added `CashManager.collect_nearest_for_helper(from_pos)` (zero allocations) and updated `HelperWorker` (`waiter`) to patrol all 2–3 tables facing each table center and collect the nearest cash stack at the visited table.
   - Positioned `delivery_rider` cleanly in the delivery bay (`deliv_pos + (0, 0, 1.25)` matching `DeliveryStation.bay_offset`), fixed return-bounce clobbering in `PARKED_LOADING`, and aligned `OFF_STREET` turn-around before `RETURNING`.
   - Enhanced `branch_manager` in Stages 7–10 with a gentle welcoming wave and nod near the entrance.
   - Eliminated per-frame `get_nodes_in_group("unlock_pad")` allocations in `GuideArrow`, fixed the full-stack trash fallback when carrying unrequested sandwiches without delivery active, and verified guidance across Stages 1–10 including `stage_10_flagship`.
   - Cached `/root/Game` references across loop stations, `CashManager`, `Customer`, and `CustomerManager` to eliminate per-frame node path lookups.

## Verification
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`: exit code `0`, zero parse errors.
- Headless verification (`verify_c3.gd` in conversation scratch): verified world `y = 0.028` on all station floor rings in Stages 1/6/10, Stage 1 invariants, Stage 9 (`0.347`) and Stage 10 (`0.428`) VIP rates & `platter`/`sandwich` orders & `2.5x` payout & `VipFloorRing`, Waiter 3-table patrol & `collect_nearest_for_helper`, Delivery Rider bay clearance, Branch Manager active in Stage 10, and `GuideArrow` across Stages 1–10 including `stage_10_flagship` -> printed `VERIFY_C3_OK`, exit code `0`.
