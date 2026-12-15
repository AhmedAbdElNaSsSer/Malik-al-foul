You are Worker 1A for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY CREATE OR MODIFY THESE FILES:
- D:\game\scripts\core\big_number.gd (NEW)
- D:\game\data\economy.json (MODIFY)
- D:\game\scripts\autoload\game.gd (MODIFY)
- D:\game\docs\economy_schema.md (NEW)
- D:\game\project.godot (MODIFY — ONLY directional shadow size 2048 -> 1024)

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

RULES:
- Latin (English) digits ONLY in all UI strings (0-9), even inside Arabic text. Never use Arabic-Indic digits. Never use the word "جنيه".
- Preserve backward compatibility with existing callers/signals in scripts/ui/, scripts/loop/, scripts/helpers/, scripts/pads/, scripts/world/, scripts/player/.

DETAILED TASKS:

1. project.godot:
   Change lines:
   - lights_and_shadows/directional_shadow/size=1024
   - lights_and_shadows/directional_shadow/size.mobile=1024

2. NEW FILE: D:\game\scripts\core\big_number.gd (`class_name BigNumber extends RefCounted`)
   - Stores `var mantissa: float = 0.0` (normalized so 1.0 <= abs(mantissa) < 10.0 when non-zero; 0.0 when zero) and `var exponent: int = 0`.
   - Static constructors:
     - `zero() -> BigNumber`
     - `from_int(val: int) -> BigNumber`
     - `from_float(val: float) -> BigNumber`
     - `from_string(s: String) -> BigNumber` (parses "0", "12345", "1.25e18", "3.4E+42", etc. safely)
     - `from_variant(v: Variant) -> BigNumber` (handles BigNumber, int, float, String)
   - Methods (immutable — return new normalized BigNumber, except `normalize()` which mutates & returns self):
     - `clone() -> BigNumber`
     - `add(other: BigNumber) -> BigNumber`
     - `sub(other: BigNumber) -> BigNumber`
     - `sub_clamped(other: BigNumber) -> BigNumber` (never below 0)
     - `mul(other: BigNumber) -> BigNumber`
     - `mul_float(f: float) -> BigNumber`
     - `div(other: BigNumber) -> BigNumber`
     - `pow_float(exp_val: float) -> BigNumber`
     - `sqrt_bn() -> BigNumber`
     - `floor_bn() -> BigNumber`
     - `round5() -> BigNumber` (for values < 1e6: round to nearest multiple of 5, minimum 5; for values >= 1e6: round cleanly to 4 significant digits)
     - `cmp(other: BigNumber) -> int` (-1, 0, 1)
     - `gt`, `gte`, `lt`, `lte`, `eq` -> bool
     - `is_zero() -> bool`, `is_positive() -> bool`
     - `static func max_bn(a: BigNumber, b: BigNumber) -> BigNumber`
     - `static func min_bn(a: BigNumber, b: BigNumber) -> BigNumber`
     - `to_int() -> int` (safe clamp to [-9223372036854775000, 9223372036854775000])
     - `to_float() -> float`
     - `to_save_string() -> String` ("0" or "%.10fe%d" / compact lossless scientific string)
     - `format() -> String`:
       - Latin digits only.
       - If abs < 1000: integer string (e.g. "0", "15", "995").
       - If abs >= 1000: suffixes:
         tier 1 (1e3) = "K"
         tier 2 (1e6) = "M"
         tier 3 (1e9) = "B"
         tier 4 (1e12) = "T"
         tier 5 (1e15) = "aa", tier 6 (1e18) = "ab", ..., tier 30 = "az", tier 31 = "ba", ..., up to "zz", then scientific "eN".
       - Display cleanly: e.g. 1.00K..9.99K -> "%.2f%s" (or strip trailing .00 / .0 nicely like 1.5K, 12.4K, 150K; make sure e.g. 1500 -> "1.5K", 1000000 -> "1M" or "1.0M", 1e15 -> "1.0aa" or "1aa", 1e18 -> "1.0ab" or "1ab"). Ensure K, M, B, T, aa, ab all appear distinctly!

