You are Worker A2 (`economy_pads`) for Phase A of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design_ref\plan.md` (especially sections 2.1, 2.2, 2.3, 2.4, 2.7, 2.8), `D:\game\design_ref\economy.py`, `D:\game\data\economy.json`, `D:\game\scripts\autoload\game.gd`, `D:\game\scripts\pads\unlock_pad.gd`, and `D:\game\scenes\pads\pads.tscn` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\data\`
- `D:\game\scripts\autoload\`
- `D:\game\scripts\pads\`
- `D:\game\scenes\pads\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Extend `D:\game\data\economy.json` to the full 10-stage economy curve from `plan.md` §2.7 & `economy.py`:
   - Preserve Stage 1 approved item values and starting stats:
     - `starting_cash: 0`, `sandwich_price: 15`, `base_carry_capacity: 10`, `base_player_speed: 4.2`, `base_collect_radius: 2.0`, `base_tool_power: 1.0`.
     - `items`: `bread` (value 3), `taameya` (value 5), `sandwich` (value 15), `potato` (value 25), `egg` (value 30), `pickles` (value 40), `platter` (value 110).
     - Preserve `bakery`, `assembly`, `taameya_fryer` base configs (`bakery.base_interval = 2.2`, `bakery.capacity = 6`, `bakery.initial_bread = 1`, `assembly.base_cook_time = 0.85`).
   - Add `"stages"` array (10 entries, stages 1..10) with:
     - `number` (1..10), `name` (Arabic from `CONTRACT_full.md`: `عربية الفول`, `الكشك`, `المحل الصغير`, `محل الحي`, `المطعم الشعبي`, `المطعم الكبير`, `فرع وسط البلد`, `فرع مصر الجديدة`, `فرع المعادي`, `السلسلة على النيل`)
     - `target_minutes` (15, 35, 70, 150, 240, 330, 420, 510, 600, 720)
     - `income_rate_k` (1.00, 1.10, 1.25, 1.45, 1.70, 2.00, 2.40, 2.90, 3.50, 4.20)
     - `growth_g` (1.35, 1.35, 1.40, 1.45, 1.50, 1.55, 1.60, 1.60, 1.65, 1.65)
     - `price_mult` (1.0, 1.5, 2.2, 3.3, 4.8, 7.0, 10.0, 14.5, 21.0, 30.0)
     - `player_levels` (`6 + s`), `station_levels` (`8 + s/2`)
     - `pads`: exact 4-pad ladder in `1 : 2 : 4 : 8` ratio per stage:
       - Stage 1: `upgrade_bakery_speed` (30, `upgrade_id: "bakery_speed"`, label `"فرن أسرع"`), `upgrade_capacity` (60, `upgrade_id: "capacity"`, label `"سعة أكبر"`), `upgrade_production_speed` (120, `upgrade_id: "production_speed"`, label `"تحضير أسرع"`), `stage_1_transform` (240, `is_transform: true`, `next_stage: 2`, label `"الكشك"`)
       - Stage 2: `unlock_shop_boy` (75, `helper_id: "shop_boy"`, label `"صبي المحل"`), `unlock_foul_oil` (150, `upgrade_id: "foul_oil"`, label `"زيت حار"`), `unlock_server` (300, `helper_id: "server"`, label `"عامل تقديم"`), `stage_2_transform` (600, `is_transform: true`, `next_stage: 3`, label `"المحل الصغير"`)
       - Stage 3: `unlock_conveyor` (175, `helper_id: "conveyor"`, label `"سير متحرك"`), `upgrade_bakery_s3` (350, `station_id: "bakery"`, `axis: "speed"`, label `"فرن العيش"`), `upgrade_counter_s3` (700, `station_id: "counter"`, `axis: "quality"`, label `"كاونتر أوسع"`), `stage_3_transform` (1400, `is_transform: true`, `next_stage: 4`, label `"محل الحي"`)
       - Stage 4: `unlock_potato` (435, `station_unlock: "potato"`, label `"قلاية بطاطس"`), `unlock_waiter` (870, `helper_id: "waiter"`, label `"جرسون"`), `unlock_egg` (1740, `station_unlock: "egg"`, label `"محطة بيض"`), `stage_4_transform` (3480, `is_transform: true`, `next_stage: 5`, label `"المطعم الشعبي"`)
       - Stage 5: `unlock_pickles` (815, `station_unlock: "pickles"`, label `"ركن المخلل"`), `unlock_manager_bakery` (1630, `helper_id: "manager_bakery"`, label `"معلم الفرن"`), `unlock_manager_cart` (3260, `helper_id: "manager_cart"`, label `"معلم القدرة"`), `stage_5_transform` (6520, `is_transform: true`, `next_stage: 6`, label `"المطعم الكبير"`)
       - Stage 6: `unlock_platter` (1320, `station_unlock: "platter"`, label `"أطباق عائلية"`), `unlock_delivery` (2640, `helper_id: "delivery_rider"`, label `"الدليفري"`), `unlock_manager_kitchen` (5280, `helper_id: "manager_kitchen"`, label `"معلم المطبخ"`), `stage_6_transform` (10560, `is_transform: true`, `next_stage: 7`, label `"فرع وسط البلد"`)
       - Stage 7: `unlock_branch_mgr_7` (2015, `helper_id: "branch_manager_7"`, label `"مدير وسط البلد"`), `unlock_shakshuka` (4030, `upgrade_id: "shakshuka_menu"`, label `"شكشوكة"`), `upgrade_branch_7` (8060, `station_id: "assembly"`, `axis: "quality"`, label `"توسعة الفرع"`), `stage_7_transform` (16120, `is_transform: true`, `next_stage: 8`, label `"فرع مصر الجديدة"`)
       - Stage 8: `unlock_branch_mgr_8` (2960, `helper_id: "branch_manager_8"`, label `"مدير مصر الجديدة"`), `unlock_ghee_foul` (5920, `upgrade_id: "ghee_foul_menu"`, label `"سمنة بلدي"`), `unlock_stuffed_taameya` (11840, `upgrade_id: "stuffed_taameya_menu"`, label `"طعمية محشية"`), `stage_8_transform` (23680, `is_transform: true`, `next_stage: 9`, label `"فرع المعادي"`)
       - Stage 9: `unlock_branch_mgr_9` (4200, `helper_id: "branch_manager_9"`, label `"مدير المعادي"`), `unlock_pastrami_foul` (8400, `upgrade_id: "pastrami_menu"`, label `"فول بالبسطرمة"`), `unlock_vip_lounge` (16800, `upgrade_id: "vip_lounge"`, label `"ركن كبار الزوار"`), `stage_9_transform` (33600, `is_transform: true`, `next_stage: 10`, label `"المقر على النيل"`)
       - Stage 10: `unlock_branch_mgr_10` (6050, `helper_id: "branch_manager_10"`, label `"مدير المقر"`), `unlock_royal_menu` (12100, `upgrade_id: "royal_menu"`, label `"القائمة الملكية"`), `unlock_nile_terrace` (24200, `upgrade_id: "nile_terrace"`, label `"تراس النيل"`), `stage_10_flagship` (48400, `upgrade_id: "flagship_crown"`, label `"افتتاح السلسلة"`)
   - Add `"upgrades"` (keep `capacity`, `bakery_speed`, `production_speed`, `speed`, plus `collect_radius`, `tool_power`, and specialty menu upgrades `foul_oil`, `shakshuka_menu`, `ghee_foul_menu`, `stuffed_taameya_menu`, `pastrami_menu`, `vip_lounge`, `royal_menu`, `nile_terrace`, `flagship_crown`).
   - Add `"stations"` config for 3 axes (`speed`, `capacity`, `quality`) across `bakery`, `taameya`, `assembly`, `counter`, `tables`, `potato`, `egg`, `pickles`, `platter`, `delivery` with Arabic names, base costs, and per-level effects (`-6%` time, `+1/+2` capacity, `+8%` price).
   - Add `"helpers"` config (`shop_boy`, `server`, `conveyor`, `waiter`, `delivery_rider`, `manager_bakery`, `manager_cart`, `manager_kitchen`, `branch_manager_7..10`) with Arabic names, base upgrade cost, max level, and role descriptions.
   - Add `"decor_sets"` (`lights`, `plants`, `banners`, `lanterns`) with Arabic names, cost (cash & decor_tokens), and bonus (`+2-3%` tip/income).
   - Add `"prestige_perks"` (`start_helper`, `offline_cap`, `income_boost`) with star costs and Arabic labels.
   - Keep `"pads"` flat lookup dictionary populated too (or merged from `stages[].pads` in `game.gd`) so `Game.pad_cost("upgrade_bakery_speed")` == `30` works identically!
   - NEVER use the word "جنيه" anywhere. Latin digits only.

