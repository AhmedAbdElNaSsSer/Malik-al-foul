# Task 023 — Stage 1 customer entry, exit, and larger upgrade names

Ahmed marked the Stage 1 phone screenshot: customers come in from the lower-left sidewalk, on the street side of the curb, and walk up that line toward the cart. They stand on that line and buy from the front place. After the sale they follow the outward line, leave the money on the far end of the sidewalk, and walk away. They do not stop to eat. The three sidewalk upgrade names were too small to read. The cart, fryer, bakery, bread counter, pad positions, costs, and the wall sign stay as they were. Later stages are unchanged.

## Changes

- Stage 1 `street_entry` is `(-6.60, 0, 1.50)`, on the sidewalk just inside the lower-left curb. Walkers follow `entry_path` onto the queue. The queue is three places on that same line, spaced about 2 m apart: the front buyer at `(-1.61, 0, 0.44)`, then `(-3.62, 0, 0.86)` and `(-5.62, 0, 1.29)` back toward the curb. They are not the old row across the cart front. `counter_serve_spot` is `(-1.20, 0, 1.58)`, beside the front buyer, so the player can still serve.
- After the order is filled, a Stage 1 customer does not take a standing spot and does not wait out `eat_duration`. `leave_dropping_cash` walks `exit_path`: off the buy spot, along the outward sidewalk line, through `sidewalk_payment` at `(-4.65, 0.14, 3.58)`, then on to `street_exit` `(-8.70, 0, 4.72)`. Cash is emitted when the customer reaches the payment point. That point is on the tiles, short of the bakery-speed diamond and short of the asphalt. A few notes from the same sale sit within 0.25 m of it. The customer then keeps walking onto the street.
- Stage 1 no longer builds the six eat spots as stools. Later stages still sit, eat, and pay at their tables.
- The three Stage 1 sidewalk pads (`upgrade_bakery_speed`, `upgrade_production_speed`, `upgrade_capacity`) draw the name in two lines at 34 px and the price at 30 px, with a tighter margin, and the chip fills 0.97 of the diamond. Other pads keep the 22 px name and 28 px price. Costs are unchanged. When the right diamond switches to `stage_1_transform`, that label returns to the normal size.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/loop/customer.gd`
- `scripts/loop/customer_manager.gd`
- `scripts/pads/unlock_pad.gd`
- `tests/stage1_hara.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

A width cap of 148 px on the larger Arabic names did not wrap, so the plaques showed an ellipsis. The Stage 1 names are drawn as two explicit lines and are not trimmed.

The first queue spacing was about 1.2 m along the camera depth, so the three customers overlapped on screen. Spacing them by about 2 m puts a visible file from the curb up toward the cart.

`tests/stage1_hara.gd` expected six eat spots and collected cash at `standing_spots[0]` after the eat wait. Those checks assumed the old eat path. The suite now expects no eat stools, expects the served customer not to be in `SITTING_EATING`, and collects at `sidewalk_payment`. The new check makes the total 51.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=51 failed=0 total=51`. The player still reaches the bakery, the cart zones, the fryer, the service spot, and all four pads. The front order is served, the queue advances, the served customer does not stop to eat, and the payment is collected on the sidewalk point.

The review image is `logs/captures/t023_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t023`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`. Captured after the final path and label sizes, in a window moved off the desktop. Three customers stand on the entry line, the front one nearest the cart with an order bubble. The wall sign still reads `الطعمية مية مية` and has no flower. The three diamonds show `فرن أسرع` / 30, `تحضير أسرع` / 120, and `سعة أكبر` / 60.

```text
VIEWPORT stage=1 visible_primitives=41144 shadow_primitives=41384 draws=52
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Triangle counts match task 022. This change does not add or remove world mesh.
