# Stations, Pads, requires[] Gating, Sub-Upgrades and Hold-to-Buy

## Stations

`stations` in `data/economy.json`: `bakery`, `taameya`, `assembly`, `counter`, `tables` (core, always unlocked: `CORE_STATIONS`), plus `potato` (stage 4), `egg` (stage 4), `pickles` (stage 5), `platter` (stage 6), `delivery` (stage 6). Each has three axes `speed`, `capacity`, `quality`. Levels are stored under `"<station>:<axis>"` (`_station_axis_key`).

- `buy_station_upgrade(station_id, axis)` checks station unlock and the stage cap: `min(station.max_level, stage.station_levels)`.
- `get_station_visual_tier(station_id)` = `clamp(1 + floor(total axis upgrades / 3), 1, 3)`; the world shows tier overlays accordingly.
- Extra stations are unlocked by pads with `station_unlock` (e.g. `unlock_potato`).
- Gameplay scripts: `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd` (assembly cart: bread drop-off, assembly spot, output tray, cook spot behind the cart), `extra_station.gd`, `delivery_station.gd`.

## Stage pads

Each stage lists 4 pads in `stages[i].pads`; their definitions also live in the top-level `pads` dictionary. `pad_manager.gd` keeps a pool of 4 `UnlockPad` instances and reconfigures them (`reconfigure(pid)`) on `stage_changed`, `game_loaded`, `game_reset` and `prestige_completed`, placing them at `layout.pad_positions`.

Pad fields: `id`, `cost`, `label`, and one effect:

| Field | Effect in `Game.complete_pad(id)` |
| --- | --- |
| `upgrade_id` | Applies one level of that upgrade |
| `helper_id` | Raises that helper by one level (at least 1) and emits `helper_unlocked` |
| `station_id` + `axis` | Applies one station axis level |
| `station_unlock` | Unlocks that station |
| `is_transform` + `next_stage` | Calls `advance_stage()` |
| `is_final_pad` | Marks the stage's final pad (carries `requires`) |

Payment: while the player stands on a stage pad (Area3D overlap or distance <= `interact_radius`), `unlock_pad.gd` pays in batches every `PAY_BATCH_INTERVAL` (0.10 s), each batch a fraction `batch_dt / pay_duration` of the total, and stores partial payment with `set_pad_paid_bn` so progress survives saving. The chip UI refreshes at `UI_REFRESH_INTERVAL` (0.12 s). A pad whose gate is not met does not accept payment and shows the lock icon and missing requirements.

## Ground upgrade pads & Upgrades panel

Purchases are split between **3 core ground upgrade pads** (`Mode.UPGRADE_PAD` in `scripts/pads/unlock_pad.gd`) and the **Upgrades panel** (`scripts/ui/upgrades_drawer.gd`). Both share the exact per-entry logic in `scripts/core/upgrade_entry.gd` (`is_maxed`, `get_unlock_level`, `is_level_ok`, `is_reqs_ok`, `get_missing_reqs_text`, `get_cost_bn`, `is_affordable`, `execute_purchase`, `get_display_info`):

