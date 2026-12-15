You are Worker A4 (`loop_core`) for Phase A of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\status\fix2.md`, `D:\game\design\04-characters.png`, and ALL existing files in `D:\game\scripts\loop\` and `D:\game\scenes\loop\` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\loop\`
- `D:\game\scenes\loop\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

CRITICAL REQUIREMENTS:
1. **TASK 0 — RADIUS FIX (Global Closest-Zone-Wins Arbitration)**:
   - In `scripts/loop/loop.gd`, implement a zero-allocation zone arbitrator:
     - `register_zone(zone_id: String, pos: Vector3, radius: float)`
     - `unregister_zone(zone_id: String)`
     - `get_active_zone_id() -> String`
     - `is_zone_active(zone_id: String) -> bool`
     - `is_any_zone_active(zone_ids: Array[String]) -> bool`
   - Once per `_physics_process`, iterate the registered zone arrays (`PackedStringArray`, `PackedVector3Array`, `PackedFloat32Array` — zero heap allocations per frame!) and find the SINGLE zone with the smallest XZ distance to the player whose distance `<= radius`. Store its `zone_id` as `_active_zone_id`.
   - Give EVERY station generous standing zones (`1.25–1.40m` radius) so walking up from the front or sides or slightly off-center ALWAYS works reliably, while closest-zone-wins GUARANTEES adjacent stations NEVER give or take the wrong item:
     - `BakeryStation`: registers `"bakery"` at standing spot `(-5.15, 0, -3.85)` `r=1.40` and `"bakery_side"` at oven center `r=1.35`. Only transfers bread when `loop.is_any_zone_active(["bakery", "bakery_side"])`.
     - `CookingStation`: registers `"bread_dropoff"` at `(-2.70, 0, -3.85)` `r=1.30`, `"cart_assembly"` at `(-1.65, 0, -3.85)` `r=1.30`, `"output_tray"` at `(-0.68, 0, -3.85)` `r=1.25` (computed relative to `CookingStation.global_position`, which is `(-1.6, 0.12, -5.6)` in Stage 1, so local offsets are `(-1.10, -0.12, 1.75)`, `(-0.05, -0.12, 1.75)`, `(0.92, -0.12, 1.75)`). Only transfers when `loop.is_zone_active(...)`!
     - `CustomerManager` / `Customer`: registers `"counter_serve"` at the stage's counter serve spot (Stage 1: `(0.45, 0, -3.55)`, `r=1.35`). Front customer ONLY accepts items from player when `loop.is_zone_active("counter_serve")`! Note: keep `"counter_serve"` ALWAYS registered at the counter spot so standing at the counter NEVER accidentally triggers `taameya_fryer` or `output_tray`!
     - `TaameyaStation`: positioned at stage's `taameya_pos` (Stage 1: `(1.85, 0.12, -5.2)`), standing spot offset `(0.15, -0.12, 1.35)` -> world `(2.00, 0, -3.85)`. Registers `"taameya_fryer"` `r=1.30` and `"taameya_side"` at pan center `r=1.30`. Only transfers taameya when `loop.is_any_zone_active(["taameya_fryer", "taameya_side"])`!
     - `TrashBin`: registers `"trash_bin"` at `global_position` `r=1.30`. Only discards when `loop.is_zone_active("trash_bin")`.
     - Check separation math in Stage 1:
       - `bakery (-5.15)` <-> `bread_dropoff (-2.70)` = 2.45m
       - `bread_dropoff (-2.70)` <-> `cart_assembly (-1.65)` = 1.05m (closest-zone boundary at x=-2.175)
       - `cart_assembly (-1.65)` <-> `output_tray (-0.68)` = 0.97m (boundary at x=-1.165)
       - `output_tray (-0.68)` <-> `counter_serve (0.45, -3.55)` = 1.17m (boundary at x=-0.12)
       - `counter_serve (0.45, -3.55)` <-> `taameya_fryer (2.00, -3.85)` = 1.58m (completely non-overlapping AND protected by closest-zone-wins!)
     - Keep `CookingStation` fallback working cleanly even if `Loop` is tested standalone.

