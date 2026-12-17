# Economy & Save Schema (`data/economy.json` & `user://save.json`)

This document describes the data-driven economy configuration in `data/economy.json`, its runtime evaluation in `scripts/autoload/game.gd` using `BigNumber` (`scripts/core/big_number.gd`), and the Save Version 2 schema.

---

## 1. `data/economy.json` Top-Level Schema

| Key | Type | Purpose |
| --- | --- | --- |
| `starting_cash` | `int` / `String` | Initial cash on a brand-new save (`0`). |
| `sandwich_price` | `int` | Legacy fallback sandwich base price (`15`). |
| `base_carry_capacity` | `int` | Base player stack carry capacity (`10`). |
| `base_player_speed` | `float` | Base player movement speed (`4.2`). |
| `base_collect_radius` | `float` | Base cash pickup radius (`2.0`). |
| `base_tool_power` | `float` | Base tool speed factor (`1.0`). |
| `ground_pad_clusters` | `Array<String>` | Cluster IDs placed as in-world ground upgrade pads (`["bakery", "taameya", "cart"]`). |
| `upgrade_pads` | `Array<Dictionary>` | Catalog of all ~398 upgrade/station/sub-upgrade/conveyor/helper/decor entries grouped by `cluster`. |
| `economy_tuning_placeholders` | `Dictionary` | Central drop-in tuning block for 50h+ / 6-generation / 16-stage balance. |
| `prestige_generations` | `Array<Dictionary>` | Metadata (generation index, Arabic title, description) for Prestige Generations 1..6. |
| `items` | `Dictionary` | Item IDs (`bread`, `taameya`, `sandwich`, `potato`, `egg`, `pickles`, `platter`) with Arabic labels and base values. |
| `bakery`, `assembly`, `taameya_fryer` | `Dictionary` | Base timings, min bounds, and buffer capacities for core production stations. |
| `stage` | `Dictionary` | Initial stage defaults (`number: 1`, `name: "عربية الفول"`). |
| `stages` | `Array<Dictionary>` | Ordered list of all 16 stages (Stages 1..10 original + Stages 11..16 Minya, Cairo, Alexandria). |
| `sub_upgrades` | `Dictionary` | Prerequisite sub-upgrades required before unlocking certain main upgrades. |
| `upgrades` | `Dictionary` | Player track upgrades and specialty menu upgrades, with optional `requires[]`, `use_stage_cost_scale`, and `growth_override`. |
| `stations` | `Dictionary` | 10 stations (5 core + 5 unlockable) with `speed`, `capacity`, and `quality` axes. |
| `conveyor_upgrades` | `Dictionary` | Per-machine one-time conveyor belt hardware upgrades (`conveyor_bakery`, `conveyor_taameya`, `conveyor_potato`, `conveyor_egg`, `conveyor_pickles`, `conveyor_platter`) with `machine_id`, Arabic `label`/`description`, `unlock_level`, `base_cost`, optional `early_mult`, and `requires[]`. |
| `helpers` | `Dictionary` | All helpers, managers, branch managers (Stages 7..16), plus 5 active roles (`cook`, `cleaner`, `tea_boy`, `fryer_chef`, `cashier`). |
| `decor_sets` | `Dictionary` | Per-stage decor purchases (`lights`, `plants`, `banners`, `lanterns`). |
| `prestige_perks` | `Dictionary` | Permanent star-shop perks (`start_helper`, `offline_cap`, `income_boost`). |
| `pads` | `Dictionary` | Top-level pad lookup synced with all `stages[].pads[]`. |

---

## 2. `economy_tuning_placeholders` Block

`data/economy.json` stores the fitted balance curves inside `economy_tuning_placeholders` (also read from `economy_tuning` if present) for a **50h+ / 6-generation / 16-stage** progression:

```json
"economy_tuning_placeholders": {
  "_note": "Fitted balance for >=50h across 6 generations / 16 stages, <5m to the first helper, <=20m longest gap.",
  "income_slope_a": 0.05,
  "milestones": [
    { "level": 10, "mult": 2.0 },
    { "level": 25, "mult": 2.0 },
    { "level": 50, "mult": 2.0 }
  ],
  "prestige_star_divisor": 5000000,
  "prestige_star_coeff": 3.0,
  "prestige_star_bonus_per_star": 0.1,
  "final_pad_station_gate_share": 0.6,
  "stage_cost_scale": [
    0.5, 5.2, 38.0, 20.4, 174.0, 81.0, 1775.0, 5061.0, 1547.0, 29364.0,
    249594.0, 2121549.0, 18033166.5, 153281915.2, 1302896279.6, 11074618376.8
  ],
  "stage_cost_growth_r": [
    1.45, 1.45, 1.50, 1.55, 1.60, 1.65, 1.70, 1.70,
    1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75
  ],
  "stage_price_mult": [
    1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.06,
    1.18, 1.65, 3.5, 9.5, 21.0, 58.0, 135.0, 285.0
  ]
}
```

