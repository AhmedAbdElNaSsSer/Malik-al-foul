---
name: add-station-or-pad
description: Adds a new production station or a ground purchase pad (stage pad) to Malik al-foul, including data, gating, layout position and visuals. Use when asked to add a station, machine, or unlock/upgrade pad.
---

# Add a Station or Pad

Read: `docs/stations-pads-and-gating.md`, `docs/stages-and-world.md`.

Files:
- `data/economy.json` (`stations`, `pads`, `stages[i].pads`, optionally `conveyor_upgrades`, `items`)
- `scripts/world/stage_layouts.gd` (positions: `extra_stations`, `pad_positions`)
- `scripts/loop/extra_station.gd` and `scripts/loop/loop.gd` (`EXTRA_KINDS`, `_ensure_extra_stations`) for a new station
- `scripts/autoload/game.gd` (`CORE_STATIONS`, `_station_for_item`, `complete_pad` effects) only if new behaviour is needed
- `scripts/pads/pad_manager.gd` for pad pooling/positions
- `scripts/world/stage1_world.gd` for station visuals (grep the closest `_build_*` helper)

## Add a pad

1. Add a pad object to the target stage's `pads` array and the same id to the top-level `pads` dict if used: `id`, `cost`, `label` (Arabic), and one effect (`upgrade_id`, `helper_id`, `station_id`+`axis`, `station_unlock`, or `is_transform`+`next_stage`). Add `requires` if gated.
2. `pad_manager.gd` shows 4 pads per stage from `layout.pad_positions`; a stage with more than 4 pads needs the pool and positions extended.
3. If it is a final pad, set `is_final_pad` and include the stage's other pads plus `station_upgrades_share`.

## Add a station

1. Add the station to `stations` with `label`, `unlock_stage`, `unlock_level`, `max_level`, `axes` (`speed`, `capacity`, `quality`).
2. Add an `items` entry if it produces a new item and map it in `_station_for_item`.
3. Add its position/standing spot under `extra_stations` in `stage_layouts.gd`, at least 2.2 m from other stations.
4. Make `loop.gd` create it (`EXTRA_KINDS`) and register its interaction zone.
5. Unlock it from a pad with `station_unlock`.
6. Add visuals to the batched world builders; do not add separate mesh nodes per prop.
7. If it gets a conveyor, add a `conveyor_upgrades` entry and a machine id in `conveyor_belt.gd`.

## Verify

`godot --headless --path . --quit`, then `upgrade_audit`, `feature_audit`, `flowtest` (see `run-tests`).
