---
name: add-helper
description: Adds a new helper worker or edits an existing helper in Malik al-foul, including helper data, the pooled worker role and its AI behaviour, visuals, and unlock path. Use when asked to add or change a helper, worker, manager, or rider.
---

# Add a Helper

Read: `docs/helpers.md`.

Files:
- `data/economy.json`: `helpers`, optionally a stage pad with `helper_id`
- `scripts/helpers/helper_manager.gd`: `WORKER_ROLES`, `_resolve_game_helper_id`
- `scripts/helpers/helper_worker.gd`: role list in header, `setup`, `_tick_ai` dispatch, `apply_role_visuals`, home positions in `configure_for_stage`
- `scripts/autoload/game.gd`: `buy_helper_upgrade`, helper effect getters, `_recalculate_stats` if the helper changes production
- `data/economy.json` (`upgrade_pads`): `helpers` cluster entry so the helper is purchasable on the ground upgrade pad

## Steps

1. Add the helper to `helpers` with `label`, `intro_stage`, `unlock_level`, `base_cost`, `max_level`, `role` (Arabic description).
2. Add the role id to `WORKER_ROLES` so the manager pools a worker for it.
3. Implement `_tick_<role>` in `helper_worker.gd` and dispatch it from `_tick_ai`; keep decisions on the 15 Hz AI tick and movement smooth per frame.
4. Give it visuals in `apply_role_visuals`, and a home position from the stage layout.
5. Provide an unlock path: a stage pad with `helper_id` and/or a `helpers` cluster entry in `upgrade_pads` in `data/economy.json`. Gate with `unlock_level`.
6. Make sure prestige/reset hides it (`clear_for_prestige` via manager `reset_for_prestige`).
7. Run `feature_audit`, `upgrade_audit`, `flowtest` (see `run-tests`).
