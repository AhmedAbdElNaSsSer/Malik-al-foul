# Stations, Pads, requires[] Gating, Sub-Upgrades and Hold-to-Buy

## Stations

`stations` in `data/economy.json`: `bakery`, `taameya`, `assembly`, `counter`, `tables` (core, always unlocked: `CORE_STATIONS`), plus `potato` (stage 4), `egg` (stage 4), `pickles` (stage 5), `platter` (stage 6), `delivery` (stage 6). Each has three axes `speed`, `capacity`, `quality`. Levels are stored under `"<station>:<axis>"` (`_station_axis_key`).

- `buy_station_upgrade(station_id, axis)` checks station unlock and the stage cap: `min(station.max_level, stage.station_levels)`.
- `get_station_visual_tier(station_id)` = `clamp(1 + floor(total axis upgrades / 3), 1, 3)`; the world shows tier overlays accordingly.
- Extra stations are unlocked by pads with `station_unlock` (e.g. `unlock_potato`).
- Gameplay scripts: `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd` (assembly cart: bread drop-off, assembly spot, output tray, cook spot behind the cart), `extra_station.gd`, `delivery_station.gd`.

## Stage pads

Each stage lists 4 pads in `stages[i].pads`; their definitions also live in the top-level `pads` dictionary. `pad_manager.gd` keeps a pool of 4 `UnlockPad` instances and reconfigures them (`reconfigure(pid)`) on `stage_changed`, `game_loaded` and `game_reset`, placing them at `layout.pad_positions`.

Pad fields: `id`, `cost`, `label`, and one effect:

| Field | Effect in `Game.complete_pad(id)` |
| --- | --- |
| `upgrade_id` | Applies one level of that upgrade |
| `helper_id` | Raises that helper by one level (at least 1) and emits `helper_unlocked` |
| `station_id` + `axis` | Applies one station axis level |
| `station_unlock` | Unlocks that station |
| `is_transform` + `next_stage` | Calls `advance_stage()` |
| `is_final_pad` | Marks the stage's final pad (carries `requires`) |

Payment: while the player stands on the pad (Area3D overlap or distance <= `interact_radius`), `unlock_pad.gd` pays in batches every `PAY_BATCH_INTERVAL` (0.10 s), each batch a fraction `batch_dt / pay_duration` of the total, and stores partial payment with `set_pad_paid_bn` so progress survives saving. The chip UI refreshes at `UI_REFRESH_INTERVAL` (0.12 s). A pad whose gate is not met does not accept payment and shows the missing requirements.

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
| `stage` | `stage` (or `level`) | `max_stage_unlocked >= stage` |
| `station_upgrades_share` | `stage`, `share` | Share of bought station axis levels in that stage >= `share` (`get_stage_station_upgrade_progress`) |

Used by: upgrade `requires`, sub-upgrade `requires`, conveyor `requires`, and pad `requires` (plus a legacy single `requirement` object) via `is_pad_soft_gate_met(id)`.

Every stage's final pad requires the stage's other three pads plus `{"type": "station_upgrades_share", "share": 0.6}` (default from `final_pad_station_gate_share`).

`unlock_level` on upgrades, stations, helpers, conveyors, decor and sub-upgrades is compared with `get_player_level()` (= `max_stage_unlocked`).

## Sub-upgrades

`sub_upgrades` are one-time purchases tied to a `parent_upgrade`. `get_sub_upgrades_for(parent)` lists them. `buy_sub_upgrade(sub_id)` checks `is_sub_upgrade_unlocked` (unlock level and `requires`), charges `sub_upgrade_cost_bn`, marks completion and emits `upgrade_changed(sub_id, 1)`. Completed sub-upgrades with `price_bonus` add to income. Some specialty upgrades require specific sub-upgrades first (e.g. `foul_oil` requires `sub_tahini_mix` and `sub_lemon_cumin`). Ids starting with `sub_s` are treated as minor filler entries by the upgrades drawer.

## Where purchases happen (current main)

- Stage pads on the ground (one level per pad completion).
- The HUD `UpgradeButton` buys the cheapest available player-track upgrade (`get_cheapest_upgrade_id()`); holding it repeats purchases after `HOLD_INITIAL_DELAY` 0.32 s every `HOLD_REPEAT_INTERVAL` 0.08 s.
- The upgrades drawer («ترقيات») sells player upgrades, station axes, sub-upgrades, conveyor upgrades, helpers and decor in four tabs (`player`, `stations`, `helpers`, `decor`), with hold-to-repeat on price buttons (`HOLD_INITIAL_DELAY` 0.30 s, `HOLD_REPEAT_INTERVAL` 0.075 s).

## In progress on another branch

The branch `wip-ground-pads-missions` holds unfinished work that removes the upgrades drawer and the HUD upgrade button, moves every purchase to ground upgrade pads (new `upgrade_pads` data, clustered per station), and adds missions with a top progress bar. It is not merged into main; main still has the drawer and the upgrade button described above.
