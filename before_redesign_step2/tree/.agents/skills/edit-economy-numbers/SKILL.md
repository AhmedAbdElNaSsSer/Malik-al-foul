---
name: edit-economy-numbers
description: Changes tuning numbers of Malik al-foul (costs, growth, prices, milestones, stars, pads, helpers, conveyors) in data/economy.json and verifies pacing with the economy simulation. Use for any balance or economy-number change.
---

# Edit Economy Numbers

Read: `docs/economy.md` (and `docs/economy_schema.md` for field details).

Files: `data/economy.json`. Only if a formula itself must change: `scripts/autoload/game.gd` (grep the cost/price function).

## Where numbers live

- `economy_tuning_placeholders`: `income_slope_a`, `milestones`, `prestige_star_*`, `stage_cost_scale[16]`, `stage_cost_growth_r[16]`, `stage_price_mult[16]`, `final_pad_station_gate_share`.
- Per item: `upgrades`, `stations.*.axes`, `helpers`, `sub_upgrades`, `conveyor_upgrades`, `decor_sets` (`base_cost`, `growth`, `growth_override`, `use_stage_cost_scale`, `early_mult`, `stage_1_2_mult`, `stage_1_mult`, `unlock_level`, `max_level`, `price_bonus`).
- Stage pads: fixed `cost` in `stages[i].pads` / `pads`.
- `items.*.value`, `bakery`, `assembly`, `taameya_fryer`.

## Steps

1. Identify the exact keys; keep stage-level values in the stage entry consistent with the tuning arrays (`cost_scale`, `cost_growth_r`, `price_mult` are read from the arrays first).
2. Edit JSON only; keep it valid (parse it, e.g. with a JSON validator available on the system).
3. Run `godot --headless --path . --script tests/economy_sim.gd` and compare per-generation times and stages reached with the previous run.
4. Run `godot --headless --path . --script tests/upgrade_audit.gd` and `tests/feature_audit.gd`.
5. Report before/after values and sim results.

## Conventions

- Costs use `round5(base_cost * stage_cost_scale[s] * early_mult * r^(n-1))` with `s = max_stage_unlocked`.
- Keep long-term pacing: the game must not finish quickly.
