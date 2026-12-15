You are Worker 1C for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY MODIFY THESE FILES:
- D:\game\scripts\player\player.gd
- D:\game\scripts\loop\loop.gd
- D:\game\scripts\loop\cooking_station.gd
- D:\game\scripts\loop\bakery_station.gd
- D:\game\scripts\loop\taameya_station.gd
- D:\game\scripts\loop\extra_station.gd
- D:\game\scripts\loop\delivery_station.gd
- D:\game\scripts\loop\cash_manager.gd
- D:\game\scripts\loop\customer.gd
- D:\game\scripts\loop\customer_manager.gd
- D:\game\scripts\loop\guide_arrow.gd

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

RULES:
- Latin (English) digits ONLY in all UI/Label3D text, even Arabic text. Never use "جنيه".
- Target 120 fps, never below 60: zero per-frame allocations in hot loops, pooled visuals only.
- Keep the approved gameplay cycle intact: bakery makes bread -> player takes bread & taameya -> bread drop-off & taameya deposit at cart -> player stands BEHIND cart to cook (until Cook helper is hired) -> output tray -> serve customer at counter -> customer walks to table, sits on free chair, eats, pays cash on table, walks off-street & despawns!

SHARED INTERFACE CONTRACT (implemented in parallel by Workers 1A & 1B):
- `Game` has:
  - `BigNumber` class (`res://scripts/core/big_number.gd`) and `Game.add_cash(val)` (accepts int or BigNumber), `Game.get_item_price_bn(kind)` & `Game.get_item_price(kind)`.
  - `Game.prestige_completed(generation: int, multiplier: float)` signal.
  - `Game.character_customized(char_id: String, skin_id: String, outfit_id: String, display_name: String)` signal + properties `player_character`, `player_skin`, `player_outfit`, `player_name`.
  - Helper stat getters on `Game` (check `has_method` safely): `get_cleaner_speed_mult() -> float`, `get_cleaner_tip_mult() -> float`, `get_patience_mult() -> float`, `get_cashier_serve_mult() -> float`, `helper_level(id: String) -> int`.
- `StageLayouts.get_layout(stage_num)` supports stages 1..16 and provides `"cook_spot"` (Vector3 behind cart) and expanded `"street_exit"`.

DETAILED TASKS:

