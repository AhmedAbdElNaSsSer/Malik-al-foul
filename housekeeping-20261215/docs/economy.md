# Game Loop and Economy

## Core loop

1. `BakeryStation` produces bread at `Game.bakery_interval`; `TaameyaStation` produces taameya at `Game.taameya_interval`.
2. The player carries items on a back stack (`player.gd`, capacity `Game.carry_capacity`) and drops bread/taameya at the `CookingStation` (the cart). The cart assembles 1 bread + 1 taameya into a sandwich in `Game.assembly_time` and puts it on the output tray. Extra stations (`potato`, `egg`, `pickles`, `platter`) add side items once unlocked.
3. The player (or helpers) serve the front customer at the counter; served customers sit, eat and drop cash on the table; the player collects cash (`CashManager` -> `Game.add_cash_bn`).
4. Cash is spent on upgrades and on the stage pads. Completing a stage's final (transform) pad advances to the next stage.
5. From stage 7, prestige ("stars") starts a new generation. See below.

`Loop._physics_process` arbitrates interaction zones: every station registers a zone with `register_zone(zone_id, pos, radius)`, and the closest zone containing the player becomes active (`get_active_zone_id()`).

## Data file `data/economy.json`

| Key | Content |
| --- | --- |
| `starting_cash`, `sandwich_price`, `base_carry_capacity`, `base_player_speed`, `base_collect_radius`, `base_tool_power` | Starting values |
| `economy_tuning_placeholders` | `income_slope_a`, `milestones`, `prestige_star_divisor`, `prestige_star_coeff`, `prestige_star_bonus_per_star`, `stage_cost_scale[16]`, `stage_cost_growth_r[16]`, `stage_price_mult[16]`, `final_pad_station_gate_share` |
| `prestige_generations` | 6 entries with `generation`, `title`, `description` |
| `items` | `bread`, `taameya`, `sandwich`, `potato`, `egg`, `pickles`, `platter` with `label`, `value` |
| `bakery`, `assembly`, `taameya_fryer` | Production timing and buffer sizes |
| `stages` | 16 stage entries (see [Stages and world](stages-and-world.md)) |
| `upgrades` | 7 player tracks (`capacity`, `bakery_speed`, `production_speed`, `speed`, `collect_radius`, `more_customers`, `tool_power`) + 9 specialty upgrades that carry `price_bonus` |
| `sub_upgrades` | 319 one-time sub-upgrades, each with `parent_upgrade`, `base_cost`, `unlock_level`, optional `price_bonus`, `requires` |
| `stations` | 10 stations, each with `unlock_stage`, `max_level`, `axes` (`speed`, `capacity`, `quality`) |
| `helpers` | 23 helpers (13 roles + 10 `branch_manager_N`) |
| `conveyor_upgrades` | 6 per-machine conveyor purchases |
| `decor_sets` | `lights`, `plants`, `banners`, `lanterns` |
| `prestige_perks` | `start_helper`, `offline_cap`, `income_boost` |
| `pads` | 64 stage pad definitions keyed by pad id |

The full schema is also described in [economy_schema.md](economy_schema.md).

## BigNumber

`BigNumber` stores `mantissa: float` and `exponent: int`. Main API: `from_variant`, `add`, `sub`, `sub_clamped`, `mul`, `mul_float`, `div`, `pow_float`, `sqrt_bn`, `floor_bn`, `round5`, `cmp`/`gt`/`gte`/`lt`/`lte`/`eq`, `to_int`, `to_float`, `to_save_string` (e.g. `"1.25e18"`), `format()`.

`format()` prints plain integers below 1000, then suffixes `K`, `M`, `B`, `T`, then two-letter suffixes (`aa`, `ab`, ...), then scientific `eN`. `Game.format_number(value)` is the UI wrapper and always produces Latin digits.

`round5()`: below 1e6 rounds to the nearest multiple of 5 (minimum 5); at or above 1e6 rounds to 4 significant digits.

## Cost formula

```text
cost = round5(base_cost * stage_cost_scale[s] * early_mult * r^(n - 1))
s = max(1, max_stage_unlocked)
```

- `r` = `growth_override` if present, otherwise `max(cfg.growth, stage_cost_growth_r[s])`. Helpers use `max(1.4, stage_cost_growth_r[s])`.
- `early_mult` comes from optional `stage_1_2_mult` / `early_mult` (s <= 2) or `stage_1_mult` (s == 1); default 1.
- `use_stage_cost_scale: false` makes the scale 1 (used by `more_customers`).
- `n`: player tracks and station axes use `n = current_level`; specialty upgrades and helpers use `n = current_level + 1`; sub-upgrades and conveyor upgrades are one-time (`n = 1`).
- Functions: `upgrade_cost_bn`, `station_upgrade_cost_bn`, `helper_upgrade_cost_bn`, `sub_upgrade_cost_bn`, `conveyor_upgrade_cost_bn`, `decor_cash_cost_bn` (decor: `cash_cost * s * scale`).
- Stage pads use a fixed `cost` from their data (`pad_cost_bn`), not the formula.

