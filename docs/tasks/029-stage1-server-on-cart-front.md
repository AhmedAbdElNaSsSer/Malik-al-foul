# Task 029 — Stage 1 server on the cart front

The old serve zone overlapped the queue. In `scripts/world/stage_layouts.gd`, Stage 1 now serves at `(1.00, 0, 1.39)`, just in front of the gap between assembly and the output tray. Reducing the radius from 1.35 m to 0.46 m keeps the whole zone clear of the first buyer. Customer paths, facing, payment, stations, pads, labels, portrait lock and later stages are unchanged.

## Verification
Run with fresh `APPDATA` directories:

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load exited 0. All 63 original checks passed without changing expectations. `tests/stage1_hara.gd` adds cart-front and portrait clearance checks: `HARA_SUMMARY passed=65 failed=0 total=65`.

Reviewed `logs/captures/t029_stage_01.png` and `t029_serve.png` from `tools/capture_world.gd` (Stage 1, prefix `t029`, 280 settle frames, Vulkan Mobile off desktop, 478×1024, fixed 60 fps). A temporary capture driver walked the player from the tray with sandwiches. The order dropped from 3 to 2 with `counter_serve` active. The white-capped player stands against the cart front, facing the first buyer and clear of all three customers.