2. Extend `D:\game\scripts\autoload\game.gd` to implement EVERY signal, property, and method listed in `D:\game\CONTRACT_full.md`:
   - Preserve 100% of existing Stage 1 behavior (starting cash 0, `bakery_interval` drops from `2.2` to `1.47` when `bakery_speed` goes `1 -> 2`!).
   - Stage progression: `current_stage`, `max_stage_unlocked`, `advance_stage()`, `switch_stage(stage_num)`, `debug_jump_to_stage(stage_num, give_cash = 0)`.
   - Station 3-axis upgrades: `station_level`, `station_upgrade_cost` (using stage `growth_g`), `buy_station_upgrade`, `get_station_visual_tier`.
   - Item prices: `get_item_price(item_kind)` factoring stage `price_mult`, station `quality` level, specialty menu upgrades, decor bonus, rush hour multiplier, and prestige multiplier. For Stage 1 at start, `get_item_price("sandwich") == 15` and `sandwich_price == 15`!
   - Helper unlocks & upgrades: `is_helper_unlocked`, `helper_level`, `helper_upgrade_cost`, `buy_helper_upgrade`.
   - Station unlocks: `is_station_unlocked(station_id)` (`bakery`, `taameya`, `assembly`, `counter`, `tables` unlocked from stage 1; `potato`, `egg`, `pickles`, `platter`, `delivery` unlocked via their pads OR automatically when jumping past their intro stage in `debug_jump_to_stage`).
   - Decor sets: `is_decor_unlocked`, `buy_decor`, `get_decor_bonus_mult`.
   - Daily goals (3 goals: serve 5 customers, earn 150 cash / buy 2 upgrades, serve 15 items — scale with stage), streak tracking, `record_customer_served`, `record_delivery_completed`, `claim_daily_goal`, `decor_tokens`.
   - Rush hour: `_process(delta)` tracks rush countdown (auto-triggers periodically every 180s or via `trigger_rush_hour(duration_sec)`), emits `rush_hour_changed(active, remaining, mult)`.
   - Offline earnings: saves `last_save_unix_time` in `save.json`; on `load_game()` calculates elapsed seconds (capped at 2h + 1h per `offline_cap` perk up to 4h), computes passive haul if any helper/manager is unlocked, stores `_pending_offline_cash` and emits `offline_earnings_ready(amount, elapsed_sec)`. Also add `debug_simulate_offline(seconds: int)` for testing.
   - Branch passive income (Stages 7-10): in `_process(delta)`, every 1.0s accumulate passive cash for each unlocked stage 7..10 that has a branch manager unlocked and is NOT the currently active stage; `get_branch_passive_cash(stage_num)` and `collect_branch_passive_cash(stage_num)`.
   - Prestige (Stage 7+): `can_prestige()`, `get_prestige_reward()`, `get_prestige_multiplier()` (`pow(1.35, prestige_count)`), `do_prestige()`, `buy_prestige_perk(perk_id)`.
   - `get_cheapest_upgrade_id()` returns the cheapest non-maxed player upgrade id (`capacity`, `bakery_speed`, `production_speed`, `speed`, `collect_radius`, `tool_power`).
   - Save/Load all state cleanly to `user://save.json`, backward compatible with old saves.

3. Create `D:\game\scripts\pads\pad_manager.gd`, attach it to `D:\game\scenes\pads\pads.tscn`, and update `D:\game\scripts\pads\unlock_pad.gd`:
   - `PadManager` spawns/manages the 4 `UnlockPad` instances for the active stage using `Game.get_stage_pads(Game.current_stage)` and positions from `StageLayouts.get_layout(stage_num)["pad_positions"]` (with safe fallback array `[(-3.3,0,1.2), (-0.4,0,2.2), (2.5,0,1.2), (-0.4,0,4.2)]` if `StageLayouts` is unavailable).
   - Listens to `Game.stage_changed` and rebuilds the stage's pads cleanly!
   - `UnlockPad.reconfigure(new_pad_id: String)` resets cost/paid/state/label/visuals cleanly.
   - When a transform pad completes, `UnlockPad._complete()` calls `Game.complete_pad(pad_id)` which automatically triggers `Game.advance_stage()` (so pads cleanly switch to the next stage!).
   - Keep `UnlockPad` generous (`interact_radius = 1.55`) and chip UI styled with Latin digits + coin icon + RTL Arabic label.

4. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\A2_economy_pads.md`.
