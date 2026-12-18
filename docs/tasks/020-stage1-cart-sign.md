# Task 020 — Stage 1 cart in front of the taameya wall sign

Ahmed's review of the cart-and-fryer screenshot asked for two changes only. The fryer, camera, lighting, and the rest of the hara stay as they were.

## Changes

- The foul cart moves from `(-0.78, -0.15)` to `(1.04, -2.25)`. That x is the wall sign's center: the bakery facade sits at `(-1.9, 0, -4.25)` and the sign is at local `(2.94, 2.15, 0.14)`, so the sign is at world x `1.04`. The cart's z matches `bakery_pos` `(-2.9, 0, -2.25)`, so the cart and the bread counter share one depth line, with the cart in front of the sign. `cook_spot` moves by the same offset, from `(-1.18, 1.09)` to `(0.64, -1.01)`. Yaw stays `-0.31`. The cart zone offsets stay the same, so the interaction stays with the cart.
- The taameya fryer stays at `(2.10, 0, 4.58)` with pan scale `0.86`.
- The wall sign keeps its place, size, and colors. Its words change from `صباح الفل` to `الطعمية مية مية`, broken as `الطعمية` over `مية مية` so the tall board still holds two lines. The same Lalezar `Label3D` path used by the other storefront signs shapes the Arabic right to left.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/world/hara_corner.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

The hara suite refuses to run when `user://save.json` already exists. It was run with a temporary `APPDATA` directory so the existing save was left untouched.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load: exit 0, no script errors. Gameplay after the move: `HARA_SUMMARY passed=50 failed=0 total=50`. The player still reaches the bakery, cart zones, fryer, service spot, and all four pads.

The review image is `logs/captures/t020_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t020`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`. Captured after the final positions, in a hidden window.

```text
VIEWPORT stage=1 visible_primitives=41350 shadow_primitives=41808 draws=51
TRIS stage=1 total=35330 Matte=12720 Metal=5728 Glass=12 Paint=16048 Filaments=822
TRIS_WITH_MM stage=1 static=35330 mm=34 combined=35364
```
