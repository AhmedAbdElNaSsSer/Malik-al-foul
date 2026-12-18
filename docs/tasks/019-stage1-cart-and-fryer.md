# Task 019 — Stage 1 cart beside the bread, fryer in front of the pole

Ahmed's review of the spacing screenshot asked for two moves only. Camera, signs, lighting, fryer scale, and gameplay stay as they were.

## Changes

- The foul cart returns from `(-0.70, 0.48)` to `(-0.78, -0.15)`, beside the bread counter. `cook_spot` moves by the same offset, from `(-1.10, 1.72)` to `(-1.18, 1.09)`. Yaw and the cart zone offsets stay the same, so the cart interaction stays with the cart.
- The taameya fryer moves from `(2.08, 2.55)` to `(2.10, 4.58)`, toward the street and in front of the concrete pole whose foot is at `(3.66, 0, 3.72)`. The standing spot moves by the same offset, from `(0.53, 3.37)` to `(0.55, 5.40)`. The pan scale stays `0.86`. The fryer remains on the sidewalk, clear of the pole base and the asphalt.

## Files

- `scripts/world/stage_layouts.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

The first fryer placement, `(2.32, 5.02)`, sat in front of the pole, but the pan's right edge was clipped by the portrait frame. It was pulled to `(2.10, 4.58)` so the pan and cook stay on screen, still in front of the pole and on the sidewalk.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load: exit 0, no script errors. Gameplay after the final positions: `HARA_SUMMARY passed=50 failed=0 total=50`. The player still reaches the bakery, cart zones, fryer, service spot, and all four pads.

The review image is `logs/captures/t019_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t019`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`. Captured after the final positions.

```text
VIEWPORT stage=1 visible_primitives=41340 shadow_primitives=41808 draws=51
TRIS stage=1 total=35330 Matte=12720 Metal=5728 Glass=12 Paint=16048 Filaments=822
TRIS_WITH_MM stage=1 static=35330 mm=34 combined=35364
```