3. MODIFY D:\game\data\economy.json:
   - Keep all existing Stage 1..10 base names, items, bakery, assembly, taameya_fryer, stations, decor_sets, prestige_perks intact!
   - Add ONE clearly marked top-level section `"economy_tuning_placeholders"` containing:
     - `"_note"`: "PLACEHOLDER tuning numbers — drop in final fitted numbers here for 50h+ / 6 generations / 16 stages."
     - `"income_slope_a": 0.25`
     - `"milestones"`: `[{"level": 10, "mult": 2.0}, {"level": 25, "mult": 2.0}, {"level": 50, "mult": 2.0}]`
     - `"prestige_star_divisor": 5000000`
     - `"prestige_star_coeff": 3.0`
     - `"prestige_star_bonus_per_star": 0.10`
     - `"stage_cost_scale"`: array of 16 floats (stage 1 = 1.0, stage 2 = 1.0 so early game stays close to current curve & more_customers 1:2:4:8 works cleanly, stage 3 = 1.8, stage 4 = 3.5, stage 5 = 7.5, stage 6 = 18.0, stage 7 = 45.0, stage 8 = 120.0, stage 9 = 350.0, stage 10 = 1100.0, stage 11 = 4000.0, stage 12 = 18000.0, stage 13 = 90000.0, stage 14 = 500000.0, stage 15 = 3500000.0, stage 16 = 30000000.0)
     - `"stage_cost_growth_r"`: array of 16 floats (1.35 .. 1.75)
     - `"stage_price_mult"`: array of 16 floats (1.0, 1.5, 2.2, 3.3, 4.8, 7.0, 10.0, 14.5, 21.0, 30.0, 48.0, 78.0, 130.0, 220.0, 380.0, 680.0)
   - Add `"prestige_generations"` array with 6 generations (1..6, Arabic titles, e.g. الجيل الأول: بداية الحارة .. الجيل السادس: إمبراطورية ملك الفول, bonus description).
   - Update `"stages"` array to have ALL 16 stages:
     - Stages 1..10: keep exact Arabic names, add per-stage fields `"city"`, `"cost_scale"`, `"cost_growth_r"`, `"price_mult"`, `"milestones"`, `"unlocks": [...]`, and on every stage's 4th pad (the `final_pad` / transform pad) add `"is_final_pad": true` and `"requires": [...]` (requiring the 3 earlier pads of that stage, e.g., `[{"type": "pad", "id": "upgrade_bakery_speed"}, {"type": "pad", "id": "upgrade_capacity"}, {"type": "pad", "id": "upgrade_production_speed"}]` for stage 1's `stage_1_transform`, and similarly for stages 2..16! Note: stage 10's 4th pad `stage_10_flagship` should keep `upgrade_id: "flagship_crown"`, AND also set `"is_transform": true, "next_stage": 11` so players can progress into stages 11..16!).
     - Stages 11..16 (placeholder entries for new cities Minya, Cairo, Alexandria, playable with layouts derived in StageLayouts):
       - Stage 11: `"فرع المنيا - الكورنيش"` (city: "المنيا")
       - Stage 12: `"مطعم المنيا الكبير"` (city: "المنيا")
       - Stage 13: `"فرع الزمالك - القاهرة"` (city: "القاهرة")
       - Stage 14: `"قصر الفول - القاهرة الجديدة"` (city: "القاهرة")
       - Stage 15: `"فرع محطة الرمل - الإسكندرية"` (city: "الإسكندرية")
       - Stage 16: `"إمبراطورية البحر - الإسكندرية"` (city: "الإسكندرية")
       Each with 4 pads (`1:2:4:8` ladder), `unlocks[]`, `cost_scale`, `cost_growth_r`, `price_mult`, `milestones`, and `final_pad` with `requires[]`.
   - Add `"sub_upgrades"` dictionary (Feature #9 — data-driven sub-upgrades required before main upgrades):
     - `"sub_copper_ladle"`: `{"label": "مغرفة نحاس", "parent_upgrade": "tool_power", "base_cost": 40, "unlock_level": 3, "bonus_desc": "تجهيز أدوات التحضير", "requires": []}`
     - `"sub_sharp_spatula"`: `{"label": "مقصوصة حامية", "parent_upgrade": "tool_power", "base_cost": 55, "unlock_level": 3, "bonus_desc": "سرعة تقليب الطعمية", "requires": [{"type": "sub_upgrade", "id": "sub_copper_ladle"}]}`
     - `"sub_tahini_mix"`: `{"label": "خلطة طحينة بلدي", "parent_upgrade": "foul_oil", "base_cost": 70, "unlock_level": 2, "bonus_desc": "أساس طبق الفول", "requires": []}`
     - `"sub_lemon_cumin"`: `{"label": "دقة كمون وليمون", "parent_upgrade": "foul_oil", "base_cost": 95, "unlock_level": 2, "bonus_desc": "نكهة حارة أصلية", "requires": []}`
     - `"sub_spiced_tomato"`: `{"label": "صلصة طماطم طازة", "parent_upgrade": "shakshuka_menu", "base_cost": 1800, "unlock_level": 7, "bonus_desc": "تجهيز الشكشوكة", "requires": []}`
     - `"sub_baladi_ghee"`: `{"label": "سمنة فلاحي أصلي", "parent_upgrade": "ghee_foul_menu", "base_cost": 2600, "unlock_level": 8, "bonus_desc": "تجهيز الفول بالسمنة", "requires": []}`
     - `"sub_royal_spices"`: `{"label": "بهارات القصر", "parent_upgrade": "royal_menu", "base_cost": 5500, "unlock_level": 10, "bonus_desc": "تجهيز القائمة الملكية", "requires": []}`
     - And add `"requires"` arrays to those main upgrades in `"upgrades"`:
       - `tool_power`: `"requires": [{"type": "sub_upgrade", "id": "sub_copper_ladle"}, {"type": "sub_upgrade", "id": "sub_sharp_spatula"}]`
       - `foul_oil`: `"requires": [{"type": "sub_upgrade", "id": "sub_tahini_mix"}, {"type": "sub_upgrade", "id": "sub_lemon_cumin"}]`
       - `shakshuka_menu`: `"requires": [{"type": "sub_upgrade", "id": "sub_spiced_tomato"}]`
       - `ghee_foul_menu`: `"requires": [{"type": "sub_upgrade", "id": "sub_baladi_ghee"}]`
       - `royal_menu`: `"requires": [{"type": "sub_upgrade", "id": "sub_royal_spices"}]`
     - IMPORTANT: Keep `capacity`, `bakery_speed`, `production_speed`, `speed`, `collect_radius`, `more_customers` with `"requires": []` so early-game and `more_customers` work smoothly! Also on `more_customers` set `"use_stage_cost_scale": false` and `"growth_override": 2.0` so its 1:2:4:8 ladder (50 -> 100 -> 200 -> 400) stays exact!
   - Add 5 NEW helper roles to `"helpers"`:
     - `"cook"`: `{"label": "طباخ", "intro_stage": 1, "unlock_level": 1, "base_cost": 110, "max_level": 5, "role": "يقف خلف العربية ويحضر الساندوتشات تلقائياً"}`
     - `"cleaner"`: `{"label": "عامل نظافة", "intro_stage": 2, "unlock_level": 2, "base_cost": 160, "max_level": 5, "role": "ينظف الترابيزات ويسرّع الأكل ويزيد البقشيش"}`
     - `"tea_boy"`: `{"label": "قهوجي", "intro_stage": 3, "unlock_level": 3, "base_cost": 280, "max_level": 5, "role": "يقدم شاي للزباين في الانتظار ويزيد صبرهم"}`
     - `"fryer_chef"`: `{"label": "معلم الطعمية", "intro_stage": 4, "unlock_level": 4, "base_cost": 620, "max_level": 5, "role": "يساعد في الطاسة والمحطات الجانبية ويغذي التحضير"}`
     - `"cashier"`: `{"label": "كاشير", "intro_stage": 5, "unlock_level": 5, "base_cost": 1150, "max_level": 5, "role": "يسرّع الحساب عند الكاونتر ويزيد دخل الطلبات"}`
   - Keep `"pads"` top-level map synced with all 16 stages' pads (Game also registers every pad from `stages[]` into `_pads_cfg`).

4. MODIFY D:\game\scripts\autoload\game.gd:
   Implement ALL of these cleanly:
   - Use `BigNumber` (`const BigNumberScript := preload("res://scripts/core/big_number.gd")`) for:
     - `var cash_bn: BigNumber = BigNumber.zero()` (keep `var cash: int = 0` synced via `_sync_cash_int()` so legacy readers still work!)
     - `var lifetime_earnings_bn: BigNumber = BigNumber.zero()`
     - `var total_stars_earned: int = 0`
     - `add_cash(amount: Variant)` & `add_cash_bn(amount: BigNumber)` -> adds to `cash_bn` AND `lifetime_earnings_bn`, syncs `cash`, emits `cash_changed(cash)`, updates daily goal.
     - `try_spend(amount: Variant) -> bool` & `try_spend_bn(amount: BigNumber) -> bool` -> compares with `cash_bn.gte(amt_bn)`, subtracts, syncs `cash`, emits `cash_changed(cash)`.
     - `static func format_number(value: Variant) -> String` -> delegates to `BigNumber.from_variant(value).format()`.
   - **CTO BUG FIX 1 (`maxi` -> `mini`)**:
     In `is_station_upgrade_maxed(station_id: String, axis: String) -> bool`:
     `var stage_cap: int = int(get_stage_config(max_stage_unlocked).get("station_levels", 13))`
     `var max_lvl: int = mini(int(st_cfg.get("max_level", 13)), stage_cap)`
     `return station_level(station_id, axis) >= max_lvl`
   - **CTO BUG FIX 2 (`switch_stage` cost exploit)**:
     ALL cost formulas (`upgrade_cost_bn`, `station_upgrade_cost_bn`, `helper_upgrade_cost_bn`, `sub_upgrade_cost_bn`, `buy_decor`) scale using `max_stage_unlocked` (HIGHEST stage reached), NEVER `current_stage`!
   - **EXACT DATA-DRIVEN FORMULAS**:
     - Cost: `round5(base * stage_cost_scale[s] * r^(n - 1))` using `BigNumber`:
       - `s = maxi(1, max_stage_unlocked)`
       - `stage_cost_scale[s]` from `get_stage_cost_scale(s)` (respecting `"use_stage_cost_scale": false` on `more_customers`)
       - `r` from `maxf(cfg_growth, get_stage_cost_growth_r(s))` (or `growth_override` if specified, e.g. `more_customers` = 2.0)
       - `n` = 1-based purchase index (for 1-based upgrades/stations: `lvl`; for 0-based helpers/specialty: `lvl + 1`, so first purchase is `r^0 = 1`)
       - Returns `BigNumber` via `*_cost_bn()`, and `*_cost()` returns `*_cost_bn().to_int()`.
     - Income (`get_item_price_bn(item_kind: String) -> BigNumber` and `get_item_price(item_kind: String) -> int`):
       - Formula: `base * sqrt(price_mult) * (1 + a * (lvl - 1))` with milestone multipliers (`x2` at levels 10, 25, 50 from `economy.json` `milestones`)!
       - `price_mult` = `get_stage_price_mult(current_stage)`.
       - `a` = `_income_slope_a` (from `economy_tuning_placeholders.income_slope_a`, default `0.25`).
       - `lvl` = relevant station quality level (for sandwich, `station_level("assembly", "quality")`, plus additive bonuses for `bakery:quality`, `taameya:quality`, `counter:quality`, `manager_bakery`, `manager_cart`, `cashier`, specialty upgrades, decor, rush, and prestige multiplier!).
       - Check that upgrading `bakery:quality`, `taameya:quality`, `assembly:quality`, `counter:quality`, `manager_bakery`, `manager_cart`, `cashier`, specialty upgrades, and decor each strictly increase `get_item_price("sandwich")`!
       - Apply milestone multiplier `get_milestone_multiplier(lvl)` (`x2` at lvl >= 10, `x2` at lvl >= 25, `x2` at lvl >= 50, i.e., `x2`, `x4`, `x8`!).
     - Stars & Prestige:
       - `get_prestige_reward() -> int`:
         Compute `ratio = lifetime_earnings_bn.div(BigNumber.from_float(_prestige_star_divisor))` (divisor = `5e6`).
         Compute `earned_total = int(floor(_prestige_star_coeff * ratio.sqrt_bn().to_float()))` (coeff = `3.0`).
         Return `maxi(0, earned_total - total_stars_earned)`.
       - `get_prestige_multiplier() -> float`:
         `var star_mult: float = 1.0 + _prestige_star_bonus * float(total_stars_earned)` (1 + 0.10 per star)
         `var perk_lvl: int = prestige_perk_level("income_boost")`
         `return star_mult * (1.0 + 0.15 * float(perk_lvl))`
       - `can_prestige() -> bool`: `return max_stage_unlocked >= 7` (or `get_prestige_reward() > 0 and max_stage_unlocked >= 7`? Wait: keep `max_stage_unlocked >= 7` so UI/tests can trigger prestige at Stage 7+, and if `lifetime_earnings_bn >= 5e6` it grants stars per exact formula!).
       - `do_prestige() -> bool`:
         - Awards `reward = get_prestige_reward()` to `total_stars_earned` and `prestige_currency`.
         - Increments `prestige_count`.
         - Wipes `cash_bn = BigNumber.zero()`, `cash = 0`, `_pending_offline_cash_bn = BigNumber.zero()`, `_pending_offline_cash = 0`, `_branch_passive_cash.clear()`, `_completed_pads.clear()`, `_pad_paid.clear()`, `_station_levels.clear()`, `_helper_levels.clear()`, `_unlocked_stations.clear()`, `_completed_sub_upgrades.clear()`, resets `_upgrade_levels` to 1 (0 for specialty).
         - Keeps `prestige_count`, `prestige_currency`, `total_stars_earned`, `_prestige_perks`, `lifetime_earnings_bn`, and character customization (`player_name`, `player_character`, `player_skin`, `player_outfit`)!
         - Applies `start_helper` perk if owned.
         - Recalculates stats, emits `prestige_completed(prestige_count, get_prestige_multiplier())`, `cash_changed(0)`, `stage_changed(1, _stage_name, true)`.
         - Immediately calls `save_game()`.
   - **CTO BUG FIX 3 (Data-driven `requires[]` for pads and upgrades/sub-upgrades)**:
     - Implement `are_requirements_met(reqs: Array) -> bool` supporting types: `"sub_upgrade"`, `"upgrade"`, `"station"` (with `"axis"`), `"helper"`, `"pad"`, `"stage"`.
     - Implement `get_missing_requirements(reqs: Array) -> Array[String]` and `get_missing_requirements_text(reqs: Array) -> String` (clean Arabic labels!).
     - Implement `is_sub_upgrade_completed`, `sub_upgrade_cost_bn`, `sub_upgrade_cost`, `is_sub_upgrade_unlocked`, `buy_sub_upgrade`, `get_sub_upgrades_for`.
     - Update `is_upgrade_requirements_met(id)` & `get_upgrade_missing_text(id)`. Enforce in `buy_upgrade(id)` AND `get_cheapest_upgrade_id()`!
     - Update `is_pad_soft_gate_met(id)` & `get_pad_requirement_text(id)` to check `requires[]` (and legacy `requirement`).
     - Note: When `complete_pad(id)` runs for a pad with `upgrade_id`, still apply it safely; also check `is_pad_soft_gate_met(id)` in `unlock_pad.gd`.
   - **CTO PERFORMANCE FIX (Dirty Save)**:
     - `const SAVE_FLUSH_INTERVAL_SEC := 6.0`
     - `var _save_dirty: bool = false`, `var _save_accum: float = 0.0`, `var _save_write_count: int = 0`
     - `func mark_dirty() -> void`: sets `_save_dirty = true`.
     - `func is_save_dirty() -> bool`: returns `_save_dirty`.
     - `func get_save_write_count() -> int`: returns `_save_write_count`.
     - In `_process(delta)`: if `_save_dirty`: `_save_accum += delta`; if `_save_accum >= SAVE_FLUSH_INTERVAL_SEC`: `save_game()`.
     - In `_notification(what)`: on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST`, `NOTIFICATION_PREDELETE`: `flush_save_if_dirty()`.
     - In `buy_upgrade`, `buy_station_upgrade`, `buy_helper_upgrade`, `buy_decor`, `buy_sub_upgrade`, `complete_pad`, `claim_daily_goal`, `collect_branch_passive_cash`, `set_player_*`: call `mark_dirty()` instead of `save_game()`!
     - Keep `save_game()` writing synchronously immediately when called directly (and resetting `_save_dirty = false`, `_save_accum = 0.0`, incrementing `_save_write_count += 1`).
   - **Save Version 2 & Migration**:
     - `save_game()` writes `"save_version": 2`, `"cash": cash_bn.to_save_string()`, `"lifetime_earnings": lifetime_earnings_bn.to_save_string()`, `"total_stars_earned": total_stars_earned`, `"completed_sub_upgrades": _completed_sub_upgrades`, `"pad_paid"` with BigNumber save strings, `"branch_passive_cash"` with BigNumber save strings, `"character": {"name": player_name, "character": player_character, "skin": player_skin, "outfit": player_outfit}`, plus all existing fields.
     - `load_game()` checks `var ver := int(data.get("save_version", 1))`. If `ver < 2`, migrates v1 int `"cash"`, int `"pad_paid"`, int `"branch_passive_cash"`, sets `lifetime_earnings_bn = cash_bn.clone()`, `total_stars_earned = prestige_currency`, and calls `save_game()` (or `mark_dirty()`) so migration upgrades the file to version 2!
     - Also `reset_save()` clears `cash_bn`, `lifetime_earnings_bn`, `total_stars_earned`, `_completed_sub_upgrades`, `_save_dirty`, and resets character defaults.
   - **New Helper Stats in `_recalculate_stats()`**:
     - `cook` helper: speeds up `assembly_time` by `pow(0.92, float(helper_level("cook")))`!
     - `cleaner` helper: exposes `get_cleaner_speed_mult() -> float` (`pow(0.92, helper_level("cleaner"))`) and `get_cleaner_tip_mult() -> float` (`1.0 + 0.05 * helper_level("cleaner")`).
     - `tea_boy` helper: exposes `get_patience_mult() -> float` (`1.0 + 0.20 * helper_level("tea_boy")`).
     - `fryer_chef` helper: speeds up `taameya_interval` by `pow(0.92, float(helper_level("fryer_chef")))`.
     - `cashier` helper: exposes `get_cashier_serve_mult() -> float` (`pow(0.92, helper_level("cashier"))`) and adds `+0.06 * helper_level("cashier")` to item price bonus!
   - **Character Customization API**:
     - `player_name = "المعلم"`, `player_character = "moallem"`, `player_skin = "warm"`, `player_outfit = "classic"`.
     - Signal `character_customized(char_id: String, skin_id: String, outfit_id: String, display_name: String)`.
     - Setters `set_player_name`, `set_player_character`, `set_player_skin`, `set_player_outfit` validate, update, call `mark_dirty()`, emit `character_customized`.
     - `get_character_presets()`, `get_skin_presets()`, `get_outfit_presets()` returning structured arrays with id, Arabic label, and preview colors.
   - **16-Stage Support**:
     - `get_max_stage_count() -> int`: returns `maxi(10, _stages_cfg.size())` (16).
     - Replace hardcoded `10` stage clamps in `advance_stage`, `debug_jump_to_stage`, `buy_decor`, `complete_pad`, `load_game` with `get_max_stage_count()`!

5. NEW FILE: D:\game\docs\economy_schema.md (English):
   - Document the complete `data/economy.json` schema, the `economy_tuning_placeholders` block (how to drop in final fitted numbers for 50h+ play time), all 3 formulas (Cost, Income with x2 milestones at 10/25/50, Prestige Stars & multiplier), the `requires[]` system (for pads, upgrades, and sub-upgrades), the 16 stages (1-10 existing + 11-16 Minya, Cairo, Alexandria derived playable layouts), the 6 prestige generations, and Save Version 2 BigNumber format + migration rules.

After editing, run:
`D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero parse/load errors in your files! Summarize all changes concisely at the end.
