# 002 - Housekeeping: Tests Location, Credits, Stage Names, Signals and Docs

Commits: `a830517`, `29cd8a3`, `f9527dc`, `1e74e41`, `cb8df17`, merged into `main` by `41f7490`.

## What was done

1. **Test locations (`a830517`).** The test suites had moved from the gitignored `logs/` folder into tracked `tests/` in `2b546eb`. `.agents/skills/edit-economy-numbers/SKILL.md` still pointed to `logs/economy_sim.gd`, `logs/upgrade_audit.gd` and `logs/feature_audit.gd`; it now points to `tests/`. `docs/economy_schema.md` section 8 now names `tests/economy_sim.gd`.
2. **Credits (`29cd8a3`).** Added `assets/CREDITS.txt`, which the credits screen (`scripts/ui/credits_overlay.gd`) shows when the file exists. It lists the 3D asset sources (KayKit, Kenney, Quaternius and Poly Pizza, all CC0 1.0, with URLs), the fonts, and a section for planned Meshy-generated items that need CC BY 4.0 attribution, with a template line. `docs/ui.md` describes the file.
3. **Stage names (`f9527dc`).** `data/economy.json` is the source of truth for stage names and cities. `StageLayouts.get_layout()` in `scripts/world/stage_layouts.gd` now reads the stage `name` and `city` through `Game.get_stage_config()` (`_stage_config_from_economy()`). The texts in `_signs_for()` remain as fallbacks when `Game` is unavailable or a field is empty. The cart sign uses the stage name; a street sign follows the stage name only when it repeated the cart sign, otherwise it keeps its own slogan. `docs/stages-and-world.md` and `.agents/skills/add-stage/SKILL.md` describe this.
4. **`sub_upgrade_completed` (`1e74e41`).** The signal is declared in `scripts/autoload/game.gd` and emitted by `buy_sub_upgrade()`. The `has_signal` guards in `scripts/ui/hud.gd` and `scripts/pads/unlock_pad.gd` were no longer needed, so both connect directly. `docs/autoloads-and-signals.md` was updated.
5. **Old docs (`cb8df17`, and `a830517` for the schema doc).** `docs/android-live-sync.md` was rewritten in English only, without local paths, and links to `docs/build-and-export.md`. `docs/economy_schema.md` no longer contains round labels, references to untracked design files, local paths or a local executable name. The note in `docs/build-and-export.md` that described the live-sync guide as bilingual and containing local paths was removed.

## Why

Keep test paths, credits, stage sign text and documentation consistent with the current code and the documentation rules.

## Files touched

- `a830517`: `.agents/skills/edit-economy-numbers/SKILL.md`, `docs/economy_schema.md`
- `29cd8a3`: `assets/CREDITS.txt` (new), `docs/ui.md`
- `f9527dc`: `scripts/world/stage_layouts.gd`, `docs/stages-and-world.md`, `.agents/skills/add-stage/SKILL.md`
- `1e74e41`: `scripts/pads/unlock_pad.gd`, `scripts/ui/hud.gd`, `docs/autoloads-and-signals.md`
- `cb8df17`: `docs/android-live-sync.md`, `docs/build-and-export.md`

## How to test (headless)

```text
godot --headless --path . --quit
godot --headless --path . --script tests/feature_audit.gd
godot --headless --path . --script tests/upgrade_audit.gd
godot --headless --path . --script tests/economy_sim.gd
godot --headless --path . --script tests/flowtest.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/touchtest.gd
godot --headless --path . --script tests/profile_upgraded.gd
```

Stage signs can be checked by calling `StageLayouts.get_layout(s)` for stages 1..16 after `Game` has loaded and comparing `sign_cart` and `city` with `Game.get_stage_config(s)`.

## Problems hit and fixes

- A headless check of the stage signs printed the fallback texts for every stage. Cause: the check ran in `_initialize()`, before the `Game` autoload had loaded `data/economy.json`. Running it deferred, after `Game` was ready, showed all 16 stages matching `economy.json`. The game itself builds stages after `Game` is loaded.
- `StageLayouts` is a static class, so it cannot use the `Game` autoload name directly in every context. It looks up `/root/Game` through `Engine.get_main_loop()` and falls back to the built-in texts when the node is missing.

## Results

Run on the housekeeping branch before the merge (UI suites in a window, as the test docs specified at the time):

| Suite | Mode | Result |
| --- | --- | --- |
| Load check | headless | No errors |
| `feature_audit` | headless | `passed=51 failed=0 total=51` |
| `upgrade_audit` | headless | `passed=140 failed=0 total=140` |
| `economy_sim` | headless | `SIM_TOTAL_HOURS=53.03` |
| `flowtest` | windowed | `passed=27 failed=0 total=27` |
| `touchtest` | windowed | `passed=26 failed=0 total=26` |
| `menu_test` | windowed | `passed=16 failed=0 total=16` |
| `profile_upgraded` | windowed | `avg_ms=8.75 p95_ms=8.59 worst_ms=91.69 draw_calls=174` |

Stage sign check: all 16 stages matched the `name` and `city` in `data/economy.json`. The `city` value of stages 1..5 differs from the old built-in text, but no code reads `layout["city"]`.

Current `main` results for all suites, run headless, are recorded in [005-task-docs-and-skills.md](005-task-docs-and-skills.md).
