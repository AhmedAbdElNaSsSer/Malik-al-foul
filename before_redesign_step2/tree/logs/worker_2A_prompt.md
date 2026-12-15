You are Worker 2A for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY MODIFY THESE FILES:
- D:\game\scripts\helpers\conveyor_belt.gd
- D:\game\scripts\helpers\helper_manager.gd
- D:\game\scripts\helpers\helper_worker.gd

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

RULES:
- Target 120 fps, never below 60: zero per-frame heap allocations in _process/_physics_process, use MultiMeshInstance3D and cached ArrayMeshes.
- Match the warm Egyptian flat-shaded low-poly style (using LoopMeshes palette & helpers).
- NEVER block walk paths, standing spots, OR the behind-cart cook lane (`cook_spot = cart_pos + Vector3(0, 0, -1.20)` = `(-1.6, 0, -6.80)`).

EXISTING APIs YOU CAN CALL (already implemented in Wave 1):
- `Game`:
  - Helpers in `economy.json`: `cook`, `shop_boy`, `server`, `conveyor`, `cleaner`, `tea_boy`, `waiter`, `fryer_chef`, `cashier`, `manager_bakery`, `manager_cart`, `manager_kitchen`, `delivery_rider`, `branch_manager_7`..`branch_manager_16`.
  - Signals: `helper_unlocked`, `pad_completed`, `stage_changed`, `upgrade_changed`, `prestige_completed`.
  - Methods: `get_stage_number()`, `get_max_stage_count()`, `is_helper_unlocked(id)`, `helper_level(id)`, `is_station_unlocked(id)`.
- `CookingStation` (`_cooking`):
  - `get_cook_spot() -> Vector3` (BEHIND the cart!)
  - `set_cook_helper_present(present: bool)`
  - `get_bread_dropoff_spot()`, `get_assembly_spot()`, `get_output_tray_spot()`
  - `deposit_bread_from_helper(n)`, `deposit_taameya_from_helper(n)`, `take_sandwich_for_helper(max_n)`, `deposit_extra_item_from_conveyor(kind, n)`
- `CustomerManager` (`_customers`):
  - `get_front_customer()`, `get_counter_serve_spot()`, `serve_front_from_helper(item_kind)`
  - `get_waiting_customers() -> Array`, `boost_waiting_patience(amount_sec: float) -> bool`
- `StageLayouts.get_layout(stage_num)` supports stages 1..16 and provides `cook_spot`, `waiting_area_center`, `street_entry`, `street_exit`, `bakery_pos`, `cart_pos`, `taameya_pos`, `extra_stations`, `tables`.

DETAILED TASKS:

