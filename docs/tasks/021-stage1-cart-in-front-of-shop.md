# Task 021 — Stage 1 cart in front of the laundry

Ahmed marked the sidewalk in front of the green shutter of «مكوجي الأمانة» and asked for the foul cart to stand there, on the same line as that shop and the taameya station. The fryer, wall-sign words, bakery, camera, lighting, and the rest of the hara stay as they were.

## Changes

- The foul cart moves from `(1.04, -2.25)` to `(2.45, 0.96)`. World z `0.96` is the laundry frame origin: the facade is `Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(4.25, 0, 0.96))`, so the shutter (local x = 0) is centered at world z `0.96`. World x `2.45` keeps the cart on the right sidewalk, in front of that shutter and a little closer to the shop wall than the taameya pan at x `2.10`. The cart body stays clear of the shutter, the laundry sign, the fryer at `(2.10, 4.58)`, its cook, the pole at `(3.66, 3.72)`, and the customer spots.
- Yaw changes from `-0.31` to `-PI / 2`. The old yaw pointed the serving sign mostly toward +Z, along the laundry wall, and the cart's long axis would run into the shutter. The laundry front faces world -X, so `-PI / 2` turns the long side parallel to the shutter and the sign out toward the sidewalk.
- `cook_spot` stays the same distance in front of the sign. At the old yaw that offset was world `(-0.40, 1.24)`, about local `(0, 1.30)`. With the new yaw the same local offset is world `(-1.30, 0)`, so `cook_spot` is `(1.15, 0, 0.96)`. Applying the cart's world translation alone would have left the spot inside the cart body. Zone offsets `cart_compact_z` `1.30` and `cart_zone_spread` `0.86` are unchanged, so the bread, assembly, and tray rings stay on the serving side.
- The taameya fryer stays at `(2.10, 0, 4.58)` with pan scale `0.86`. The wall sign stays `الطعمية مية مية`.

## Files

- `scripts/world/stage_layouts.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

The hara suite refuses to run when `user://save.json` already exists. It was run with a temporary `APPDATA` directory so the existing save was left untouched.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load: exit 0, no script errors. Gameplay after the move: `HARA_SUMMARY passed=50 failed=0 total=50`. The player still reaches the bakery, cart zones, fryer, service spot, and all four pads.

The review image is `logs/captures/t021_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t021`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`. Captured after the final positions, in a hidden window.

```text
VIEWPORT stage=1 visible_primitives=41350 shadow_primitives=41808 draws=51
TRIS stage=1 total=35330 Matte=12720 Metal=5728 Glass=12 Paint=16048 Filaments=822
TRIS_WITH_MM stage=1 static=35330 mm=34 combined=35364
```
