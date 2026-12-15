# 004 — Redesign Step 1 Carry-overs

## What was done and why
- **Guide arrow pad clearance (`scripts/loop/guide_arrow.gd`)**: When `guide_arrow.gd` targets a ground pad (`_current_step == "upgrade_pad"`), its hover height was `y = 1.55` at full scale (`Vector3.ONE`), which placed the arrow over the pad's ground label and cost chip from the angled camera view. Raised the `upgrade_pad` target height to `y = 2.45` and scaled `_arrow_mesh` down to `Vector3(0.75, 0.75, 0.75)` when targeting `upgrade_pad` (interpolated smoothly in `_process` and initialized in `configure`), keeping all other targets unchanged.
- **Economy `_note` and `menu_test.gd` header**: Verified `data/economy.json` `_note` (`"Fitted balance for >=50h across 6 generations / 16 stages, <5m to the first helper, <=20m longest gap."`) and `tests/menu_test.gd` header command (`##   godot --headless --path . --script tests/menu_test.gd`) were already updated in `HEAD` (`3889a99`).
- **Touchtest headless verification**: Ran `tests/touchtest.gd` 5 consecutive times headless to confirm stability on `main`.

## Files touched
- `scripts/loop/guide_arrow.gd`
- `docs/tasks/004-redesign-step1-carryovers.md`
- `docs/tasks/README.md`

## How to test (headless)
```text
godot --headless --path . --quit
godot --headless --path . --script tests/touchtest.gd
```

## Problems and fixes
- No failures encountered during the headless verification runs.

## Results
- Load check (`godot --headless --path . --quit`): exit 0.
- `tests/touchtest.gd` (5 consecutive headless runs, saved to `logs/step1_touch_1.txt` .. `logs/step1_touch_5.txt`):
  - Run 1: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0)
  - Run 2: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0)
  - Run 3: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0)
  - Run 4: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0)
  - Run 5: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0)
