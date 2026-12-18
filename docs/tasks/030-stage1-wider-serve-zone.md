# Task 030 — Stage 1 wider serve zone

`scripts/world/stage_layouts.gd` defines a Stage 1 sidewalk polygon spanning both wheels and extending past the plates, with a cutout for the queue. In `scripts/loop/loop.gd`, carrying the front buyer's item gives serving priority inside it. Otherwise the original 0.46 m focus keeps nearby cart tasks accessible. Other stages retain circular zone selection. No positions, customer behavior, payment rules or portrait settings changed.

`tests/stage1_hara.gd` replaces the 0.46 m circle-edge expectation with polygon clearance for all three slots and keeps the portrait target check. Waiting on the tray now sells during pickup, so the pickup-only step uses the outer side of the same tray zone. Inventory, exit and payment assertions are unchanged. New checks exercise sales at both wheels, all three plates and the outer sidewalk, and reject sales in the queue.

## Verification
Use fresh `APPDATA` directories:

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load exited 0. Four runs: `HARA_SUMMARY passed=80 failed=0 total=80`.

Reviewed `logs/captures/t030_stage_01.png` and `t030_serve.png` from `tools/capture_world.gd` and a temporary serving driver (Vulkan Mobile off desktop, 478×1024, fixed 60 fps, `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t030`, `CAPTURE_FRAMES=280`). The projected boundary covers the marked cart front while excluding the queue. At `(0.40, 0, 2.10)`, 0.93 m from the target, the order decreased with `counter_serve` active. The player stands at pixel (319, 620), separate from the first buyer at (264, 595).
