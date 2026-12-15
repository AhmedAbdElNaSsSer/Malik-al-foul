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
| `economy_tuning_placeholders` | `Dictionary` | Central drop-in tuning block for 50h+ / 6-generation / 16-stage balance. |
| `prestige_generations` | `Array<Dictionary>` | Metadata (generation index, Arabic title, description) for Prestige Generations 1..6. |
| `items` | `Dictionary` | Item IDs (`bread`, `taameya`, `sandwich`, `potato`, `egg`, `pickles`, `platter`) with Arabic labels and base values. |
| `bakery`, `assembly`, `taameya_fryer` | `Dictionary` | Base timings, min bounds, and buffer capacities for core production stations. |
| `stage` | `Dictionary` | Initial stage defaults (`number: 1`, `name: "عربية الفول"`). |
| `stages` | `Array<Dictionary>` | Ordered list of all 16 stages (Stages 1..10 original + Stages 11..16 Minya, Cairo, Alexandria). |
| `sub_upgrades` | `Dictionary` | Prerequisite sub-upgrades required before unlocking certain main upgrades. |
| `upgrades` | `Dictionary` | Player track upgrades and specialty menu upgrades, with optional `requires[]`, `use_stage_cost_scale`, and `growth_override`. |
| `stations` | `Dictionary` | 10 stations (5 core + 5 unlockable) with `speed`, `capacity`, and `quality` axes. |
| `helpers` | `Dictionary` | All helpers, managers, branch managers (Stages 7..16), plus 5 active roles (`cook`, `cleaner`, `tea_boy`, `fryer_chef`, `cashier`). |
| `decor_sets` | `Dictionary` | Per-stage decor purchases (`lights`, `plants`, `banners`, `lanterns`). |
| `prestige_perks` | `Dictionary` | Permanent star-shop perks (`start_helper`, `offline_cap`, `income_boost`). |
| `pads` | `Dictionary` | Top-level pad lookup synced with all `stages[].pads[]`. |

---

## 2. `economy_tuning_placeholders` Block

To fit final balance curves for a 50h+ progression across 6 prestige generations and 16 stages, drop fitted values directly into `economy_tuning_placeholders`:

```json
"economy_tuning_placeholders": {
  "_note": "PLACEHOLDER tuning numbers — drop in final fitted numbers here for 50h+ / 6 generations / 16 stages.",
  "income_slope_a": 0.25,
  "milestones": [
    { "level": 10, "mult": 2.0 },
    { "level": 25, "mult": 2.0 },
    { "level": 50, "mult": 2.0 }
  ],
  "prestige_star_divisor": 5000000,
  "prestige_star_coeff": 3.0,
  "prestige_star_bonus_per_star": 0.10,
  "stage_cost_scale": [1.0, 1.0, 1.8, ...],
  "stage_cost_growth_r": [1.35, 1.35, 1.4, ...],
  "stage_price_mult": [1.0, 1.5, 2.2, ...]
}
```

- `stage_cost_scale`, `stage_cost_growth_r`, and `stage_price_mult` each hold 16 entries (1-indexed at runtime via `stage_num - 1`).
- `Game` reads these arrays at startup in `_load_economy()`, falling back to per-stage `cost_scale`, `cost_growth_r`, and `price_mult` if an array is shorter than `stages.size()`.

---

## 3. Core Economy Formulas

All monetary computations use `BigNumber` (`mantissa: float`, `exponent: int`) so late-game values (`K`, `M`, `B`, `T`, `aa`..`zz`, `eN`) never overflow 64-bit integers.

### 3.1 Cost Formula

All upgrade, station, helper, sub-upgrade, and decor costs scale by **`s = max(1, max_stage_unlocked)`** (never `current_stage`, preventing stage-switching cost exploits):

```text
cost(n) = round5( base_cost * stage_cost_scale[s] * r^(n - 1) )
```

Where:
- `stage_cost_scale[s]` is `1.0` if the config sets `"use_stage_cost_scale": false` (e.g., `more_customers` keeps its exact `1:2:4:8` ladder `50 -> 100 -> 200 -> 400`).
- `r` is `growth_override` if specified (e.g. `2.0` on `more_customers`), otherwise `max(cfg_growth, stage_cost_growth_r[s])` (or `max(1.4, stage_cost_growth_r[s])` for helpers).
- `n` is the 1-based purchase index:
  - 1-based tracks (`upgrades` except specialty, `stations`): `n = current_level` (so first purchase at level 1 uses `r^0 = 1`).
  - 0-based tracks (specialty upgrades, `helpers`): `n = current_level + 1` (so first purchase at level 0 uses `r^0 = 1`).
  - One-time `sub_upgrades`: `n = 1` (`r^0 = 1`).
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
- `specialty_mult`, `decor_mult`, `rush_mult`, and `prestige_mult` apply multiplicatively.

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
| `"helper"` | `id`, optional `level` (default `1`) | `helper_level(id) >= level` |
| `"pad"` | `id` | `is_pad_completed(id)` |
| `"stage"` | `stage` or `level` | `max_stage_unlocked >= stage` |

- **Transform / Final Pads**: Every stage's 4th pad sets `"is_final_pad": true` and lists its stage's 3 earlier pads in `"requires"`.
- **Sub-Upgrades**: Defined under `"sub_upgrades"` with `parent_upgrade`, `base_cost`, `unlock_level`, `bonus_desc`, and `requires[]`. Main upgrades such as `tool_power`, `foul_oil`, `shakshuka_menu`, `ghee_foul_menu`, and `royal_menu` enforce their sub-upgrades in both `buy_upgrade()` and `get_cheapest_upgrade_id()`.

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
