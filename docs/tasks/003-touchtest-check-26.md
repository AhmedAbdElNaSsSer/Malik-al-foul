# 003 - touchtest Check 26 and Headless-Only Test Rule

Commit: `d63e23c`.

## What was done

- `tests/touchtest.gd`: each helper that sends a synthetic event (`_send_touch`, `_send_drag`, `_send_mouse_button`, `_send_mouse_motion`) now calls `Input.flush_buffered_events()` right after `Input.parse_input_event(ev)`. The header comment shows the headless command.
- The rule that every Godot test runs with `--headless` was added to `docs/testing.md`, `docs/AGENT_CONTEXT.md` and `.agents/skills/run-tests/SKILL.md`. Commands in `docs/testing.md` and the `run-tests` skill that opened a window now use `--headless`.

## Why

touchtest check 26 ("Ground pad hold-to-upgrade + 2nd finger HUD tap + debug ring") failed with `dropped=true cap_lvl=1->6` in repeated runs made in a window after `0b6597f`. Check 26 presses finger 0 at (540, 1280) to start the joystick, then presses finger 1 on the zoom-in button, and fails if the joystick is not active with finger 0 tracked during the hold.

## Investigation

- Headless runs of `tests/touchtest.gd` on `41f7490` passed 26/26 every time (4 runs, then 12 more).
- Windowed runs mostly passed 26/26; one windowed run failed check 20 instead.
- Debug copies of the test, run in a window by an earlier investigation, showed:
  - After the finger 0 press, the joystick was still inactive one and two physics frames later, and the debug ring had no new entry.
  - The ring printed at the end of the run did contain `T_DOWN idx=0` with reason `floor`, followed by `T_DOWN idx=1` with reason `blocked_hud` in the same millisecond; at that point the joystick was active and tracking finger 0.
- A separate headless probe measured how many physics frames pass between `Input.parse_input_event()` and delivery: usually 1, occasionally 2.
- A headless probe confirmed that `Input.flush_buffered_events()` delivers the event immediately.

## Root cause

The press was not swallowed by a pad, a HUD control or the joystick. The synthetic event stayed queued and was delivered later, after check 26 had started its hold loop and marked the joystick as dropped. Why delivery was delayed in those windowed runs was not established. The failure could not be reproduced headless, so the fix is based on these logs.

## Fix

Flushing the input buffer right after each synthetic event delivers it before the test continues, so the checks that follow see the resulting state. The game code was not changed.

## Files touched

- `tests/touchtest.gd`
- `docs/testing.md`, `docs/AGENT_CONTEXT.md`, `.agents/skills/run-tests/SKILL.md`

## How to test (headless)

```text
godot --headless --path . --script tests/touchtest.gd
```

Run it several times to check stability.

## Results

After the fix, all suites run headless:

| Suite | Result |
| --- | --- |
| Load check | No errors |
| `feature_audit` | `passed=51 failed=0 total=51` |
| `upgrade_audit` | `passed=140 failed=0 total=140` |
| `economy_sim` | `SIM_TOTAL_HOURS=53.03` |
| `flowtest` | `passed=27 failed=0 total=27` |
| `menu_test` | `passed=16 failed=0 total=16` |
| `touchtest` | `passed=26 failed=0 total=26` in 6 of 6 runs, plus 4 of 4 right after the edit |
| `profile_upgraded` | `avg_ms=8.33 p95_ms=8.36 worst_ms=8.37 draw_calls=0` (headless dummy renderer) |
