# Task 028 — Stage 1 bottom entry and portrait lock

The old entrance projected onto the left upgrade diamond, and the queue extended right toward the fryer. In `scripts/world/stage_layouts.gd`, Stage 1 now starts at the bottom-left curb and queues along the incoming path. The serve zone is beside the front buyer. The exit follows a separate lane past the bottom curb and continues until the whole character is offscreen.

`scripts/loop/customer_manager.gd` staggers arrivals at one spawn point. `scripts/loop/customer.gd` keeps the remaining approach when the queue advances. Buyers face the cart and leave cash on the front tile, 0.40 m clear of the next buyer's feet so it stays visible. Stations, pads, signs and later stages are unchanged.

Portrait was already fixed: `display/window/handheld/orientation=1` in `project.godot`, no startup override, and `aapt dump xmltree` on the local Android debug export showed `GodotApp` with `android:screenOrientation=0x1` (portrait), no `WRITE_SETTINGS`. No sensor request or settings change was needed.

## Verification
With fresh `APPDATA` directories:

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load exited 0. `HARA_SUMMARY passed=63 failed=0 total=63`. No old expectations changed. `tests/stage1_hara.gd` adds checks for portrait, projected entry, approach, queue, front, cash and exit.

Reviewed `logs/captures/t028_entry.png` (frame 40) and `t028_stage_01.png` from `tools/capture_world.gd` with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t028`, `CAPTURE_FRAMES=280`, Vulkan Mobile, 478×1024, fixed 60 fps, off desktop. The curb projects to (51, 739); the queue stands at (264, 595), (233, 621), (202, 647). A post-sale capture confirmed visible cash beside the front buyer and the departing customer crossing the lower curb.