- `stage_cost_scale`, `stage_cost_growth_r`, and `stage_price_mult` each hold 16 entries (1-indexed at runtime via `stage_num - 1`).
- Stages 1..10 `stage_cost_scale` and Stages 1..16 `stage_cost_growth_r` follow the fitted balance curve; Stages 11..16 `stage_cost_scale` grow geometrically (`x8.5` per stage starting from Stage 10 `29364.0`).
- `final_pad_station_gate_share` (`0.6`) sets the required ratio of bought station upgrade levels for every stage's final transform pad.
- Station `max_level` is `13` (`is_station_upgrade_maxed` enforces `mini(station_max_level, stage_cap)`, with per-stage `station_levels` `[6, 7, 8, 9, 10, 11, 11, 12, 12, 13, 13, 13, 13, 13, 13, 13]`).
- `Game` reads these arrays at startup in `_load_economy()`, falling back to per-stage `cost_scale`, `cost_growth_r`, and `price_mult` if an array is shorter than `stages.size()`.

---

## 3. Core Economy Formulas

All monetary computations use `BigNumber` (`mantissa: float`, `exponent: int`) so late-game values (`K`, `M`, `B`, `T`, `aa`..`zz`, `eN`) never overflow 64-bit integers.

### 3.1 Cost Formula

All upgrade, station, helper, sub-upgrade, and decor costs scale by **`s = max(1, max_stage_unlocked)`** (never `current_stage`, preventing stage-switching cost exploits):

```text
cost(n) = round5( base_cost * stage_cost_scale[s] * early_mult * r^(n - 1) )
```

Where:
- `stage_cost_scale[s]` is `1.0` if the config sets `"use_stage_cost_scale": false` (e.g., `more_customers` keeps its exact `1:2:4:8` ladder `50 -> 100 -> 200 -> 400`).
- `early_mult` is an optional per-item multiplier (`"stage_1_2_mult"`, `"early_mult"` for `s <= 2`, or `"stage_1_mult"` for `s == 1`; defaults to `1.0`).
- `r` is `growth_override` if specified (e.g. `2.0` on `more_customers`), otherwise `max(cfg_growth, stage_cost_growth_r[s])` (or `max(1.4, stage_cost_growth_r[s])` for helpers).
- `n` is the 1-based purchase index:
  - 1-based tracks (`upgrades` except specialty, `stations`): `n = current_level` (so first purchase at level 1 uses `r^0 = 1`).
  - 0-based tracks (specialty upgrades, `helpers`): `n = current_level + 1` (so first purchase at level 0 uses `r^0 = 1`).
  - One-time `sub_upgrades` and `conveyor_upgrades`: `n = 1` (`r^0 = 1`).
- `round5(x)`:
  - For `x < 1e6`: rounds to the nearest multiple of `5` (minimum `5`).
  - For `x >= 1e6`: rounds cleanly to 4 significant digits.

### 3.2 Income Formula (`get_item_price_bn` / `get_item_price`)

```text
item_price = base_value
           * sqrt(stage_price_mult[current_stage])
           * (1 + income_slope_a * (lvl - 1))
           * milestone_mult(lvl)
           * other_quality_mult
           * manager_mult
           * specialty_mult
           * decor_mult
           * rush_mult
           * prestige_mult
```

Where:
- `lvl` is the `quality` level of the station associated with `item_kind` (`assembly` for `sandwich`, `bakery` for `bread`, `taameya` for `taameya`, etc.).
- `milestone_mult(lvl)` multiplies by every entry in `milestones` where `lvl >= milestone.level` (`x2` at 10, `x4` at 25, `x8` at 50).
- `other_quality_mult` adds `0.04 * (counter:quality - 1)` plus (for `sandwich`) `0.06 * (bakery:quality - 1) + 0.06 * (taameya:quality - 1)`.
- `manager_mult` adds `0.05 * manager_bakery + 0.06 * manager_cart + 0.06 * cashier`.
- `specialty_mult`, `decor_mult`, `rush_mult`, and `prestige_mult` apply multiplicatively (`specialty_mult` includes both specialty `upgrades` and completed `sub_upgrades` that specify `"price_bonus"`).

### 3.3 Prestige Stars & Multiplier

Unlocked at `max_stage_unlocked >= 7`:

```text
earned_total = floor( prestige_star_coeff * sqrt(lifetime_earnings_bn / prestige_star_divisor) )
pending_stars = max(0, earned_total - total_stars_earned)
prestige_multiplier = (1 + prestige_star_bonus_per_star * total_stars_earned)
                    * (1 + 0.15 * prestige_perk_level("income_boost"))
```