1. D:\game\scripts\helpers\conveyor_belt.gd (Feature #1 — Conveyor Belt Behind EVERY Machine, All Linked to Cart + Prestige Wipe):
   - Build a complete rear conveyor belt network behind EVERY active/unlocked machine, ALL linked into a rear trunk feeding directly into the cooking spot (cart):
     - Core machines (always active from Stage 1):
       - `"bakery"`: behind Bakery (`bakery_pos + (0, 0.92, -0.78)`) -> rear trunk (`z = cart_pos.z - 1.75` or high rear bridge at `y = 1.45, z = cart_pos.z - 0.72`? WAIT — think carefully about clearance for the behind-cart cook lane!).
       - CLEARANCE CHECK: `cart_pos` is `(-1.6, 0.12, -5.6)`, `CartCollider` back edge is `z = -6.28`, `cook_spot` is `(-1.6, 0.0, -6.80)`, `BackWallCollider` front face is `z = -7.60`.
       - So put the rear conveyor belt trunk cleanly along `z = -7.35` (flush against the back wall, BEHIND the cook lane, at height `y = 1.05`) with a short elevated feed arm/chute turning forward into the cart rear at `y = 1.38` (or connecting directly behind each machine to the rear trunk at `z = -7.35`, with the cart intake bridge right behind the cart at `x = cart_pos.x, z = -6.28` elevated slightly or curving cleanly around the side of the cook spot so neither the player nor the cook helper clips into belt legs!). Even better: put the cart intake chute at `x = cart_pos.x - 1.15` (left rear corner of cart) and `x = cart_pos.x + 1.15` (right rear corner of cart) connecting from the back trunk (`z = -7.35`), leaving the center behind-cart cook spot `(-1.6, 0, -6.80)` 100% visually open and unobstructed!
       - `"taameya"`: behind Taameya Fryer (`taameya_pos + (0, 0.96, -0.75)`) -> rear trunk (`z = -7.35`) -> cart right-rear intake (`cart_pos + (1.10, 1.18, -0.58)`).
     - Extra machines (become visible & active automatically whenever `Game.is_station_unlocked(kind)` is true):
       - `"potato"` (at `(-6.2, 0.12, -2.8)`): spur behind machine (`x = -6.92`) -> left-wall trunk north to `(-6.92, 1.05, -7.35)` -> joins rear trunk -> cart intake!
       - `"egg"` (at `(-6.2, 0.12, 1.4)`): spur behind machine (`x = -6.92`) -> joins left-wall trunk -> rear trunk -> cart intake!
       - `"platter"` (at `(-6.2, 0.12, 3.8)`): spur behind machine (`x = -6.92`) -> joins left-wall trunk -> rear trunk -> cart intake!
       - `"pickles"` (at `(3.6, 0.12, -5.6)`): spur behind machine (`(3.6, 1.05, -7.35)`) -> joins rear trunk going west -> cart right-rear intake!
   - Visibility & Flow:
     - The conveyor network behind active/unlocked machines is ALWAYS VISIBLE (even at Stage 1 with `conveyor` helper Lv 0!), so items visibly flow along the belts behind every machine to the cart!
     - At Lv 0 (before buying `conveyor` helper): gentle base flow (e.g. spawn interval `3.4s`, travel time `1.8s`, and only pulls from Bakery if `bakery.get_bread_count() >= 2` so Stage 1 always leaves bread for manual pickup too!).
     - When `conveyor` helper is unlocked (Lv 1..5): accelerates dramatically (interval `1.6s -> 0.45s`, travel time `1.1s -> 0.55s`, pulls at count >= 1, activates faster multi-item flow across ALL unlocked machines!).
     - Every unlocked extra machine (`potato`, `egg`, `pickles`, `platter`) also spawns moving items (using pooled `MultiMeshInstance3D`s — one per item kind, zero per-frame allocations!) that travel along its behind-machine spur + trunk all the way to the cart!
   - Expose clear inspection API for tests:
     - `func get_machine_conveyors() -> Dictionary` (returns `{machine_id: {"active": bool, "visible": bool, "linked_to_cart": bool, "waypoints": PackedVector3Array}}` for all 6 machines: `bakery`, `taameya`, `potato`, `egg`, `pickles`, `platter`)
     - `func is_machine_linked(machine_id: String) -> bool`
     - `func get_active_lane_count() -> int`
     - `func clear_all_items() -> void` (clears all in-flight slots & hides multimesh instances — connected to `Game.prestige_completed`!)
   - Preserve existing public methods (`configure_for_stage`, `set_active`, `update_level`, `is_active`, `is_lane2_active`, `get_in_flight_bread_count`, `get_in_flight_taameya_count`) so nothing breaks! Note: `is_active()` should return `true` when `conveyor` helper is unlocked (or have `is_network_visible() -> true` and `is_boosted() -> _level > 0`; wait — check `upgrade_audit` expectation: previously `conveyor` Lv 1 activated lane 1 and Lv 2 activated lane 2. Make sure upgrading `conveyor` Lv 0->1->2 visibly increases throughput/speed AND `is_active()` reflects `_level >= 1` while the physical belt network behind all unlocked machines is always visible (`visible = true`) and moving!).

2. D:\game\scripts\helpers\helper_manager.gd:
   - Add ALL 5 new helper roles to `WORKER_ROLES`:
     `["cook", "shop_boy", "server", "cleaner", "tea_boy", "waiter", "fryer_chef", "cashier", "manager_bakery", "manager_cart", "manager_kitchen", "delivery_rider", "branch_manager"]`.
   - Update `_apply_stage_layout` and `refresh_helpers` to support stages `1..16` (use `Game.get_max_stage_count()`).
   - Connect to `Game.prestige_completed` -> call `reset_for_prestige()` (clears all helper carried stacks, resets `cooking.set_cook_helper_present(false)`, calls `conveyor.clear_all_items()`, calls `refresh_helpers()`).
   - Ensure `_conveyor` also refreshes its active unlocked machine lanes on `pad_completed`, `stage_changed`, `helper_unlocked`, and `prestige_completed`!

3. D:\game\scripts\helpers\helper_worker.gd (Feature #3 New Helpers + Cook Behind Cart, Feature #6 Rider Despawn, CTO 15 Hz AI):
   - **CTO PERFORMANCE FIX — 10–20 Hz AI WITH SMOOTH INTERPOLATED MOVEMENT**:
     - Add `const AI_TICK_INTERVAL: float = 0.066` (~15 Hz, strictly inside 10–20 Hz).
     - Add `var _ai_accum: float = 0.0`, `var _ai_tick_count: int = 0`, `func get_ai_tick_count() -> int: return _ai_tick_count`.
     - Add cached movement target variables (`_has_move_target: bool`, `_move_target: Vector3`, `_move_speed: float`, `_move_arrive_dist: float`, `_idle_face_yaw: float`).
     - In `_physics_process(delta)`:
       - Run smooth position interpolation (`_step_smooth_movement(delta)`) & limb/idle animation EVERY frame at 120 fps!
       - Accumulate `_ai_accum += delta`; ONLY run state-machine decision logic (`_tick_ai(step_dt)`) when `_ai_accum >= AI_TICK_INTERVAL` (incrementing `_ai_tick_count += 1`)!
       - Also guard `_ensure_loop_refs()` cleanly.
   - **NEW ROLE 1: `"cook"` (`طباخ` — MUST STAND BEHIND THE CART TO COOK)**:
     - Distinct Egyptian chef look: white pleated chef toque hat (`طاقية شيف`), crisp white chef coat/apron with gold trim & wooden ladle prop in hand!
     - Home & work position: directly BEHIND the cart at `cooking.get_cook_spot()` (fallback `layout["cook_spot"]` = `(-1.6, 0.0, -6.80)`), facing `+Z` (`yaw = 0.0`, facing the cart!).
     - When active: walks to `get_cook_spot()` behind the cart; once arrived (within `0.45m` of `get_cook_spot()`), calls `_cooking.call("set_cook_helper_present", true)` and plays lively stirring/cooking arm animations whenever `_cooking.is_assembling()`!
     - When deactivated (`set_active(false)` or prestige): calls `_cooking.call("set_cook_helper_present", false)`!
     - Verify `global_position.z < cart_pos.z - 0.5`!
   - **NEW ROLE 2: `"cleaner"` (`عامل نظافة` — Busser)**:
     - Distinct outfit: Cairo teal work shirt, folded cream towel/apron, cap.
     - Patrols dining tables, collects cash stacks near tables (like an assistant waiter), and passively speeds table eating + boosts tips via `Game.get_cleaner_speed_mult()` / `Game.get_cleaner_tip_mult()`.
   - **NEW ROLE 3: `"tea_boy"` (`قهوجي` — Hospitality Tea Boy)**:
     - Distinct outfit: traditional crimson vest + white galabeya + red tarboush/cap + small brass tray prop.
     - Walks around the **Customer Waiting Area** (`layout["waiting_area_center"]`), periodically serving mint tea to waiting customers (`_customers.call("boost_waiting_patience", 5.0 + float(_level) * 1.5)` every `3.5s -> 1.8s`), visibly bobbing/nodding as he serves!
   - **NEW ROLE 4: `"fryer_chef"` (`معلم الطعمية` — Fryer Assistant)**:
     - Distinct outfit: ochre/burgundy striped apron, headband/cap.
     - Stands beside the Taameya Fryer (`taameya_pos + (1.05, 0, 0.25)`), actively fries and feeds taameya into `_cooking.deposit_taameya_from_helper(1)` AND boosts unlocked extra stations (`potato`, `egg`) periodically!
   - **NEW ROLE 5: `"cashier"` (`كاشير` — Counter Cashier)**:
     - Distinct outfit: neat navy vest, crisp collared shirt, glasses/visor.
     - Stands near the Counter (`counter_serve_spot + (-1.05, 0, -0.35)`), speeds up serving (`Game.get_cashier_serve_mult()`), boosts checkout prices, and periodically helps serve sandwiches from the output tray to the front waiting customer!
   - **FEATURE #6 — DELIVERY RIDER DESPAWN AFTER ORDER**:
     - Update `_process_delivery_rider` / `_tick_ai`:
       - `_delivery_exit_pos` uses `layout["street_exit"]` (already far off-screen at `x = 12.2, z = 5.2`).
       - When `DRIVING_OUT` reaches `_delivery_exit_pos`:
         - Enter `AIState.OFF_STREET`.
         - **HIDE / DESPAWN the rider**: set `visible = false` (and `_rig_root.scale = Vector3.ONE * 0.05` shrinking smoothly over the last `1.5m` of `DRIVING_OUT` before hiding!), so the delivery rider genuinely walks/rides away and DISAPPEARS after an order instead of staying visible!
       - After off-street delivery timer finishes: complete payout, set `_set_delivery_parcel_visible(false)`, restore `visible = true` and normal scale, and ride back in (`RETURNING`) from `_delivery_exit_pos` to `_delivery_pos` for the next order!
       - Expose `func is_despawned_off_street() -> bool` (returns `_ai_state == AIState.OFF_STREET and not visible`) for audit tests!
   - **PRESTIGE WIPE**:
     - Ensure `clear_for_prestige()` clears carried stack, resets `cook_helper_present` if role == `"cook"`, and resets state cleanly.

After editing, run:
`D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero parse/load errors! Summarize all changes concisely at the end.
