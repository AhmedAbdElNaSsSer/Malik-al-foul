# Testing

Test suites are tracked GDScript `SceneTree` scripts in `tests/`. `logs/` remains gitignored for test outputs, logs, and screenshots.

**Rule: run every Godot test headless.** Every Godot test (touchtest, unit tests, screenshot captures, anything else) must run with `--headless`. Never open a visible game window for testing, and never launch anything on a phone for testing. If a test needs rendering, run it with `--headless`, never a visible window.

Run them from the repository root with the Godot 4.8 console executable (called `godot` below):
- **Headless suites** (`--headless`): `upgrade_audit.gd`, `feature_audit.gd`, `economy_sim.gd` (drive `Game` and scene nodes directly).
- **Headless UI suites** (`--headless`): `flowtest.gd`, `touchtest.gd`, `menu_test.gd`, `lifecycle_test.gd`, `profile_upgraded.gd`. These used to be run in a window; they also run headless. `profile_upgraded.gd` frame-time and draw-call numbers then come from the headless dummy renderer, so compare them only with other headless runs.

| Suite | Mode | What it checks | Command | Summary line |
| --- | --- | --- | --- | --- |
| `flowtest.gd` | headless | End-to-end gameplay flow with simulated touch events | `godot --headless --path . --script tests/flowtest.gd` | `FLOWTEST_SUMMARY passed=.. failed=.. total=..` |
| `touchtest.gd` | headless | Joystick, multi-touch, pinch zoom, scroll, using only `InputEventScreenTouch` / `InputEventScreenDrag` | `godot --headless --path . --script tests/touchtest.gd` | `TOUCHTEST_SUMMARY ...` |
| `upgrade_audit.gd` | headless | Every upgrade, station axis, sub-upgrade, conveyor, helper, specialty and decor purchase path (core ground pads + Upgrades drawer), 16-stage pad cluster check | `godot --headless --path . --script tests/upgrade_audit.gd` | `UPGRADE_AUDIT_SUMMARY ...` |
| `feature_audit.gd` | headless | Feature checks incl. save version, migration, prestige, conveyors | `godot --headless --path . --script tests/feature_audit.gd` | `FEATURE_AUDIT_SUMMARY ...` |
| `menu_test.gd` | headless | Main menu, continue/new game, reset confirm, pause sheet, settings, credits, offline timing, corrupt save backup | `godot --headless --path . --script tests/menu_test.gd` | `MENU_TEST_SUMMARY ...` |
| `lifecycle_test.gd` | headless | App pause/focus-out auto-pause & immediate save, joystick release, resume & offline-on-resume capping/dedup, close save, Android back, legacy save load, `quit_on_go_back=false` | `godot --headless --path . --script tests/lifecycle_test.gd` | `LIFECYCLE_TEST_SUMMARY passed=.. failed=.. total=..` |
| `economy_sim.gd` | headless | Simulates active play across 6 prestige generations and 16 stages using live `Game` and `data/economy.json` | `godot --headless --path . --script tests/economy_sim.gd` | `MALIK EL FOUL - ECONOMY SIMULATION REPORT`, one line per generation |
| `profile_upgraded.gd` | headless (dummy renderer) | Frame time profile on stage 10 with everything upgraded | `godot --headless --path . --script tests/profile_upgraded.gd` | `PROFILE_RESULT avg_ms=.. p95_ms=.. worst_ms=.. draw_calls=..` |
| `import_pipeline_test.gd` | headless | Shared palette atlas, shared materials, post-import swap, runtime swap, MultiMesh batching | `godot --headless --path . --script tests/import_pipeline_test.gd` | `IMPORT_PIPELINE_SUMMARY passed=.. failed=.. total=..` |
| `main_menu_test.gd` | headless | Main menu overlay (continue badge, new game + reset confirmation, settings modal, sound toggle), HUD ☰ pause modal, pause → main menu → continue, legacy save compatibility, Stage 1 arrival line | `godot --headless --path . --script tests/main_menu_test.gd` | `MAIN_MENU_TEST_SUMMARY passed=.. failed=.. total=..` |

Screenshot capture scripts in `tests/`: `capture_r2_screenshots.gd`, `capture_menu_screenshots.gd`, `capture_conveyor_screenshots.gd`, `capture_step1_props.gd`, `review_shots.gd` (write PNGs to `logs/`).

## Exit codes and results

Each check suite prints one line per check (`PASS | ...` / `FAIL | ...`) and a summary line, and exits with code 0 only when no check failed.

## Load check

```text
godot --headless --path . --quit
```

Parses all scripts and scenes and reports parse errors.

## Notes

- Suites that test gameplay skip the main menu themselves with `Game.set_skip_main_menu(true)`; `menu_test.gd` tests the menu itself.
- Suites read and write the real `user://save.json`; several reset it before running. Close the game before running suites so they do not race with a running instance.
- After changing economy numbers, run `economy_sim.gd` and compare generation times.

## Documentation and skills for tasks

- Each task gets its own document, `docs/tasks/NNN-<slug>.md`, recording what was done, why, files touched, how to test (headless), problems hit and how and why they were fixed, and results. Task documents are listed in [tasks/README.md](tasks/README.md).
- A reusable test procedure goes into its own skill in `.agents/skills/<name>/SKILL.md`; skills and docs stay separate files.
- Commit and push to `main` progressively as each piece lands. Normal commits only.
- Docs describe only code and the system. Record test results exactly as the suites printed them.
