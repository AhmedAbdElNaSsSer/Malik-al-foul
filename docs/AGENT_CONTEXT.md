# Agent Context — «ملك الفول»

> **Status (17 Dec 2026): `main` was rolled back to the base game `a8f6066`** (the 14 Dec "full game" build that Ahmed chose as the base). The round 2/3 code, tests and tools are on the backup branch `backup/round3-dbd4f65`. The system documents below were written for that later code and describe it, not the current `main`; they will be re-synced to the base step by step. See [tasks/011-rollback-to-base-a8f6066.md](tasks/011-rollback-to-base-a8f6066.md).


Godot 4.8 Android idle tycoon, portrait 1080x1920, mobile renderer. Entry scene `scenes/main.tscn`. One autoload: `Game` (`scripts/autoload/game.gd`).

**Read `docs/AGENT_CONTEXT.md` (this file) and the skill for your task, then open only the files listed for that task. Do not scan the whole repository.** Full docs index: [README.md](README.md).

## Architecture summary

- `Game` holds cash (`BigNumber`), stages, upgrades, stations, helpers, conveyors, pads, decor, prestige, stage missions, daily goals, character, settings, and save/load. Other nodes talk to it through its signals and methods.
- `Main` contains `World`, `CameraRig`, `Player`, `Loop`, `Helpers`, `Pads`, `UI` (HUD). Nodes find each other by groups: `player`, `loop`, `helpers`, `joystick`, `pad_manager`, `camera_rig`.
- Everything tunable is data in `data/economy.json`; per-stage positions come from `StageLayouts.get_layout(n)` in `scripts/world/stage_layouts.gd`.

## Key files per area

| Area | Files |
| --- | --- |
| State, economy, save | `scripts/autoload/game.gd` (large: grep for the function), `scripts/core/big_number.gd`, `scripts/core/upgrade_entry.gd`, `scripts/core/app_lifecycle.gd`, `data/economy.json`, `docs/economy_schema.md` |
| Stages / world | `scripts/world/stage1_world.gd` (large: grep), `scripts/world/stage_layouts.gd`, `scripts/world/camera_rig.gd`, `scripts/world/lowpoly_builder.gd` |
| Loop / stations | `scripts/loop/loop.gd`, `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd`, `extra_station.gd`, `delivery_station.gd`, `cash_manager.gd`, `trash_bin.gd`, `guide_arrow.gd` |
| Customers | `scripts/loop/customer.gd`, `scripts/loop/customer_manager.gd` |
| Helpers / conveyors | `scripts/helpers/helper_manager.gd`, `helper_worker.gd`, `conveyor_belt.gd` |
| Pads | `scripts/pads/pad_manager.gd`, `scripts/pads/unlock_pad.gd` (stage pads + ground upgrade pads) |
| Player | `scripts/player/player.gd` |
| Input | `scripts/ui/drag_joystick.gd` |
| HUD / menus | `scripts/ui/hud.gd` (includes top progress bar), `scenes/ui/hud.tscn`, `main_menu_overlay.gd`, `pause_sheet.gd`, `credits_overlay.gd` |
| Drawers | `upgrades_drawer.gd`, `daily_goals_drawer.gd` (missions + daily goals), `branch_map_drawer.gd`, `character_drawer.gd`, `offline_modal.gd`, `smooth_scroll_container.gd`, `ui_style.gd` |
| Tests | `tests/flowtest.gd`, `tests/touchtest.gd`, `tests/upgrade_audit.gd`, `tests/feature_audit.gd`, `tests/menu_test.gd`, `tests/lifecycle_test.gd`, `tests/economy_sim.gd`, `tests/profile_upgraded.gd` |

## Skills

Workspace skills live in `.agents/skills/<name>/SKILL.md`:

| Task | Skill |
| --- | --- |
| Add a station or pad | `add-station-or-pad` |
| Add or change a stage | `add-stage` |
| Add a helper | `add-helper` |
| Change economy numbers | `edit-economy-numbers` |
| Add a UI screen or drawer | `add-ui-screen` |
| Add a mission | `add-mission` |
| Add or edit an Upgrades drawer tab | `add-upgrades-panel-tab` |
| Run tests | `run-tests` |
| Import a 3D asset through the shared-atlas pipeline | `import-asset` |
| Dress a stage with imported CC0 props | `dress-stage` |
| Export and install the APK | `export-and-install-apk` |
| Export, install and editor deploy on Android | `android-export-install` |
| Handle or extend app lifecycle (pause/resume/back/save) | `app-lifecycle` |

## Conventions

- UI text is Egyptian Arabic. Numbers shown in the UI use Latin digits only, even in Arabic text; format with `Game.format_number()`.
- Keep specified UI labels exactly as given.
- Tuning goes into `data/economy.json`, not hardcoded in scripts.
- Purchases go through `Game.buy_*` / `Game.complete_pad`; gating uses `unlock_level` and `requires[]` (`Game.are_requirements_met`).
- Costs scale with `max_stage_unlocked`, never `current_stage`.
- Save changes with `Game.mark_dirty()`; add new saved fields to `save_game()` and `load_game()` with defaults for old saves.
- Performance: batch static geometry, pool repeated nodes, no per-frame allocations, throttle UI (0.12 s) and AI (~15 Hz). See [performance.md](performance.md).
- Do not change the visual design language; reuse `UIStyle`.
- `.md` documentation is written in English.
- Run every Godot test headless (`--headless`): never open a visible game window for testing, and never launch anything on a phone for testing. See [testing.md](testing.md).
- Task documentation and skills:
  1. Each task gets its own document, `docs/tasks/NNN-<slug>.md` (zero-padded number). It records what was done, why, the files touched, how to test (headless), problems hit and how and why they were fixed, and results. Link each task document from [tasks/README.md](tasks/README.md).
  2. If a task produces a reusable procedure, it also gets its own workspace skill in `.agents/skills/<name>/SKILL.md`. Skills and docs stay separate files.
  3. Commit and push to `main` progressively as each piece lands, not only at the end. Normal commits only.
- Docs describe only code and the system.

## Checks

- Load check: `godot --headless --path . --quit`
- Suites and commands: [testing.md](testing.md)