2. **Multi-Stage Reconfiguration + New Stations (`extra_station.gd`)**:
   - Create `D:\game\scripts\loop\extra_station.gd` for unlockable stage 4+ stations: `"potato"` (`قلاية بطاطس`), `"egg"` (`محطة بيض`), `"pickles"` (`ركن المخلل`), `"platter"` (`أطباق عائلية`).
   - Each `ExtraStation`:
     - Only visible & active when `Game.is_station_unlocked(station_kind)` is true (check on `_ready()`, `Game.pad_completed`, `Game.stage_changed`).
     - Auto-produces its `item_kind` at interval scaled by `Game.station_level(station_kind, "speed")` up to capacity scaled by `Game.station_level(station_kind, "capacity")`.
     - Displays a distinct flat-shaded low-poly station prop + stacked visual items + floor ring (`LoopMeshes` builders).
     - Registers zone `"station_" + station_kind` with `Loop` (`r=1.30`) when active, and unregisters when hidden.
     - Exposes `get_item_count()`, `get_standing_spot()`, `take_item_for_helper(max_n: int) -> int`.
   - Instantiate the 4 `ExtraStation` nodes under `Loop` (procedurally in `loop.gd` or in `loop.tscn`) and reposition ALL stations (`BakeryStation`, `TaameyaStation`, `CookingStation`, `TrashBin`, `ExtraStation`s) when `Game.stage_changed` fires using `StageLayouts.get_layout(stage_num)` (use safe fallback Stage 1 positions if `StageLayouts` class isn't ready yet, or `load("res://scripts/world/stage_layouts.gd")`).

3. **More Customer Types & Multi-Table / Multi-Item Orders**:
   - Extend `scripts/loop/loop_meshes.gd` and `scripts/loop/customer.gd` with distinct low-poly flat-shaded character builds matching `design/04-characters.png` and `plan.md`:
     - `"effendi"` (office worker — existing white shirt, red tie, dark trousers, glasses)
     - `"schoolkid"` (0.76x scale — cream shirt with red stripe, navy shorts, white socks, red school backpack, black cap)
     - `"grandmother"` (`الحاجة / أم`, 0.92x scale — wide dark robe, purple shawl, black tarha, gold glasses)
     - `"tuktuk_driver"` (teal/mustard striped shirt, dark cap, khaki trousers)
     - `"elderly_man"` (cream galabeya, brown vest, white hair/beard, beige taqiyah, tucked newspaper)
     - `"vip"` (Stage 9-10: charcoal suit, gold tie & lapel, sunglasses, pays 2.5x!)
   - Support dynamic `set_character_type(char_type: String)` on `Customer` (builds mesh variants once or swaps child visual root cleanly without per-frame allocation).
   - Support multi-item orders (`_ordered_item: String = "sandwich"`, or `"potato"`, `"egg"`, `"pickles"`, `"platter"` ONLY when that station is unlocked in Stage 4+!).
   - In Stage 1: Front customer 0 at start is `"effendi"` ordering `"sandwich"` (1..3); subsequent Stage 1 customers are `"effendi"` / `"schoolkid"` ordering `"sandwich"` ONLY so Stage 1 approved cycle is 100% preserved!
   - Bake order bubble textures once per `(item_kind, qty)` (qty 1..4, distinct food icon colors/shapes inside cream bubble + red badge with crisp Latin digits `x1..x4`, NO patience timer).
   - Extend `customer_manager.gd` to support **multiple tables** from `StageLayouts` (1 table / 3 stools in stages 1-3, 2 tables / 6 stools in stages 4-5, 3 tables / 9 stools in stages 6-10) and dynamic customer pool size (up to 6 pooled customers, hiding inactive ones in early stages).
   - When a customer is served & pays, call `Game.record_customer_served(_ordered_item, _pending_payment)` if the method exists, and use `Game.get_item_price(_ordered_item)` for payment!

4. **Helper Hooks & Guide Arrow Updates**:
   - Add the helper methods from `CONTRACT_full.md` (`take_bread_for_helper`, `take_taameya_for_helper`, `deposit_bread_from_helper`, `deposit_taameya_from_helper`, `take_sandwich_for_helper`, `serve_front_from_helper`, `collect_one_for_helper`, plus getters on `Loop`).
   - Update `guide_arrow.gd` so if front customer wants an unlocked extra item (`potato`, `egg`, `pickles`, `platter`) and player doesn't have it, guide arrow points to that extra station; otherwise preserves exact Stage 1 guide sequence (and points to affordable pads including the final transformation pad!).

5. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

6. Write concise status report to `D:\game\status\A4_loop_core.md`.
