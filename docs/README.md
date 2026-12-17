# «ملك الفول» — Project Documentation

> **Status (17 Dec 2026): `main` was rolled back to the base game `a8f6066`** (the 14 Dec "full game" build that Ahmed chose as the base). The round 2/3 code, tests and tools are on the backup branch `backup/round3-dbd4f65`. The system documents below were written for that later code and describe it, not the current `main`; they will be re-synced to the base step by step. See [docs/tasks/011-rollback-to-base-a8f6066.md](docs/tasks/011-rollback-to-base-a8f6066.md).


Godot 4 Android idle tycoon about an Egyptian foul cart. Start here, then open only the section you need.

Coding agents: read [AGENT_CONTEXT.md](AGENT_CONTEXT.md) first.

## Sections

| Section | File |
| --- | --- |
| Architecture and scene tree | [architecture.md](architecture.md) |
| Autoloads, singletons and signals | [autoloads-and-signals.md](autoloads-and-signals.md) |
| Game loop and economy (data, BigNumber, formulas, prestige) | [economy.md](economy.md) |
| Economy and save schema (detailed) | [economy_schema.md](economy_schema.md) |
| Save system (save_version, migration, dirty saves) | [save-system.md](save-system.md) |
| Stages and world building (16 stages, generations, layouts) | [stages-and-world.md](stages-and-world.md) |
| Stations, pads, requires[] gating, sub-upgrades, hold-to-buy | [stations-pads-and-gating.md](stations-pads-and-gating.md) |
| Helpers AI and conveyor belts | [helpers.md](helpers.md) |
| Customers, waiting area, patience, delivery | [customers-and-delivery.md](customers-and-delivery.md) |
| Missions, daily goals and progress | [missions-and-progress.md](missions-and-progress.md) |
| UI: HUD, menu button, pause sheet, main menu, credits, character | [ui.md](ui.md) |
| Input and joystick | [input-and-joystick.md](input-and-joystick.md) |
| Performance rules | [performance.md](performance.md) |
| 3D asset import pipeline (palette atlas, shared materials, MultiMesh) | [import-pipeline.md](import-pipeline.md) |
| Testing suites | [testing.md](testing.md) |
| Build, export and install of the debug APK | [build-and-export.md](build-and-export.md) |
| Android deploy and live sync from the editor | [android-live-sync.md](android-live-sync.md) |
| Task documents (one per task) | [tasks/README.md](tasks/README.md) |
| Next plan after the Step 2 review | [tasks/008-next-plan-after-step2-review.md](tasks/008-next-plan-after-step2-review.md) |

## Repository layout

```text
project.godot          engine config, autoload Game
export_presets.cfg     Android export preset
data/economy.json      all tuning data
scenes/                main, world, player, loop, pads, helpers, ui
scripts/autoload/      game.gd
scripts/core/          big_number.gd
scripts/loop/          stations, customers, cash, guide arrow
scripts/helpers/       helper manager, workers, conveyor belts
scripts/pads/          pad manager, unlock pad
scripts/player/        player.gd
scripts/ui/            HUD, drawers, menus, joystick
scripts/world/         world builder, layouts, camera, low-poly builder
assets/                fonts, materials
docs/                  this documentation
tests/                 tracked GDScript test & screenshot capture suites
logs/                  gitignored test output logs and screenshots
```
