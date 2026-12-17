# 009 — Ground Upgrade Pads Limited to Core Upgrades + Upgrades Panel

Point 1 of [008-next-plan-after-step2-review.md](008-next-plan-after-step2-review.md) (Change 1).

## Goal

- Only 2-3 core upgrades stay as ground upgrade pads in the world.
- All other upgrades move into an Upgrades panel (UI).
- The panel shows what is required to move to the next stage.

## Journey log

1. **Read the docs and skills** (`AGENTS.md`, `docs/AGENT_CONTEXT.md`, `docs/stations-pads-and-gating.md`, `docs/ui.md`, `docs/testing.md`, skills `add-station-or-pad`, `add-ui-screen`, `run-tests`). Before the change, ~398 `upgrade_pads` entries were bought on 10 pooled ground pads (one per cluster) and there was no upgrades UI.
2. **Choice of the core ground upgrades**: `bakery`, `taameya`, `cart` (bread oven, taameya fryer, assembly cart) — the three stations of the core loop (make bread, fry taameya, assemble the sandwich), so the player keeps upgrading the main loop by walking to it. Everything else (`service`, `player`, `sub_menu`, `helpers`, `decor`, `extras_west`, `extras_east`) moves to the panel. The list is data: `ground_pad_clusters` in `data/economy.json`, read through `Game.get_ground_pad_clusters()`.
3. **Worker**: Gemini via the `agy` CLI, model `gemini-4-hydrogen-medium` (medium thinking), one run, no escalation to high, no account switch needed (weekly quota 100% at start). The worker got a short brief with only the relevant files and was told to read docs/skills, not the whole repo. The coordinator reviewed the diff and re-ran every suite headless.
4. **Shared entry logic**: the per-entry logic (maxed, level, requirements, missing text, cost, affordability, display info, purchase) moved out of `unlock_pad.gd` into `scripts/core/upgrade_entry.gd`, used by both the ground pads and the panel, so both buy through the exact same `Game.buy_*` methods.
5. **Upgrades panel**: `scripts/ui/upgrades_drawer.gd`, opened from a new SideMenu button «ترقيات» (`UpgradesBtn`). Top card «المرحلة الجاية» (progress bar, percent, missing items, or «جاهز: افتح المرحلة الجديدة») from `Game.get_stage_progress_info()`; six tabs (الخدمة, أنا, المنيو, المساعدين, الديكور, إضافات); rows with label, level, cost, «اشتري» button and locked / unaffordable / maxed states; lazy rows per active tab, cap of 60 with «عرض المزيد», 0.12 s throttled refresh.
6. **Callers**: `HUD.open_upgrades_for_entry()` / `HUD.open_upgrades_drawer(cluster)` open the panel on the right tab for targets with no ground pad.

## Files touched

- Data / code: `data/economy.json`, `scripts/autoload/game.gd`, `scripts/pads/pad_manager.gd`, `scripts/pads/unlock_pad.gd`, `scripts/world/stage_layouts.gd`, `scripts/ui/hud.gd`, new `scripts/core/upgrade_entry.gd`, new `scripts/ui/upgrades_drawer.gd`.
- Tests: `tests/upgrade_audit.gd`, `tests/feature_audit.gd`, `tests/flowtest.gd`, `tests/touchtest.gd`, `tests/capture_r3_screenshots.gd`.
- Docs / skills: `docs/stations-pads-and-gating.md`, `docs/ui.md`, `docs/economy_schema.md`, `docs/testing.md`, `docs/AGENT_CONTEXT.md`, `.agents/skills/add-station-or-pad`, new `.agents/skills/add-upgrades-panel-tab`.

## New checks

- On all 16 stages exactly `ground_pad_clusters` have visible ground upgrade pads; non-core clusters have none.
- The panel opens from the HUD button, lists entries per tab, a purchase through it deducts cash and levels the target; locked / maxed / unaffordable states are correct.
- The next-stage card matches `Game.get_stage_progress_info()`.
- The panel is a registered modal drawer and closes with `close_all_modals`; numbers use Latin digits.

## How to test (headless)

See [../testing.md](../testing.md): `godot --headless --path . --quit`, then each suite with `--headless --script tests/<suite>.gd`.

## Results (headless, run by the coordinator)

- Load check: exit 0
- `UPGRADE_AUDIT_SUMMARY passed=139 failed=0 total=139`
- `FEATURE_AUDIT_SUMMARY passed=52 failed=0 total=52`
- `FLOWTEST_SUMMARY passed=27 failed=0 total=27`
- `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (4 of 4 runs)
- `MENU_TEST_SUMMARY passed=16 failed=0 total=16`
- `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12`
- economy_sim: `SIM_TOTAL_HOURS=53.03`, `SIM_SANITY_OK=true`, `SIM_ALL_PASSED=true`
- `PROFILE_RESULT avg_ms=8.33 p95_ms=8.43 worst_ms=9.07 frames_over_16ms=0/180`

## Problems and notes

- Godot's headless import re-writes 28 `.import` files with CRLF-only differences and generates two untracked texture PNGs; none of these are committed.
- No APK was built or installed for this task.