- `upgrade_pads` in `data/economy.json` defines all ~398 entries grouped by `cluster` (`bakery`, `taameya`, `cart`, `service`, `player`, `sub_menu`, `helpers`, `decor`, `extras_west`, `extras_east`).
- `ground_pad_clusters` in `data/economy.json` (default `["bakery", "taameya", "cart"]`, read via `Game.get_ground_pad_clusters()`) determines which clusters spawn as pooled ground upgrade pads.
- `PadManager` (`scripts/pads/pad_manager.gd`) pools one `UnlockPad` per cluster in `Game.get_ground_pad_clusters()`, fetching entries via `Game.get_upgrade_pads_for_cluster(cid)` and positions via `StageLayouts.get_upgrade_pad_slots(stage_num)`. `find_upgrade_pad_for(target_type, target_id, axis, focus)` locates and optionally focuses a ground-pad entry; for non-ground clusters, callers use `HUD.open_upgrades_for_entry()` / `HUD.open_upgrades_drawer(cluster_id)`.
- Ground pad target selection (`_refresh_upgrade_target()`): picks the lowest-cost unlocked, unmaxed entry in the cluster (prioritizing low-priority prerequisite sub-upgrades/conveyors), or displays the next level-gated / requirement-gated entry with a lock icon («يفتح في لفل N» or «يتطلب: ...») when none are unlocked.
- Hold-to-buy on ground upgrade pads (`_physics_process_upgrade_pad`): standing on an unlocked, affordable pad buys the first level after `UPGRADE_FIRST_BUY_DELAY` (0.12 s) and repeats every `HOLD_REPEAT_INTERVAL` (0.16 s) via `UpgradeEntry.execute_purchase()` -> exact `Game.buy_*()` method (`buy_upgrade`, `buy_sub_upgrade`, `buy_station_upgrade`, `buy_conveyor_upgrade`, `buy_helper_upgrade`, `buy_decor`).
- Hold stops cleanly when cash runs out, when the pad is locked (`not is_soft_gate_met()`), when the player leaves the pad (`_reset_hold_state()`), or when the active entry hits max (`_hold_wait_for_exit` prevents buying the next entry in the same cluster until the player steps off and back on or `focus_entry()` is called).
- All non-ground clusters (`service`, `player`, `sub_menu`, `helpers`, `decor`, `extras_west` + `extras_east`) are shown in `UpgradesDrawer` (`scripts/ui/upgrades_drawer.gd`).

## requires[] gating

`Game.are_requirements_met(reqs)` evaluates a list of requirement dictionaries; `get_missing_requirements()` / `get_missing_requirements_text()` build the Arabic «يتطلب: ...» text.

| `type` | Fields | Met when |
| --- | --- | --- |
| `sub_upgrade` | `id` | `is_sub_upgrade_completed(id)` |
| `upgrade` | `id`, `level` | `upgrade_level(id) >= level` |
| `station` | `id`, `axis`, `level` | `station_level(id, axis) >= level` |
| `station_unlocked` | `id` | `is_station_unlocked(id)` |
| `helper` | `id`, `level` | `helper_level(id) >= level` |
| `pad` | `id` | `is_pad_completed(id)` |
| `mission` | `id` | `is_mission_completed(id)` |
| `stage` | `stage` (or `level`) | `max_stage_unlocked >= stage` |
| `station_upgrades_share` | `stage`, `share` | Share of bought station axis levels in that stage >= `share` (`get_stage_station_upgrade_progress`) |

Used by: upgrade `requires`, sub-upgrade `requires`, conveyor `requires`, mission `requires`, and pad `requires` (plus a legacy single `requirement` object) via `is_pad_soft_gate_met(id)`.

Every stage's final pad requires the stage's other three pads, stage mission(s), and `{"type": "station_upgrades_share", "share": 0.6}` (default from `final_pad_station_gate_share`).

`unlock_level` on upgrades, stations, helpers, conveyors, decor and sub-upgrades is compared with `get_player_level()` (= `max_stage_unlocked`).

## Sub-upgrades

`sub_upgrades` are one-time purchases tied to a `parent_upgrade`. `get_sub_upgrades_for(parent)` lists them. `buy_sub_upgrade(sub_id)` checks `is_sub_upgrade_unlocked` (unlock level and `requires`), charges `sub_upgrade_cost_bn`, marks completion and emits `upgrade_changed(sub_id, 1)`. Completed sub-upgrades with `price_bonus` add to income. Some specialty upgrades require specific sub-upgrades first (e.g. `foul_oil` requires `sub_tahini_mix` and `sub_lemon_cumin`). Ids starting with `sub_s` (marked `is_minor: true` in `upgrade_pads`) are hidden on ground upgrade pads until `unlock_level <= get_player_level()`.
