---
name: run-tests
description: Runs the Malik al-foul Godot test suites (flowtest, touchtest, upgrade_audit, feature_audit, menu_test, lifecycle_test, economy_sim, profiler) and the headless load check, and reads their results. Use after any code or data change, or when asked to verify the game.
---

# Run Tests

Read: `docs/testing.md`.

Suites are tracked in `tests/` (`logs/` holds gitignored outputs and screenshots). `godot` below is the Godot 4.8 console executable.

**Rule: run every Godot test headless.** Every Godot test (touchtest, unit tests, screenshot captures, anything else) must run with `--headless`. Never open a visible game window for testing, and never launch anything on a phone for testing. If a test needs rendering, run it with `--headless`, never a visible window.

## Full headless run of all suites

Run from the repository root, one suite at a time:

```text
godot --headless --path . --quit
godot --headless --path . --script tests/feature_audit.gd
godot --headless --path . --script tests/upgrade_audit.gd
godot --headless --path . --script tests/economy_sim.gd
godot --headless --path . --script tests/flowtest.gd
godot --headless --path . --script tests/touchtest.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/lifecycle_test.gd
godot --headless --path . --script tests/profile_upgraded.gd
godot --headless --path . --script tests/import_pipeline_test.gd
```

For a full verification, run every command above. Run `touchtest` several times (at least 4) to confirm it is stable.

## Steps

1. Load check: `godot --headless --path . --quit`. Any `SCRIPT ERROR` / parse error must be fixed first.
2. Pick the suites for the change, or run all of them (see above):
   - Any change: `feature_audit`, `flowtest`.
   - Input/joystick/zoom/scroll: `touchtest`.
   - Purchases, pads, upgrades, conveyors: `upgrade_audit`.
   - Menus, pause sheet, credits, save/reset: `menu_test`.
   - App lifecycle (pause/focus/resume/back/close/offline-on-resume): `lifecycle_test`.
   - Economy numbers or stages: `economy_sim`.
   - Performance: `profile_upgraded`.
   - Import pipeline, palette atlas, MultiMesh: `import_pipeline_test`.
3. Read the results:
   - `flowtest`, `touchtest`, `upgrade_audit`, `feature_audit`, `menu_test`, `lifecycle_test`, `import_pipeline_test`: the `*_SUMMARY passed=.. failed=.. total=..` line, plus any `FAIL` lines. Exit code 0 means no failures.
   - `economy_sim`: the per-generation report and `SIM_TOTAL_HOURS=..`.
   - `profile_upgraded`: the `PROFILE_RESULT` line. Headless runs use the dummy renderer, so compare them only with other headless runs.
4. If a suite fails, open only the script under test named in the failing check.

## Notes

- Suites touch the real `user://save.json`; run them one at a time.
- When a feature changes on purpose, update the affected checks in the suite instead of deleting them.
- Record results in the task document (`docs/tasks/NNN-<slug>.md`) exactly as the suites printed them.