- Spending `prestige_currency` in the star shop does **not** reduce `total_stars_earned`, preserving the permanent star bonus across generations.
- `do_prestige()` resets run state (`cash_bn`, stage to 1, stations, pads, helpers, sub-upgrades, non-specialty upgrades) while keeping `prestige_count`, `prestige_currency`, `total_stars_earned`, `prestige_perks`, `lifetime_earnings_bn`, and character customization.

---

## 4. Data-Driven `requires[]` System

Pads, main upgrades, and sub-upgrades all support a uniform `requires` array evaluated by `Game.are_requirements_met(reqs)`:

| `type` | Required Fields | Condition Checked |
| --- | --- | --- |
| `"sub_upgrade"` | `id` | `is_sub_upgrade_completed(id)` |
| `"upgrade"` | `id`, optional `level` (default `1`) | `upgrade_level(id) >= level` |
| `"station"` | `id`, optional `axis` (default `"speed"`), optional `level` (default `1`) | `station_level(id, axis) >= level` |
| `"station_unlocked"` | `id` | `is_station_unlocked(id)` |
| `"helper"` | `id`, optional `level` (default `1`) | `helper_level(id) >= level` |
| `"pad"` | `id` | `is_pad_completed(id)` |
| `"stage"` | `stage` or `level` | `max_stage_unlocked >= stage` |
| `"station_upgrades_share"` | `stage` (default `current_stage`), `share` (default `0.6`) | `bought_station_levels / total_stage_station_levels >= share` |

- **Transform / Final Pads**: Every stage's 4th pad sets `"is_final_pad": true` and lists both its stage's 3 earlier `"pad"` entries AND `{"type": "station_upgrades_share", "stage": N, "share": 0.6}` in `"requires"`. When below 60%, `get_missing_requirements()` outputs `"ترقيات المحطات X% / 60%"` with Latin digits.
- **Sub-Upgrades**: Defined under `"sub_upgrades"` with `parent_upgrade`, `base_cost`, `unlock_level`, optional `price_bonus`, `bonus_desc`, and `requires[]`. Main upgrades such as `tool_power`, `foul_oil`, `shakshuka_menu`, `ghee_foul_menu`, and `royal_menu` enforce their prerequisite sub-upgrades in both `buy_upgrade()` and `get_cheapest_upgrade_id()`. Additional stage-unlocked minor sub-upgrades bridge affordability gaps between major pads and station upgrades across Stages 2..16.
- **Per-Machine Conveyor Upgrades vs. `conveyor` Helper**:
  - At Stage 1 (new game), **no conveyor belts exist or render** behind any machine; all transport is manual (player or carrier helpers).
  - Each production machine (`bakery`, `taameya`, `potato`, `egg`, `pickles`, `platter`) has its own one-time purchase under `"conveyor_upgrades"` (`conveyor_bakery` and `conveyor_taameya` at `unlock_level: 3`, `conveyor_potato` and `conveyor_egg` at `unlock_level: 4`, `conveyor_pickles` at `unlock_level: 5`, `conveyor_platter` at `unlock_level: 6`), shown in the **Stations** tab of `UpgradesDrawer`.
  - Buying a machine's conveyor upgrade immediately reveals that machine's belt spur + rear trunk link to the cooking cart (zero world rebuild) and begins transporting its output automatically.
  - The existing `"conveyor"` helper (`سير متحرك`, unlocked via the Stage 3 `unlock_conveyor` pad or Helpers tab, `Lv 1..5`) acts as the **Conveyor Drive / Speed Boost** across all installed machine belts, shortening spawn intervals (`2.2s -> 1.60s..0.45s`) and belt travel time (`1.5s -> 1.10s..0.55s`) without spawning unpurchased machine belts.
  - `"unlocked_conveyors"` is stored as an additive field in Save Version 2 (old saves default to `{}` with all other progress preserved) and is wiped on Prestige (`do_prestige()`) and New Game (`reset_save()`).

---

## 5. The 16 Stages

| Stage | Name | City | Transform / Final Pad |
| --- | --- | --- | --- |
| 1 | عربية الفول | الحارة | `stage_1_transform` -> 2 |
| 2 | الكشك | الحارة | `stage_2_transform` -> 3 |
| 3 | المحل الصغير | الحي | `stage_3_transform` -> 4 |
| 4 | محل الحي | الحي | `stage_4_transform` -> 5 |
| 5 | المطعم الشعبي | الحي | `stage_5_transform` -> 6 |
| 6 | المطعم الكبير | القاهرة | `stage_6_transform` -> 7 |
| 7 | فرع وسط البلد | القاهرة | `stage_7_transform` -> 8 |
| 8 | فرع مصر الجديدة | القاهرة | `stage_8_transform` -> 9 |
| 9 | فرع المعادي | القاهرة | `stage_9_transform` -> 10 |
| 10 | السلسلة على النيل | القاهرة | `stage_10_flagship` -> 11 |
| 11 | فرع المنيا - الكورنيش | المنيا | `stage_11_transform` -> 12 |
| 12 | مطعم المنيا الكبير | المنيا | `stage_12_transform` -> 13 |
| 13 | فرع الزمالك - القاهرة | القاهرة | `stage_13_transform` -> 14 |
| 14 | قصر الفول - القاهرة الجديدة | القاهرة | `stage_14_transform` -> 15 |
| 15 | فرع محطة الرمل - الإسكندرية | الإسكندرية | `stage_15_transform` -> 16 |
| 16 | إمبراطورية البحر - الإسكندرية | الإسكندرية | `stage_16_empire` |

