# Task 026 — Stage 1 customers enter from the bottom of the arrow

Ahmed marked the inward arrow on the Stage 1 screenshot. It starts at the bottom-left corner of the sidewalk, at the curb, and goes up toward the cart. He asked why people enter from the side instead of from the bottom, and then confirmed they should enter from the bottom, from the start of that arrow.

In `d3b03eb`, Stage 1 `street_entry` was `(-6.60, 0, 1.50)` and `entry_path` was `(-6.05, 0, 1.38)`. On the Stage 1 camera that point sits up the left curb, not at the bottom start of the arrow. The first customer was also placed on the front queue slot with `immediate=true`, so that customer never walked in. The queue, the exit, the cart, the fryer, the bakery, the bread counter, the pads, and the ground labels stay as they were. Later stages are unchanged.

## Changes

- Stage 1 `street_entry` is `(-6.88, 0, 4.52)`, on the sidewalk just inside the bottom-left curb corner. `entry_path` is that point, then `(-4.59, 0, 3.68)` on the line up toward the front of the queue. Customers appear there and walk up to the cart. They do not enter from the left curb.
- When Stage 1 starts, every customer walks in from that entrance, including the ones already present. Nobody is placed on a queue slot. A follower stands a short step toward the street, on the same line, so the file does not stack on one point. Later Stage 1 spawns use that back-step instead of a sideways offset. Later stages still place their first customer on the queue.
- The queue is unchanged: `(-1.15, 0, 2.42)`, `(-0.26, 0, 3.45)`, and `(0.65, 0, 4.46)`, with `counter_serve_spot` `(-1.65, 0, 2.22)`. After the sale they still follow `exit_path` through `sidewalk_payment` `(-4.65, 0.14, 3.58)` to `street_exit` `(-8.70, 0, 4.72)`. They do not stop to eat. The ground names stay on the diamonds.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/loop/customer_manager.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

`tests/stage1_hara.gd` reads the front customer after the opening 180 frames and serves at `get_counter_serve_spot()`. The walk from the new corner to the front slot finishes inside that wait, so the suite was not edited. It does not hardcode the old side entrance or the immediate placement.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=51 failed=0 total=51`. The player still reaches the bakery, the cart zones, the fryer, the service spot beside the front buyer, and all four pads. The front order is served, the queue advances, the served customer does not stop to eat, and the payment is collected on the sidewalk point.

The entry image is `logs/captures/t026_entry.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1` and `CAPTURE_PREFIX=t026`. The settle was kept short so the walk was still at the curb. Two customers are on the sidewalk at the bottom-left corner, just inside the curb, walking up toward the cart. Logged positions: `(-6.05, 0, 4.21)` and `(-6.70, 0, 4.46)`, both `WALKING_TO_COUNTER`, from `street_entry` `(-6.88, 0, 4.52)`.

The review image is `logs/captures/t026_stage_01.png`, from the same script with `CAPTURE_FRAMES=280` and `--fixed-fps 60`, in a window moved off the desktop. Three customers stand on the sidewalk in front of the cart, the front one at `(-1.15, 0, 2.42)` with an order bubble. The wall sign still reads `الطعمية مية مية` and has no flower. The three diamonds show `فرن أسرع` / 30, `تحضير أسرع` / 120, and `سعة أكبر` / 60, drawn on the cream.

```text
VIEWPORT stage=1 visible_primitives=41312 shadow_primitives=41552 draws=53
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Triangle counts match task 025. This change does not add or remove world mesh.
