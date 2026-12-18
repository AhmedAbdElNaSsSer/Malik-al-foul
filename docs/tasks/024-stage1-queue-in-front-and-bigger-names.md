# Task 024 — Stage 1 queue in front of the cart, readable upgrade names

Ahmed looked at `logs/captures/t023_stage_01.png` and asked for two changes. The three sidewalk names and prices were still too small to read on the normal 540×960 shot. The customers stood in a diagonal file on the lower-left sidewalk instead of in front of the foul cart. The cart, fryer, bakery, bread counter, pad positions, costs, diamond tiles, and the wall sign stay as they were. Later stages are unchanged.

## Changes

- Stage 1 `counter_slots` are the standing places used before `7e0bde2`: `(-1.15, 0, 2.42)`, `(-0.26, 0, 3.45)`, and `(0.65, 0, 4.46)`. That row is on the sidewalk directly in front of the cart. `counter_serve_spot` is `(-1.65, 0, 2.22)` and `counter_yaw` is `-2.84`, the pair that belonged with that row, so the player still reaches the front buyer.
- Entry and exit are the task 023 path. Customers still spawn at `street_entry` `(-6.60, 0, 1.50)` and walk the inward sidewalk waypoint. After the sale they follow `exit_path` through `sidewalk_payment` `(-4.65, 0.14, 3.58)` to `street_exit` `(-8.70, 0, 4.72)`. They do not stop to eat. Cash is still dropped on that sidewalk point.
- The three Stage 1 sidewalk names (`فرن أسرع`, `تحضير أسرع`, `سعة أكبر`) are one line at 46 px, and the prices are 38 px. The chip is no longer scaled down to the diamond, which was cancelling the larger font from task 023 and leaving the glyphs a few pixels tall. Each plaque is nudged a few layout pixels so it stays on its own pad: production up-left, capacity down-right, bakery down-left. The letters use the dark ink even while the plaque is still the unpaid grey, so the opening shot can be read. Costs are unchanged. The stage-transform label, which shares the capacity diamond after that purchase, keeps the normal size.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/pads/unlock_pad.gd`
- this document and `docs/tasks/README.md`

`scripts/loop/customer_manager.gd` already takes the queue, the entry path, and the exit path from the layout, so it did not need an edit.

## Problems and fixes

Task 023 raised the name font to 34 px and filled 0.97 of the diamond. The chip is then scaled to that screen footprint, so a larger font only made a taller plaque. The glyphs stayed about the size of the tile, which is too small at 540×960. Drawing these three labels at scale 1, with the sizes above, makes the letters themselves larger. The two close plaques (`تحضير أسرع` and `سعة أكبر`) were pushed apart on screen so the bigger text does not land on the neighbor or on the customers.

`tests/stage1_hara.gd` does not hardcode the diagonal slots from `7e0bde2`. It serves at `get_counter_serve_spot()` and collects at `sidewalk_payment`. Those checks still pass with the restored standing place, so the suite was not edited.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=51 failed=0 total=51`. The player still reaches the bakery, the cart zones, the fryer, the service spot beside the front buyer, and all four pads. The front order is served, the queue advances, the served customer does not stop to eat, and the payment is collected on the sidewalk point.

The review image is `logs/captures/t024_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t024`, `CAPTURE_FRAMES=280`, and `--fixed-fps 60`. The extra settle frames let the walk from the lower-left curb reach the cart. Captured after the final queue and label sizes, in a window moved off the desktop. Three customers stand on the sidewalk in front of the cart, the front one facing the stall with an order bubble. The wall sign still reads `الطعمية مية مية` and has no flower. At that size, without zooming, the three plaques read `فرن أسرع` / 30, `تحضير أسرع` / 120, and `سعة أكبر` / 60. The plaques sit on their own diamonds and do not cover the customers or the neighboring pad.

```text
VIEWPORT stage=1 visible_primitives=41312 shadow_primitives=41552 draws=53
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Triangle counts match task 022. This change does not add or remove world mesh.
