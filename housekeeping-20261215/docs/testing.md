# Testing

Test suites are tracked GDScript `SceneTree` scripts in `tests/`. `logs/` remains gitignored for test outputs, logs, and screenshots.

Run them from the repository root with the Godot 4.8 console executable (called `godot` below):
- **Headless suites** (`--headless`): `upgrade_audit.gd`, `feature_audit.gd`, `economy_sim.gd` (no display needed; drive `Game` and scene nodes directly).
- **Windowed suites** (`--resolution 540x960`): `flowtest.gd`, `touchtest.gd`, `menu_test.gd`, `profile_upgraded.gd` (require a live display window for canvas touch-event coordinate transforms, ScrollContainer/UI layout rects, or live renderer frame-time/draw-call profiling).

| Suite | Mode | What it checks | Command | Summary line |
| --- | --- | --- | --- | --- |
| `flowtest.gd` | windowed (needs display for touch/UI transforms) | End-to-end gameplay flow with simulated touch events | `godot --path . --resolution 540x960 --script tests/flowtest.gd` | `FLOWTEST_SUMMARY passed=.. failed=.. total=..` |
| `touchtest.gd` | windowed (needs display for touch/scroll/pinch) | Joystick, multi-touch, pinch zoom, scroll, using only `InputEventScreenTouch` / `InputEventScreenDrag` | `godot --path . --resolution 540x960 --script tests/touchtest.gd` | `TOUCHTEST_SUMMARY ...` |
| `upgrade_audit.gd` | headless (or windowed) | Every upgrade, station axis, sub-upgrade, conveyor, helper, specialty and decor purchase path | `godot --headless --path . --script tests/upgrade_audit.gd` | `UPGRADE_AUDIT_SUMMARY ...` |
| `feature_audit.gd` | headless (or windowed) | Feature checks incl. save version, migration, prestige, conveyors | `godot --headless --path . --script tests/feature_audit.gd` | `FEATURE_AUDIT_SUMMARY ...` |
| `menu_test.gd` | windowed (needs display for touch/UI layout) | Main menu, continue/new game, reset confirm, pause sheet, settings, credits, offline timing, corrupt save backup | `godot --path . --resolution 540x960 --script tests/menu_test.gd` | `MENU_TEST_SUMMARY ...` |
| `economy_sim.gd` | headless | Simulates active play across 6 prestige generations and 16 stages using live `Game` and `data/economy.json` | `godot --headless --path . --script tests/economy_sim.gd` | `MALIK EL FOUL - ECONOMY SIMULATION REPORT`, one line per generation |
| `profile_upgraded.gd` | windowed (needs renderer for frame/draw-call metrics) | Frame time profile on stage 10 with everything upgraded | `godot --path . --resolution 540x960 --script tests/profile_upgraded.gd` | `PROFILE_RESULT avg_ms=.. p95_ms=.. worst_ms=.. draw_calls=..` |

Screenshot capture scripts in `tests/`: `capture_r2_screenshots.gd`, `capture_menu_screenshots.gd`, `capture_conveyor_screenshots.gd`, `review_shots.gd` (write PNGs to `logs/`).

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
