# ملك الفول — Full Game Interface Contract (`CONTRACT_full.md`)

Engine: Godot 4.8 (GDScript), Android Mobile Renderer, Portrait 1080×1920 (`540x960` desktop test override).
Project root: `D:\game`.
References: `design_ref/plan.md`, `design_ref/economy.py`, `design/specs.md`, `design/01-art-direction.png`, `02-gameplay-stage1.png`, `04-characters.png`, `05-hud.png`, `status/fix2.md`.

## Non-Negotiable Rules
1. **Preserve Stage 1 Approved Cycle**: Bakery auto-bakes `"bread"`, Taameya fryer gives `"taameya"`, player carries mixed back stack, drops bread at Bread Drop-off, puts taameya at Assembly, Cart assembles `"sandwich"` onto Output Tray, player serves waiting customer at Counter, customer walks to table stool, sits & eats, drops cash on table, stands, frees stool, leaves, next customer comes. Trash bin discards carried items. Guide arrow points to next step. Upgrade pads work. Save/load works.
2. **Art Direction**: Low-poly, FLAT shading (`LowPolyBuilder` / `LoopMeshes`), matte roughness `0.85–0.95`, copper/steel roughness `0.5` metalness `0.3`, warm Cairo palette (`design/specs.md` §4), NO outlines, NO bloom/glow, NO camera shake.
3. **UI Rules**: Latin digits ONLY (`0-9`) via `Inter` font. Arabic labels shaped RTL (`TEXT_DIRECTION_RTL`, `language = "ar"`) via `Lalezar` (titles) and `Cairo` (labels). Coin icon next to all numbers; NEVER write "جنيه".
4. **Performance**: Target 120 fps, >= 60 fps on S23 Ultra. Share materials (`mat_matte`, `mat_metal`, `mat_glass`), batch static stage meshes into 3 `ArrayMesh`es per stage, use `MultiMeshInstance3D` for stacks/cash/conveyor items, pool characters/FX/labels, zero per-frame allocations in hot loops, strictly ONE `DirectionalLight3D` with shadows (NO extra real-time lights per stage).
5. **Do NOT**: run `adb`, install on phone, run `npm`, delete user files, or `git push`.

---

## Stage List (1..10)
| # | Stage Name (Arabic) | Theme | Camera Dist | Key New Content |
|---|---|---|---|---|
| 1 | عربية الفول | Popular alley, ful cart | 24.0 | Bakery, Taameya, Cart Assembly, 1 Table (3 stools), Trash, 4 Pads (final transforms to 2) |
| 2 | الكشك | Wooden kiosk with awning | 24.5 | Shop Boy helper, Server helper, Foul Oil quality, Schoolkid & Grandmother customers |
| 3 | المحل الصغير | Tiled shopfront, indoor counter | 25.5 | Conveyor Belt (Bakery->Cart), Bread Oven tier up, Tuk-Tuk driver customer |
| 4 | محل الحي | Neighbourhood shop + 2 sidewalk tables | 26.5 | Waiter helper, 2 Tables (6 stools), Potato Fryer (`potato`), Egg Station (`egg`), Elderly Man |
| 5 | المطعم الشعبي | Indoor tiled hall, ceiling fans, tin/bright sign | 27.5 | Station Managers (`معلم`), Pickles Station (`pickles`), Mixed Sandwich tier |
| 6 | المطعم الكبير | Big restaurant, 2nd-floor mezzanine balcony, 3 tables | 28.5 | Family Platter Counter (`platter`), Delivery Point + Delivery Rider, 3 Tables (9 stools) |
| 7 | فرع وسط البلد | Downtown Cairo classic stone/arched facades | 28.5 | Branch Map + Prestige unlocked, Branch Manager, Shakshuka specialty |
| 8 | فرع مصر الجديدة | Heliopolis wide colonnade & palm boulevard | 29.0 | Cross-branch upgrades, Decor sets showcase, Baladi Ghee Foul & Stuffed Taameya |
| 9 | فرع المعادي | Maadi leafy modern café pergola | 29.0 | VIP Customers (`vip`, 2.5x payout), Pastrami Foul premium tier |
| 10 | السلسلة على النيل | Nile Corniche Flagship HQ, blue Nile river backdrop | 29.5 | Grand Finale flagship, all stations & helpers, chain showcase |

