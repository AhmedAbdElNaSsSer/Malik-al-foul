# Task 027 — Stage 1 customers stand at the arrow end and face the cart

Ahmed marked the Stage 1 sidewalk again. Customers enter from the bottom, at the start of the inward arrow, and stand at the end of that arrow, on the sidewalk directly in front of the foul cart. While they walk in and while they wait, they face the cart. After the sale they walk back out along the outward arrow and leave the street. They do not stop to eat. The money stays on the sidewalk where they were standing, in front of the cart. It does not drop on the asphalt, and it does not drop at the old payment point further down the sidewalk.

The standing row was already that arrow end: `(-1.15, 0, 2.42)`, `(-0.26, 0, 3.45)`, and `(0.65, 0, 4.46)`. Those slots were left in place. The cart, the fryer, the bakery, the bread counter, and the three diamond pads were not moved. The wall sign still reads `الطعمية مية مية` and has no flower. Later stages are unchanged.

## Changes

- Stage 1 `counter_yaw` now points from the front slot at the cart. Each customer uses their own slot-to-cart yaw, so the whole queue looks at the cart. On the walk in, Stage 1 customers keep looking at the cart instead of turning along a side step. Walking out still faces the exit.
- The bottom entrance is unchanged: `street_entry` `(-6.88, 0, 4.52)` and the inward `entry_path`. Opening customers still walk in from that curb. Nobody is placed on a slot.
- After the sale, cash is spawned on the sidewalk 0.48 m from the customer's feet toward the cart, at y `0.14`. For the front slot that is about `(-0.71, 0.14, 2.24)`. `sidewalk_payment` is now the front standing tile `(-1.15, 0.14, 2.42)`. The old point `(-4.65, 0.14, 3.58)` remains only as a waypoint on the way out. The exit still runs along the outward sidewalk to `street_exit` `(-8.70, 0, 4.72)`.
- The 0.48 m step is there so the stack sits on the open tile in front of the cart. A stack exactly on the feet is hidden when the next customer steps into that slot.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/loop/customer_manager.gd`
- `scripts/loop/customer.gd`
- `tests/stage1_hara.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

`tests/stage1_hara.gd` collected by walking to `sidewalk_payment`, which was the old lower sidewalk point. It now expects the player to still be beside the standing tile when the notes appear, and it expects the cash to be collected there. Two Stage 1 checks were added: the front customer is waiting after the opening walk, and that customer's yaw faces the cart (within 0.45 rad). The suite total went from 51 to 54.

A stack placed exactly on the standing coordinates was covered by the next customer in line. The drop was moved 0.48 m toward the cart, still on that sidewalk tile.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=54 failed=0 total=54`. The new facing check passed. The served customer does not stop to eat, the queue advances, and the payment is collected beside the standing place.

The entry image is `logs/captures/t027_entry.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t027`, `CAPTURE_FRAMES=10`, and `--fixed-fps 60`, in a window at `(-3200, -3200)`. Two customers are walking on the lower sidewalk, positions `(-4.20, 3.54)` and `(-4.86, 3.78)`, both `WALKING_TO_COUNTER`, yaws `1.940` and `1.938`. Those match the direction to the cart. They came from `street_entry` `(-6.88, 0, 4.52)`.

The review image is `logs/captures/t027_stage_01.png`, from the same script with `CAPTURE_FRAMES=280`. Three customers stand on the sidewalk in front of the cart:

- `(-1.15, 2.42)`, yaw `1.956`, order bubble, back of the head toward the camera
- `(-0.26, 3.45)`, yaw `2.314`
- `(0.65, 4.46)`, yaw `2.667`

Each yaw matches the direction from that slot to the cart. The wall sign still reads `الطعمية مية مية` and has no flower. The diamonds show `فرن أسرع` / 30, `تحضير أسرع` / 120, and `سعة أكبر` / 60, drawn on the cream.

A served customer was then sent out with the player left at the spawn, so the notes were not picked up. `logs/captures/t027_money.png` shows the green stack on the sidewalk in front of the cart, at `(-0.71, 0.14, 2.24)`, while the served customer is `WALKING_OUT` along the outward path. The cash HUD is still 0 in that frame.

```text
VIEWPORT stage=1 visible_primitives=41312 shadow_primitives=41552 draws=53
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Triangle counts match task 026. This change does not add or remove world mesh.