Tuning arrays (`economy_tuning_placeholders`):

| Stage | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| cost_scale | 0.5 | 5.2 | 38 | 20.4 | 174 | 81 | 1775 | 5061 | 1547 | 29364 | 249594 | 2121549 | 18033166.5 | 153281915.2 | 1302896279.6 | 11074618376.8 |
| growth r | 1.45 | 1.45 | 1.5 | 1.55 | 1.6 | 1.65 | 1.7 | 1.7 | 1.75 | 1.75 | 1.75 | 1.75 | 1.75 | 1.75 | 1.75 | 1.75 |
| price_mult | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1.06 | 1.18 | 1.65 | 3.5 | 9.5 | 21 | 58 | 135 | 285 |

## Income formula

`get_item_price_bn(item_kind)`:

```text
price = base_value
      * sqrt(stage_price_mult[current_stage])
      * (1 + income_slope_a * (lvl - 1)) * milestone_mult(lvl)
      * other_quality_mult * manager_mult * specialty_mult
      * decor_mult * rush_mult * prestige_mult
```

- `lvl` = `quality` level of the station mapped by `_station_for_item(item_kind)`.
- `income_slope_a` = 0.05; milestones x2 at levels 10, 25 and 50 (cumulative).
- `other_quality_mult` = 1 + 0.04*(counter quality - 1), plus for sandwiches 0.06*(bakery quality - 1) + 0.06*(taameya quality - 1).
- `manager_mult` = 1 + 0.05*manager_bakery + 0.06*manager_cart + 0.06*cashier levels.
- `specialty_mult` = 1 + sum of specialty upgrade levels * `price_bonus` + `price_bonus` of completed sub-upgrades.
- `decor_mult` = 1 + sum of `bonus` of unlocked decor.
- Delivery payouts use `DELIVERY_PAYOUT_MULT = 1.35` on the item price (`delivery_station.gd`).

## Production stats

`_recalculate_stats()` derives intervals and capacities from player upgrades (`step` per level), station speed axes (x0.94 per level), helper levels (cook, fryer_chef, managers: x0.92 per level) and tool power. It is called after every purchase, load, reset, stage change and prestige.

## Rush hour, daily goals, offline earnings, branches

- Rush hour: every `RUSH_COOLDOWN_SEC` (180 s) `Game._process` starts a 25 s rush with multiplier 2.0; the daily goals drawer can trigger it manually.
- Daily goals: 3 per day (`serve_customers`, `earn_cash`, `serve_items`), rewards cash and `decor_tokens`, streak up to 7 (`claim_daily_goal`).
- Offline earnings: on load, if at least 60 s passed and any helper exists, `_calculate_offline_earnings_bn` pays `income_rate_k * price_mult * helper_factor * prestige_mult` per second, capped at 2 h (+1 h per `offline_cap` perk level). Shown by `offline_modal.gd`; claim with `claim_offline_earnings(doubled)`.
- Branch passive income: `_tick_branch_passive_income` runs once per second for stages 7..16 that are unlocked but not the current stage and have their `branch_manager_N`; collected with `collect_branch_passive_cash(stage)` from the branch map drawer.

## Prestige (generations) and stars

- `can_prestige()` is true when `max_stage_unlocked >= 7`.
- `get_prestige_reward()` = `max(0, floor(prestige_star_coeff * sqrt(lifetime_earnings / prestige_star_divisor)) - total_stars_earned)` with coeff 3.0 and divisor 5,000,000.
- `get_prestige_multiplier()` = `(1 + 0.10 * total_stars_earned) * (1 + 0.15 * income_boost level)`.
- `do_prestige()` increments `prestige_count`, adds the reward to `total_stars_earned` and `prestige_currency`, resets stage to 1, cash, pads, station levels, helpers, unlocked stations, conveyors, branch cash, sub-upgrades and non-specialty upgrades. It keeps stars, perks, lifetime earnings, decor and character customization. The `start_helper` perk starts the run with `shop_boy` level 1.
- The current generation is `prestige_count + 1` (max 6 titles in `prestige_generations`), shown in the branch map drawer (`branch_map_drawer.gd`).
- `Loop.clear_all_cooked_food_and_cash()` clears food and cash on prestige, reset and load.
