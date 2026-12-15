---
name: add-stage
description: Adds a new stage or edits an existing stage of Malik al-foul, including economy data, pads, stage layout, world visuals and stage-count assumptions. Use when asked to add, rename, or change a stage or its layout.
---

# Add or Edit a Stage

Read: `docs/stages-and-world.md`, `docs/economy.md`.

Files:
- `data/economy.json`: `stages[]`, `pads`, `economy_tuning_placeholders` arrays, `helpers` (branch manager), `prestige_generations` if generations change
- `scripts/world/stage_layouts.gd`: `get_layout` clamps to 1..16; `_camera_distance_for`, `_bounds_min_for`, `_bounds_max_for`, `_tables_for`, `_signs_for`
- `scripts/world/stage1_world.gd`: `build_stage` dispatch (`clampi(stage_num, 1, 16)`), `_build_stage_*`
- `scripts/autoload/game.gd`: `get_max_stage_count()` returns `max(10, stages.size())`; branch income loops stages 7..max
- `scripts/ui/branch_map_drawer.gd` for the branch list fallback names

## Steps

1. Add a stage entry with `number`, `name`, `city`, `target_minutes`, `income_rate_k`, `growth_g`, `cost_scale`, `cost_growth_r`, `price_mult`, `milestones`, `player_levels`, `station_levels`, `unlocks`, and 4 `pads`.
2. Extend `stage_cost_scale`, `stage_cost_growth_r`, `stage_price_mult` by one value each.
3. Define the pads: content pads plus a final pad with `is_final_pad`, `is_transform`, `next_stage`, and `requires` (other pads + `station_upgrades_share` 0.6). The previous stage's final pad must point `next_stage` to the new stage.
4. If the stage has a branch manager, add `branch_manager_N` to `helpers` and a pad with `helper_id`.
5. Add layout values (camera distance, bounds, tables, street/sub sign slogans) in `stage_layouts.gd` and raise its clamp limits if the stage count grows. The cart sign and city are read from the stage `name` and `city` in `data/economy.json`; add matching fallback entries in `_signs_for`.
6. Add the world build branch in `stage1_world.gd` (`build_stage` match and clamp), using batched builders.
7. Search for literal `16` stage limits in `scripts/` and update them.
8. Run `economy_sim`, `feature_audit`, `upgrade_audit`, `flowtest` (see `run-tests`), and check the stage visually with a screenshot script.