1. D:\game\scripts\player\player.gd (Feature #10 Character Skins/Outfits/Characters + Feature #8 Prestige Wipe):
   - Connect to `Game.character_customized` and `Game.prestige_completed`.
   - On `prestige_completed`: call `clear_stack()` so ALL carried food items are wiped on prestige!
   - Implement procedural character appearance builder `apply_character_appearance(char_id: String, skin_id: String, outfit_id: String)` that rebuilds the baked flat-shaded low-poly meshes inside `_body`, `_arm_l`, `_arm_r`, `_leg_l`, `_leg_r` (replacing previous `BodyMesh`, `ArmLMesh`, etc., keeping `_tool_prop` and `_stack_anchor` intact!):
     - 4 Character archetypes (`char_id`):
       - `"moallem"` (default): classic Egyptian ful seller with galabeya, apron, thick dark mustache, white/striped taqiyah cap.
       - `"shab"`: younger slimmer build (scale 0.96), modern rolled-sleeve shirt/apron, styled short hair tuft, no mustache.
       - `"hagga"`: Egyptian female chef/owner with flowing dress/apron, patterned headscarf (`طرحة`) draping over head & shoulders, warm expressive eyes, no mustache.
       - `"usta"`: broad jolly master chef (scale 1.05), tall white pleated chef toque hat (`طاقية شيف`), full proud mustache, neckerchief.
     - 4 Skin tones (`skin_id`):
       - `"light"`: `#DFB08A` (nose `#C2906A`)
       - `"warm"` (default): `#B97E52` (nose `#A86E46`)
       - `"bronze"`: `#98613C` (nose `#7E4D2D`)
       - `"deep"`: `#6F4429` (nose `#58331D`)
     - 5 Outfits (`outfit_id`):
       - `"classic"` (default): cream galabeya `#EFE8D8`, navy apron `#2C4A6E`, dark navy pocket `#203754`
       - `"teal_cairo"`: warm sand `#EFE2C4`, Cairo teal apron `#2E7A74`, gold trim `#E0B23A`
       - `"royal_gold"`: deep emerald `#1F4F4C`, golden royal sash/apron `#E0B23A`, cream trim `#F4E8CC`
       - `"street_red"`: crisp white `#F2EFE6`, crimson apron `#B8402F`, dark red trim `#7E261A`
       - `"alex_blue"`: coastal white `#EEF4F7`, Mediterranean blue apron `#2B629B`, gold trim `#E0B23A`
   - Expose getters `get_current_character_id()`, `get_current_skin_id()`, `get_current_outfit_id()`.
   - In `_ready()`, read `Game.player_character`, `Game.player_skin`, `Game.player_outfit` (if present) and apply immediately so saved appearance loads cleanly!

2. D:\game\scripts\loop\cooking_station.gd (Feature #3 Behind-Cart Cooking + Feature #8 Prestige Wipe):
   - Add a dedicated **Cook Spot BEHIND the cart**:
     - `_cook_point: Marker3D` at local `Vector3(0.0, -0.12, -1.20)` (world `(-1.6, 0.0, -6.80)` — directly BEHIND the cart!).
     - `_cook_ring: MeshInstance3D` floor ring in warm copper/gold (`radius = 0.48`) at `_cook_point`, plus a subtle small floating chef/pan icon or ring accent so players immediately see the behind-cart cooking spot!
     - Register zone `"cart_cook"` in `update_zones()` with radius `cook_radius = 1.25`. Unregister in `_exit_tree()`.
   - **CRITICAL RULE (Feature #3)**:
     - Track `var _cook_helper_present: bool = false`.
     - Add methods:
       - `func get_cook_spot() -> Vector3`
       - `func set_cook_helper_present(present: bool) -> void`
       - `func is_cook_helper_present() -> bool`
       - `func is_player_behind_cart() -> bool`: checks if Player is within `cook_radius` (1.25m XZ) of `get_cook_spot()` AND strictly behind the cart center (`p.global_position.z < global_position.z - 0.45`)! (Note: do NOT rely solely on `is_zone_active("cart_cook")` if player could be slightly closer to another zone — checking `p.global_position.z < global_position.z - 0.45` and distance <= `cook_radius` guarantees standing in front/side NEVER cooks, while standing anywhere directly behind the cart ALWAYS cooks reliably!)
       - `func can_cook_now() -> bool`: returns `_cook_helper_present or is_player_behind_cart()`.
     - Update `is_assembling() -> bool`: returns `_bread_buffer > 0 and _taameya_buffer > 0 and _output_count < _get_max_tray() and can_cook_now()`!
     - Add `func has_ingredients_to_cook() -> bool`: returns `_bread_buffer > 0 and _taameya_buffer > 0 and _output_count < _get_max_tray()`.
     - In `_physics_process(delta)`: `_cook_timer` ONLY advances when `is_assembling()` is true! If nobody is behind the cart, `_cook_timer` does NOT advance and no sandwiches are produced!
     - Add `func clear_all_food() -> void`: sets `_bread_buffer = 0`, `_taameya_buffer = 0`, `_output_count = 0`, `_cook_timer = 0.0`, `_cook_helper_present = false`, refreshes all meshes!
   - Also keep `deposit_extra_item_from_conveyor(kind: String, n: int)` or conveyor-friendly support if needed (extra stations produce their own items, while conveyors link them to the cart).

3. D:\game\scripts\loop\bakery_station.gd, taameya_station.gd, extra_station.gd, delivery_station.gd, cash_manager.gd, loop.gd (Feature #8 Prestige Wipe + BigNumber Cash):
   - Add `clear_all_food()` to `bakery_station.gd` (sets `_bread_count = 0`, `_bake_timer = 0.0`, refreshes meshes), `extra_station.gd` (sets `_item_count = 0`, `_prod_timer = 0.0`, refreshes meshes), `delivery_station.gd` (sets `_packed_boxes = 0`, `_pack_timer = 0.0`, refreshes meshes).
   - Add `clear_all_cash()` to `cash_manager.gd` (resets `_active_count = 0`, `_mm.visible_instance_count = 0`).
   - Update `cash_manager.gd` so `_amounts` stores `Array` of `BigNumber` (or `Variant` supporting both `int` and `BigNumber`) so huge late-game payments (`1e15+`) on tables never overflow int32! Keep `spawn_cash(amount: Variant, world_pos: Vector3)` and `cash_collected` signal compatible.
   - Update `loop.gd`:
     - Connect to `Game.prestige_completed` -> call `clear_all_cooked_food_and_cash()`, which wipes `cooking_station.clear_all_food()`, `bakery_station.clear_all_food()`, every `extra_station.clear_all_food()`, `delivery_station.clear_all_food()`, `cash_manager.clear_all_cash()`, and `customer_manager.reset_for_prestige()`.
     - Also support stages 1..16 in `_apply_stage_layout(stage_num)`.
     - Update `delivery_station.gd` payout to work cleanly with `Game.get_item_price_bn` / `get_item_price`.

4. D:\game\scripts\loop\customer.gd & customer_manager.gd (Feature #2 Waiting Area + Patience Timer + Angry Leave Comment, Feature #6 Despawn, CTO Customer Cap):
   - **Customer Patience Timer (`customer.gd`)**:
     - Add `State.LEAVING_ANGRY` to `enum State`.
     - Add signal `signal left_angry(customer: Node3D, comment: String)`.
     - `const BASE_PATIENCE_SEC: float = 30.0` (multiplied by `Game.get_patience_mult()` when `tea_boy` is hired!).
     - `const ANGRY_COMMENTS: Array[String] = ["أنا ماشي!", "استنيت كتير!", "فين الأكل؟", "إيه التأخير ده!", "الأكل فين يا عم!", "مفيش وقت!"]`
     - Build a pooled, zero-allocation **Patience Bar** above each customer (placed slightly below `_bubble`, e.g., at `y = _bubble_base_y - 0.52`, billboarded):
       - Simple dark frame background + colored fill bar mesh/quad (using a `Node3D` pivot with a background `MeshInstance3D` and a foreground `MeshInstance3D` whose `scale.x` scales from `1.0` to `0.0` and `albedo_color` shifts smoothly Green `#38C858` -> Yellow `#E8B931` -> Red `#D63B2F` — ZERO per-frame allocations or texture baking!).
       - Visible whenever customer is in `State.WAITING_AT_COUNTER` (for ALL waiting customers in the waiting area, not just slot 0!) or `State.WAITING_FOR_STOOL`. Hidden during walking/eating/leaving.
     - Build a pooled **Angry Comment `Label3D`** (`_angry_label: Label3D`) as a child of the customer (billboarded, Cairo font `res://assets/fonts/Cairo-VariableFont_slnt,wght.ttf`, `text_direction = TextServer.DIRECTION_RTL`, `font_size = 44`, `pixel_size = 0.0055`, warm red/cream fill with dark ink outline, `visible = false` by default).
     - While in `WAITING_AT_COUNTER`: decrement `_patience_timer -= delta`. (Serving an item in `_apply_served_count` adds `+5.0`s clamped to `_max_patience`.)
     - When `_patience_timer <= 0.0`:
       - Pick a varied Egyptian Arabic comment from `ANGRY_COMMENTS` (cycling/randomized so consecutive angry customers say different phrases!).
       - Show `_angry_label` at `y = _bubble_base_y + 0.15`, full alpha, and start `_angry_comment_timer = 1.4` s (holds bright for ~0.9s while floating upward slowly, then fades out smoothly over the last ~0.5s to alpha 0 and hides!).
       - Set `_state = State.LEAVING_ANGRY`, hide order bubble & patience bar, emit `left_angry.emit(self, _last_angry_comment)`.
     - Expose methods:
       - `get_patience_ratio() -> float`
       - `get_patience_remaining() -> float`
       - `set_patience_remaining(sec: float) -> void` (for deterministic tests!)
       - `restore_patience(sec: float) -> void` (for `tea_boy` helper!)
       - `get_last_angry_comment() -> String`
       - `is_angry_comment_visible() -> bool`
     - Apply `Game.get_cleaner_speed_mult()` & `Game.get_cleaner_tip_mult()` and `Game.get_cashier_serve_mult()` to eat duration, payment, and serve interval!
     - Optimize `_bake_bubble_texture`: reduce baked image size from `192x224` to `128x148` (adjust `pixel_size = 0.0092`) so first-time cache bake is 2.3x faster with zero visible quality loss!
   - **Customer Walk-Away & Despawn (Feature #6)**:
     - In `State.WALKING_OUT` and `State.LEAVING_ANGRY`: walk along exit waypoints to the far off-street `street_exit` (faster walk speed `1.25x` when leaving angry). Over the final `1.2m` before the exit point, smoothly scale `_rig_root` down to `0.05` so they vanish seamlessly off-screen, then emit `exited_street.emit(self)`.
     - In `customer_manager.gd` `_on_customer_exited_street`: remove from `_active_customers`, `_counter_queue`, `_waiting_for_stool`, set `visible = false`, `set_physics_process(false)`, reset scale to normal when re-spawned.
     - Handle `c.left_angry` in `customer_manager.gd`: remove customer from `_counter_queue`, call `_refresh_counter_queue()`, send customer to `_street_exit` via `c.send_to_angry_exit([_street_exit])`, and emit `customer_left_angry.emit(c, comment)`.
   - **CTO Performance Cap on Visible Customers (`customer_manager.gd`)**:
     - Add `const MAX_VISIBLE_DESKTOP: int = 10` and `const MAX_VISIBLE_WEAK: int = 8`.
     - Detect weak device (`OS.get_processor_count() <= 4` or `OS.get_name() == "Android"` with low cores, plus `var weak_device_mode: bool = false` & `set_weak_device_mode(enabled: bool)` for testing).
     - `get_visible_customer_cap() -> int`: returns `MAX_VISIBLE_WEAK` (8) if weak device else `MAX_VISIBLE_DESKTOP` (10).
     - Clamp `_compute_target_pool_count()` to `get_visible_customer_cap()`! (Still allow `more_customers` upgrade to increase spawn rate AND concurrent count up to the cap!)
     - Add `get_waiting_customers() -> Array`, `boost_waiting_patience(amount_sec: float) -> bool`, `reset_for_prestige() -> void`.

5. D:\game\scripts\loop\guide_arrow.gd (CTO Throttle + Behind-Cart Cook Guidance):
   - **CTO Performance Fix**: Throttle `_update_target()` to run every `0.2` seconds (`const TARGET_UPDATE_INTERVAL := 0.2`, `var _target_accum := 0.0`), while smooth bobbing/spinning/lerp continues every frame!
   - Track `var _target_eval_count: int = 0` and expose `func get_target_eval_count() -> int: return _target_eval_count` (incremented inside `_update_target()`).
   - **Behind-Cart Cook Guidance**: When `_cooking.has_method("has_ingredients_to_cook")` is true AND `_cooking.call("has_ingredients_to_cook")` AND not `_cooking.call("is_cook_helper_present")` AND `output_count == 0`, point the guide arrow to `"cart_cook"` at `_cooking.call("get_cook_spot")` + `Vector3(0, 1.65, 0)` so new players immediately know to walk behind the cart to cook!

After editing, run:
`D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero parse/load errors! Summarize all changes concisely at the end.