---

## Coordinate & Radius Standard (Task 0 Fix)
Every interactive station registers its standing zone(s) with `Loop.register_zone(zone_id: String, pos: Vector3, radius: float)` (updated when stages rebuild).
Once per `_physics_process`, `Loop` computes the SINGLE closest registered zone whose XZ distance to the player is `<= radius`:
- `Loop.get_active_zone_id() -> String` (returns `""` if none in range, otherwise the single closest `zone_id`).
- Stations ONLY interact with the player when `loop.is_zone_active(my_zone_id)` is `true`!

### Stage 1 Non-Overlapping Generous Standing Zones
- `bakery`: standing spot `(-5.15, 0.0, -3.85)`, radius `1.40` (also side zone `bakery_side` at `(-5.20, 0.0, -5.50)` radius `1.35`, both owned by Bakery)
- `bread_dropoff`: standing spot `(-2.70, 0.0, -3.85)`, radius `1.30`
- `cart_assembly`: standing spot `(-1.65, 0.0, -3.85)`, radius `1.30`
- `output_tray`: standing spot `(-0.68, 0.0, -3.85)`, radius `1.25`
- `counter_serve`: standing spot `(0.45, 0.0, -3.55)`, radius `1.35` (front customer stands at `(0.40, 0.0, -4.25)`)
- `taameya_fryer`: standing spot `(2.00, 0.0, -3.85)`, radius `1.30` (side zone `taameya_side` at `(1.85, 0.0, -5.20)` radius `1.30`)
- `trash_bin`: standing spot `(-5.40, 0.0, -1.00)`, radius `1.30`

Notice: Every radius is `1.25–1.40m` (front & side approachable, forgiving off-center), and because `Loop` picks the single closest zone globally, adjacent stations NEVER give or take the wrong item (e.g., serving at `(0.45, -3.55)` NEVER picks up taameya from `(2.00, -3.85)` or sandwiches from `(-0.68, -3.85)`).

Extra stations in Stages 4–10 (placed in open floor lanes with `>= 2.2m` spacing and radius `1.30m`):
- `potato_fryer` (Stage 4+): left-mid station, e.g. `(-5.6, 0.12, -2.5)` -> standing `(-4.4, 0.0, -2.5)`
- `egg_station` (Stage 4+): far-left or right-back depending on stage layout (defined per stage in `StageLayouts`)
- `pickles_station` (Stage 5+): positioned per `StageLayouts`
- `platter_counter` (Stage 6+): positioned per `StageLayouts`
- `delivery_point` (Stage 6+): right-front street edge, e.g. `(6.2, 0.0, 1.2)`

---

## Autoload `Game` (`res://scripts/autoload/game.gd`) Contract

### Signals
- `cash_changed(total: int)`
- `stack_changed(kind: String, count: int, capacity: int)`
- `order_changed(remaining: int)`
- `upgrade_changed(id: String, level: int)`
- `station_upgraded(station_id: String, axis: String, level: int)`
- `pad_completed(id: String)`
- `stage_changed(stage_number: int, stage_name: String, is_transformation: bool)`
- `helper_unlocked(helper_id: String, level: int)`
- `decor_unlocked(stage_num: int, decor_id: String)`
- `rush_hour_changed(active: bool, remaining_sec: float, multiplier: float)`
- `daily_goals_updated()`
- `offline_earnings_ready(amount: int, elapsed_sec: int)`
- `prestige_completed(generation: int, multiplier: float)`

