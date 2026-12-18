# Task 018 — Stage 1 spacing between bread, cart, and fryer

Ahmed's phone review of Astra's Stage 1 asked for three spacing tweaks only. Camera, signs, lighting, and gameplay stay as they were.

## Changes

- The taameya fryer and its cook move from `(1.95, 1.45)` to `(2.08, 2.55)`, toward the `+Z` curb and away from the foul cart. The standing spot moves by the same offset, so the fryer zone stays beside the pan.
- The fryer mesh is scaled to `0.86`. The cook stays full size and sits on the smaller rim. The Stage 1 pan collider shrinks with the pan. The frying batch sits at `y = 0.96` so it remains in the oil.
- The foul cart moves from `(-0.78, -0.15)` to `(-0.70, 0.48)`, forward off the bread counter. Yaw and the cart interaction offsets are unchanged. The two curb pads stay where they were.

## Files

- `scripts/world/stage_layouts.gd`
- `scripts/world/hara_corner.gd`
- `scripts/world/stage1_world.gd`
- `scripts/loop/taameya_station.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

The first headless load had no generated class or font cache, so `LowPolyBuilder` failed to resolve. A headless import wrote that cache under `.godot/` and refreshed font `.import` files. Those generated files are not part of this change.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=50 failed=0 total=50`. The player still reaches the bakery, cart zones, fryer, service spot, and all four pads.

The review image is `logs/captures/t018_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t018`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`.

```text
VIEWPORT stage=1 visible_primitives=41340 shadow_primitives=41808 draws=51
TRIS stage=1 total=35330 Matte=12720 Metal=5728 Glass=12 Paint=16048 Filaments=822
TRIS_WITH_MM stage=1 static=35330 mm=34 combined=35364
```
