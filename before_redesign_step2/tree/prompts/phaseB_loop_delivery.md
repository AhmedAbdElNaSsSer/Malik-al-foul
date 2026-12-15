You are Worker B3 (`loop_delivery`) for Phase B of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\scripts\loop\loop.gd`, `D:\game\scripts\loop\loop_meshes.gd`, `D:\game\scripts\loop\customer.gd`, `D:\game\scripts\loop\customer_manager.gd`, `D:\game\scripts\loop\cash_manager.gd`, `D:\game\scripts\loop\guide_arrow.gd`, and `D:\game\scripts\world\stage_layouts.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\loop\`
- `D:\game\scenes\loop\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Create `D:\game\scripts\loop\delivery_station.gd` (Stage 6+ Delivery Point `نقطة الدليفري`):
   - Visible and active when `Game.get_stage_number() >= 6` and (`Game.is_helper_unlocked("delivery_rider")` or `Game.is_station_unlocked("delivery")`).
   - Built with `LoopMeshes` flat-shaded low-poly counter, red/cream delivery box awning, order clipboard, and teal floor ring.
   - Registers zone `"delivery_point"` (`radius = 1.35`) with `Loop` when active (and unregisters when hidden).
   - Positioned at `StageLayouts.get_layout(stage_num)["extra_stations"]["delivery"]["pos"]` with standing spot at `"standing"`.
   - Player interaction: when `"delivery_point"` is the active zone, accepts `"platter"` OR `"sandwich"` from player's back stack, packs a delivery box, pays `int(Game.get_item_price(item) * 1.35)` via `CashManager.spawn_cash(...)` (or directly `Game.add_cash` + emits `delivery_completed`), and calls `Game.record_delivery_completed()`!
   - Exposes `get_standing_spot() -> Vector3`, `is_active() -> bool`, and `get_delivery_bay_pos() -> Vector3`.
   - Wire `DeliveryStation` cleanly into `scripts/loop/loop.gd` (`get_delivery_station()`) and reposition on `stage_changed` + refresh on `pad_completed` / `helper_unlocked`.

2. Enhance `scripts/loop/customer.gd` & `scripts/loop/customer_manager.gd`:
   - Add `get_ordered_item() -> String` on `Customer` so helpers (Server) and GuideArrow always know the exact ordered item kind!
   - Add a distinct `"delivery_guest"` customer look (helmet/cap + backpack picking up takeout at counter) for Stages 6+, and make sure `"vip"` customers (Stage 9-10) have a golden trim/tint on their order bubble & gold lapel/sunglasses and pay `2.5x`!
   - Rush Hour integration: when `Game.is_rush_hour_active()` is true, customers walk 30% faster (`walk_speed * 1.3`) and eat 25% faster (`eat_duration * 0.75`) so the rush feels energetic without any punishment or fail state!
   - Ensure `CustomerManager.serve_front_from_helper(item_kind: String) -> bool` works cleanly for ALL item kinds (`sandwich`, `potato`, `egg`, `pickles`, `platter`) and respects Stage 1 approved cycle!

3. Verify `CashManager.collect_one_for_helper()` in `scripts/loop/cash_manager.gd`:
   - Make sure when a Waiter helper collects cash via `collect_one_for_helper()`, it calls `_award_cash(amt)` AND emits `cash_collected.emit(amt, pos + Vector3(0.0, 0.4, 0.0))` so HUD floating `+N` animates smoothly!

4. Verify `guide_arrow.gd` stays rock-solid in Stage 1 (all existing Stage 1 guide steps unchanged!) and supports extra stations + delivery point in later stages.

5. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

6. Write concise status report to `D:\game\status\B3_loop_delivery.md`.