### Core Properties (preserved for backward compatibility)
- `cash: int`
- `carry_capacity: int` (starts 10)
- `player_speed: float` (starts 4.2)
- `collect_radius: float` (starts 2.0)
- `tool_power: float` (starts 1.0)
- `bread_value: int` (3), `taameya_value: int` (5), `sandwich_price: int` (15 in Stage 1, scales with stage/quality/prestige/rush)
- `bakery_interval: float`, `bakery_capacity: int`, `bakery_initial_bread: int`
- `assembly_time: float`, `assembly_max_bread: int`, `assembly_max_taameya: int`, `assembly_max_tray: int`
- `taameya_interval: float`
- `current_stage: int` (1..10)
- `max_stage_unlocked: int` (1..10)
- `decor_tokens: int`
- `prestige_count: int`
- `prestige_currency: int`

### Core Methods
- `add_cash(amount: int)` / `try_spend(amount: int) -> bool`
- `get_stage_number() -> int` / `get_stage_name() -> String` / `get_stage_config(stage_num: int) -> Dictionary`
- `advance_stage() -> void` (increments stage up to 10, emits `stage_changed(..., true)`)
- `switch_stage(stage_num: int) -> void` (for Branch Map stages 1..max_stage_unlocked, emits `stage_changed(..., false)`)
- `debug_jump_to_stage(stage_num: int, give_cash: int = 0) -> void` (TEST ONLY — unlocks & switches immediately)
- `get_stage_pads(stage_num: int) -> Array` (returns the 4 pad configs in 1:2:4:8 ladder for that stage)
- `pad_cost(id: String) -> int`, `complete_pad(id: String)`, `is_pad_completed(id: String) -> bool`, `get_pad_label(id: String) -> String`, `get_pad_paid(id: String) -> int`, `set_pad_paid(id: String, paid: int)`, `is_pad_soft_gate_met(id: String) -> bool`, `get_pad_requirement_text(id: String) -> String`
- `upgrade_level(id: String) -> int`, `upgrade_cost(id: String) -> int`, `is_upgrade_maxed(id: String) -> bool`, `buy_upgrade(id: String) -> bool`, `get_cheapest_upgrade_id() -> String`
- `station_level(station_id: String, axis: String) -> int`, `station_upgrade_cost(station_id: String, axis: String) -> int`, `buy_station_upgrade(station_id: String, axis: String) -> bool`, `get_station_visual_tier(station_id: String) -> int`
- `get_item_price(item_kind: String) -> int` (includes stage tier, quality axis, decor tip bonus, rush hour multiplier, prestige multiplier)
- `is_station_unlocked(station_id: String) -> bool`
- `is_helper_unlocked(helper_id: String) -> bool`, `helper_level(helper_id: String) -> int`, `buy_helper_upgrade(helper_id: String) -> bool`
- `is_decor_unlocked(stage_num: int, decor_id: String) -> bool`, `buy_decor(stage_num: int, decor_id: String) -> bool`, `get_decor_bonus_mult() -> float`
- `record_customer_served(item_kind: String, cash_earned: int)`, `record_delivery_completed()`
- `get_daily_goals() -> Array`, `claim_daily_goal(idx: int) -> bool`, `get_daily_streak() -> int`
- `trigger_rush_hour(duration_sec: float = 25.0)`, `is_rush_hour_active() -> bool`, `get_rush_multiplier() -> float`
- `claim_offline_earnings(doubled: bool = false) -> int`
- `can_prestige() -> bool`, `get_prestige_reward() -> int`, `get_prestige_multiplier() -> float`, `do_prestige() -> bool`, `buy_prestige_perk(perk_id: String) -> bool`
- `get_branch_passive_cash(stage_num: int) -> int`, `collect_branch_passive_cash(stage_num: int) -> int`
- `save_game()`, `load_game()`, `reset_save()`
- `static format_number(value: int) -> String` (Latin digits with commas, or compact `1.2K` / `1.5M` for >= 1,000,000 if needed; always Latin digits!)

---

