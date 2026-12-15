# 001 - Round 3: Ground Upgrade Pads, Missions and Top Progress Bar

Commits: `25619a7` (work in progress), `43c473f` (finished), merged into `main` by `0b6597f`.

## What was done

- **Ground upgrade pads.** The upgrades drawer (`scripts/ui/upgrades_drawer.gd`, removed) and the HUD upgrade button were removed. Every upgrade, station axis, sub-upgrade, per-machine conveyor upgrade, helper and decor purchase now happens on pooled ground upgrade pads (`Mode.UPGRADE_PAD` in `scripts/pads/unlock_pad.gd`).
  - `upgrade_pads` in `data/economy.json` defines the entries, grouped by `cluster` (`player`, `sub_menu`, `bakery`, `taameya`, `cart`, `service`, `extras_west`, `extras_east`, `helpers`, `decor`).
  - `PadManager` (`scripts/pads/pad_manager.gd`) pools one pad per cluster and places them with `StageLayouts.get_upgrade_pad_slots(stage_num)` in `scripts/world/stage_layouts.gd`.
  - A cluster pad shows the lowest-cost unlocked, unmaxed entry, or the next gated entry with a lock icon.
  - Hold-to-buy: standing on an affordable pad buys after `UPGRADE_FIRST_BUY_DELAY` (0.12 s) and repeats every `HOLD_REPEAT_INTERVAL` (0.16 s) through the matching `Game.buy_*()` method.
- **Missions.** `missions` in `data/economy.json` defines 46 stage and lifetime missions. `Game` tracks progress, completion and claims, emits `mission_progress` and `mission_completed`, and saves mission state. The missions drawer (`scripts/ui/daily_goals_drawer.gd`) shows stage missions next to daily goals.
- **Top progress bar.** `Game.get_stage_progress_info(stage_num)` computes progress toward the current stage's final pad. `StageProgressPanel` in `scripts/ui/hud.gd` shows it, with the highest-priority missing requirement.
- **Final pad gate.** Each stage's final pad requires the stage's other pads, its stage mission(s) (new `requires` type `mission`) and 60% of station upgrades.
- The guide arrow (`scripts/loop/guide_arrow.gd`) and the HUD scene (`scenes/ui/hud.tscn`) were updated for the new layout.

## Why

Purchases move from HUD menus into the world, so the player walks to a pad to buy. Missions and the progress bar show what is left before the next stage.

## Files touched

- Data: `data/economy.json`
- Scenes: `scenes/ui/hud.tscn`
- Scripts: `scripts/autoload/game.gd`, `scripts/pads/pad_manager.gd`, `scripts/pads/unlock_pad.gd`, `scripts/ui/hud.gd`, `scripts/ui/daily_goals_drawer.gd`, `scripts/ui/upgrades_drawer.gd` (removed), `scripts/loop/guide_arrow.gd`, `scripts/world/stage_layouts.gd`
- Tests: `tests/feature_audit.gd`, `tests/upgrade_audit.gd`, `tests/flowtest.gd`, `tests/touchtest.gd`, `tests/economy_sim.gd`, `tests/capture_r3_screenshots.gd` (new), `tests/capture_r2_screenshots.gd`, `tests/capture_conveyor_screenshots.gd`
- Docs and skills: `docs/missions-and-progress.md`, `docs/stations-pads-and-gating.md`, `docs/ui.md`, `docs/architecture.md`, `docs/autoloads-and-signals.md`, `docs/helpers.md`, `docs/AGENT_CONTEXT.md`, `.agents/skills/add-mission/SKILL.md`, `.agents/skills/add-station-or-pad/SKILL.md`, `.agents/skills/add-helper/SKILL.md`

## How to test (headless)

```text
godot --headless --path . --quit
godot --headless --path . --script tests/feature_audit.gd
godot --headless --path . --script tests/upgrade_audit.gd
godot --headless --path . --script tests/economy_sim.gd
godot --headless --path . --script tests/flowtest.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/touchtest.gd
```

## Problems hit and fixes

- **Hold-to-buy continued to the next entry.** When the active entry of a cluster reached its maximum, the pad moved on to the next entry while the player was still standing on it, so the hold kept buying. `43c473f` added `_hold_wait_for_exit`: after an entry finishes, the pad stops buying until the player steps off (or `focus_entry()` is called). This keeps one hold limited to one entry.
- **touchtest check 26 failed (25/26)** in the runs recorded after the merge. It was fixed later in `d63e23c`; see [003-touchtest-check-26.md](003-touchtest-check-26.md).

## Results

Recorded runs after `0b6597f`:

| Suite | Mode | Result |
| --- | --- | --- |
| Load check | headless | No errors reported |
| `feature_audit` | headless | `passed=51 failed=0 total=51` |
| `upgrade_audit` | headless | `passed=140 failed=0 total=140` |
| `economy_sim` | headless | `SIM_TOTAL_HOURS=53.03` |
| `menu_test` | windowed | `passed=16 failed=0 total=16` |
| `flowtest` | windowed | `passed=27 failed=0 total=27` |
| `touchtest` | windowed | `passed=25 failed=1 total=26` (check 26) |

Current `main` results for all suites, run headless, are recorded in [006-task-docs-and-skills.md](006-task-docs-and-skills.md).
