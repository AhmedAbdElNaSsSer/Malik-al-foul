---
name: add-mission
description: Adds a mission or daily goal to Malik al-foul, or works on the missions and top progress bar feature. Use when asked to add missions, goals, objectives, or progress toward the next stage.
---

# Add a Mission

Read: `docs/missions-and-progress.md`.

## Current main

Main has no stage mission system. The only goal system is daily goals:

- `scripts/autoload/game.gd`: `_init_daily_goals_if_needed()` defines the 3 daily goals; `_increment_daily_goal_by_id(goal_id, delta)` advances them; `claim_daily_goal(idx)` pays rewards.
- `scripts/ui/daily_goals_drawer.gd` displays them.

To add a daily goal on main: add it in `_init_daily_goals_if_needed()` (and adjust the `size() == 3` check), record progress where the related event happens, then run `feature_audit` and `menu_test`.

## Missions branch

The branch `wip-ground-pads-missions` (unfinished, not merged) adds `missions` to `data/economy.json` (`id`, `stage`, `type`, `scope`, `target`, `text`, `reward_cash`, `requires`), `Game.get_missions_for_stage()`, `get_mission_progress_bn()`, `claim_mission()`, signals `mission_progress` / `mission_completed`, a missions list in the daily goals drawer, and `Game.get_stage_progress_info()` for the top progress bar.

If working on that branch: add the mission entry to `missions`, make sure its `type` is handled by the progress calculation, and verify with `feature_audit`.