## Scene Tree (`res://scenes/main.tscn`)
- `Main` (`scripts/main.gd`)
  - `World` (`scenes/world/stage1_world.tscn` -> `scripts/world/stage1_world.gd` multi-stage builder)
  - `CameraRig` (`scripts/world/camera_rig.gd`) -> `Camera3D`
  - `Player` (`scenes/player/player.tscn` -> `scripts/player/player.gd`)
  - `Loop` (`scenes/loop/loop.tscn` -> `scripts/loop/loop.gd`)
  - `Helpers` (`scenes/helpers/helpers.tscn` -> `scripts/helpers/helper_manager.gd`) *(added in Phase B)*
  - `Pads` (`scenes/pads/pads.tscn` -> `scripts/pads/pad_manager.gd`)
  - `UI` (`scenes/ui/hud.tscn` -> `scripts/ui/hud.gd`)

---

## Player (`scripts/player/player.gd`) Contract
Supported item kinds in ordered mixed back stack:
- `"bread"`, `"taameya"`, `"sandwich"`, `"potato"`, `"egg"`, `"pickles"`, `"platter"`
Methods:
- `get_stack_count(kind: String = "") -> int`
- `add_to_stack(kind: String, n: int, allow_overflow: bool = false) -> int`
- `remove_from_stack(kind: String, n: int) -> int`
- `clear_stack() -> int`
- `get_carry_kind() -> String`
- `get_carry_capacity() -> int`
- `is_over_capacity() -> bool`
- `reset_for_stage(spawn_pos: Vector3) -> void`

---

## Loop (`scripts/loop/loop.gd`) Contract
Group: `"loop"`.
Signals: `cash_collected(amount: int, world_pos: Vector3)`.
Zone Arbitration API:
- `register_zone(zone_id: String, pos: Vector3, radius: float)`
- `unregister_zone(zone_id: String)`
- `get_active_zone_id() -> String`
- `is_zone_active(zone_id: String) -> bool`
- `is_any_zone_active(zone_ids: Array[String]) -> bool`
Helper Interaction API (for Phase B helpers & conveyors):
- `get_bakery() -> Node`, `get_taameya() -> Node`, `get_cooking() -> Node`, `get_customer_manager() -> Node`, `get_cash_manager() -> Node`, `get_extra_station(kind: String) -> Node`, `get_delivery_station() -> Node`
- Each station exposes safe helper methods:
  - `BakeryStation.take_bread_for_helper(max_n: int) -> int`
  - `TaameyaStation.take_taameya_for_helper(max_n: int) -> int`
  - `CookingStation.deposit_bread_from_helper(n: int) -> int`
  - `CookingStation.deposit_taameya_from_helper(n: int) -> int`
  - `CookingStation.take_sandwich_for_helper(max_n: int) -> int`
  - `ExtraStation.take_item_for_helper(max_n: int) -> int`
  - `CustomerManager.serve_front_from_helper(item_kind: String) -> bool`
  - `CashManager.collect_one_for_helper(max_pos_out: Array = []) -> int`

---

## Phase Ownership Matrix
Workers MUST ONLY edit files in their assigned ownership and MUST write a concise status report to `D:\game\status\<worker_id>.md`.

### Phase A
- **A1 (`world`)**: `scripts/world/**`, `scenes/world/**`
- **A2 (`economy_pads`)**: `data/**`, `scripts/autoload/**`, `scripts/pads/**`, `scenes/pads/**`
- **A3 (`player`)**: `scripts/player/**`, `scenes/player/**`
- **A4 (`loop_core`)**: `scripts/loop/**`, `scenes/loop/**`

### Phase B
- **B1 (`world_5_7`)**: `scripts/world/**`, `scenes/world/**`
- **B2 (`helpers_ai`)**: `scripts/helpers/**`, `scenes/helpers/**`
- **B3 (`loop_delivery`)**: `scripts/loop/**`, `scenes/loop/**`
- **B4 (`hud_core`)**: `scripts/ui/**`, `scenes/ui/**`

### Phase C
- **C1 (`world_8_10`)**: `scripts/world/**`, `scenes/world/**`
- **C2 (`progression_ui`)**: `scripts/ui/**`, `scenes/ui/**`
- **C3 (`loop_polish`)**: `scripts/loop/**`, `scripts/helpers/**`
- **Orchestrator**: `scenes/main.tscn`, `scripts/main.gd`, `logs/flowtest.gd`, integration fixes, headless checks, screenshots, APK export, `status/full_game.md`.
