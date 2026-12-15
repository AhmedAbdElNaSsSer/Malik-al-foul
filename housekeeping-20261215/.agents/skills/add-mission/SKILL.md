---
name: add-mission
description: Adds a mission or daily goal to Malik al-foul, or works on the missions and top progress bar feature. Use when asked to add missions, goals, objectives, or progress toward the next stage.
---

# Add a Mission

Read: `docs/missions-and-progress.md`.

## Stage and lifetime missions

- `data/economy.json` -> `missions`: array of mission entries (`id`, `stage`, `type`, `scope`, `target`, `target_id`/`target_kind`/`axis`, `text`, `reward_cash`, `reward_tokens`, `requires`, `auto_claim`). Use `stage: 0` for generic lifetime missions.
- `scripts/autoload/game.gd`:
  - `get_mission_progress_bn(mission_id)` computes progress for `serve_customers`, `buy_upgrade`, `earn_cash`, `upgrade_level`, `hire_helper`, `unlock_station`, `unlock_conveyor`.
  - `_evaluate_missions()` emits `mission_progress` / `mission_completed`, grants `auto_claim` rewards once, and triggers `claim_mission(mission_id)` for manual claims.
  - `get_missions_for_stage(stage_num, include_generic)` feeds `DailyGoalsDrawer`.
  - `get_stage_progress_info(stage_num)` computes the top HUD progress bar (`StageProgressPanel` in `scripts/ui/hud.gd`) toward the stage's final pad.
- `scripts/ui/daily_goals_drawer.gd`: renders stage and generic missions in `TAB_MISSIONS` («مهام المرحلة»).

### Steps to add a mission

1. Add the mission entry to `missions` in `data/economy.json` with an Arabic `text` and Latin-digit-compatible `target`/`reward_cash`.
2. If it uses a new `type`, add its progress handler in `Game.get_mission_progress_bn()` and call `_evaluate_missions()` where the event occurs.
3. If the stage's final pad should require it, add `{"type": "mission", "id": "<mission_id>"}` to that pad's `requires` array.
4. Verify with `feature_audit`, `upgrade_audit`, and `flowtest` (see `run-tests`).

## Daily goals

- `scripts/autoload/game.gd`: `_init_daily_goals_if_needed()` defines the 3 daily goals; `_increment_daily_goal_by_id(goal_id, delta)` advances them; `claim_daily_goal(idx)` pays rewards.
- `scripts/ui/daily_goals_drawer.gd`: renders them in `TAB_DAILY` («المهام اليومية»).

To add a daily goal: add it in `_init_daily_goals_if_needed()` (and adjust the `size() == 3` check), record progress where the related event happens, then run `feature_audit` and `menu_test`.