Stages 11..16 use derived layouts in `StageLayouts` and include `branch_manager_11`..`branch_manager_16` for passive branch income.

---

## 6. Prestige Generations (1..6)

1. **الجيل الأول: بداية الحارة**
2. **الجيل الثاني: معلم الحي**
3. **الجيل الثالث: اسم وسط البلد**
4. **الجيل الرابع: فروع المحافظات**
5. **الجيل الخامس: علامة قومية**
6. **الجيل السادس: إمبراطورية ملك الفول**

---

## 7. Save Version 2 (`user://save.json`) & Migration

### Version 2 Format

- `"save_version": 2`
- `"cash"`: `BigNumber.to_save_string()` (e.g., `"0"`, `"1.25e18"`)
- `"lifetime_earnings"`: `BigNumber.to_save_string()`
- `"total_stars_earned"`: `int`
- `"completed_sub_upgrades"`: `Dictionary<String, bool>`
- `"unlocked_conveyors"`: `Dictionary<String, bool>` (additive; absent in older v2 saves -> treated as `{}`)
- `"pad_paid"`: `Dictionary<String, String>` (`BigNumber.to_save_string()`)
- `"branch_passive_cash"`: `Dictionary<String, String>` (`BigNumber.to_save_string()`)
- `"character"`: `{"name": String, "character": String, "skin": String, "outfit": String}`
- Plus `current_stage`, `max_stage_unlocked`, `upgrade_levels`, `station_levels`, `helper_levels`, `unlocked_stations`, `unlocked_decor`, `decor_tokens`, `prestige_count`, `prestige_currency`, `prestige_perks`, `completed_pads`, `daily_goals`, `daily_streak`, `last_daily_day`, `last_goals_day`, `last_save_unix_time`.

### Dirty-Save Batching

- Gameplay mutations call `Game.mark_dirty()` instead of writing `user://save.json` synchronously on every tap.
- `_process(delta)` flushes dirty state every `6.0` seconds (`SAVE_FLUSH_INTERVAL_SEC`).
- `_notification` flushes immediately on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST`, and `NOTIFICATION_PREDELETE`.
- `save_game()` can still be called directly for immediate synchronous writes (e.g. `do_prestige()`, `claim_offline_earnings()`, v1->v2 migration).

### V1 -> V2 Migration Rules

When `load_game()` reads a file where `save_version < 2` (or missing):
1. `cash`, `pad_paid`, and `branch_passive_cash` integers are parsed via `BigNumber.from_variant(...)`.
2. `lifetime_earnings_bn` is initialized from `cash_bn.clone()` if absent.
3. `total_stars_earned` is initialized from `prestige_currency` if absent.
4. `completed_sub_upgrades` defaults to `{}` and `character` defaults to `("المعلم", "moallem", "warm", "classic")`.
5. `save_game()` is called immediately to upgrade the on-disk save file to `save_version: 2`.

---

## 8. Headless Economy Simulation (`tests/economy_sim.gd`)

Measured with `godot --headless --path . --script tests/economy_sim.gd` across 6 prestige generations (`Gen 1 -> Stage 8`, `Gen 2 -> Stage 10`, `Gen 3 -> Stage 12`, `Gen 4 -> Stage 14`, `Gen 5 -> Stage 15`, `Gen 6 -> Stage 16`):

- **Time to first helper (`cook`, Stage 1)**: `1.55 min` (`< 5.0 min` target)
- **Longest affordability gap**: `18.24 min` (`<= 20.0 min` target)
- **Total active play time (6 prestige generations / 16 stages)**: `53.03 hours` (`>= 50.0 hours` target)
  - Gen 1 (Stage 8): `6.09 h` (17 stars)
  - Gen 2 (Stage 10): `8.59 h` (94 stars)
  - Gen 3 (Stage 12): `9.78 h` (370 stars)
  - Gen 4 (Stage 14): `11.72 h` (1,330 stars)
  - Gen 5 (Stage 15): `8.15 h` (2,991 stars)
  - Gen 6 (Stage 16): `8.70 h` (6,111 stars)
