# Task 025 — Stage 1 upgrade names back on the diamonds

Ahmed looked at `logs/captures/t024_stage_01.png` and said the upright plaques were a very bad shape. He wanted the three sidewalk labels back on the ground, the way they sit in `logs/captures/t023_stage_01.png` and `logs/captures/t022_stage_01.png`, and only the writing enlarged. The names (`فرن أسرع`, `تحضير أسرع`, `سعة أكبر`) and their prices (30, 120, 60) stay painted on the diamond pads. Customers stay in front of the foul cart, as in `12b259a`. Costs, pad positions, the cart, the fryer, the bakery, the bread counter, the wall sign `الطعمية مية مية`, and later stages are unchanged.

## Changes

- The Stage 1 sidewalk pads no longer draw a free-floating plaque at font scale 1. That was the pale card standing above each diamond. There is no card, billboard, or upright plaque on these three pads.
- Each name is one line, with the price and coin above it, in dark ink. There is no panel behind the words. The block is fitted to 0.80 of the diamond's screen box and centered on the pad, so it sits on the cream. The font is chosen for that box. Scale stays at 1 when the block already fits, and shrinks only when the laid-out block would leave the tile. `تحضير أسرع` is the longest name, so it sits lowest on its diamond and meets the lower edge.
- Other pads, including the Stage 1 transform label that replaces `سعة أكبر` after that purchase, keep the normal plaque and the normal font sizes. Costs are unchanged.

## Files

- `scripts/pads/unlock_pad.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

Task 024 turned scale off so a larger font would not be shrunk back to the old glyph size. At scale 1 the chip is a screen rectangle much taller than the diamond, which reads as a card standing on the street. Putting the same chip back on a ground quad, stretched to cancel the camera's foreshortening, made the letters blurry and easy to mirror. Drawing them as UI text with no panel, sized to the diamond, keeps the diamond look and makes the glyphs larger than the two-line plaque in task 023.

The diamond on the 540×960 shot is about 64×32 pixels. A name as long as `تحضير أسرع` cannot grow past that footprint and still stay on the cream. The fit uses that width, with the price on its own line, instead of the narrow three-line stack from task 023.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=51 failed=0 total=51`. The player still reaches the bakery, the cart zones, the fryer, the service spot beside the front buyer, and all four pads. The front order is served, the queue advances, the served customer does not stop to eat, and the payment is collected on the sidewalk point.

The review image is `logs/captures/t025_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t025`, `CAPTURE_FRAMES=280`, and `--fixed-fps 60`. Captured after the final label fit, in a window moved off the desktop. Three customers stand on the sidewalk in front of the cart. The wall sign still reads `الطعمية مية مية` and has no flower. The three diamonds show `فرن أسرع` / 30, `تحضير أسرع` / 120, and `سعة أكبر` / 60, drawn on the cream, not on upright cards. The letters are larger than the stacked plaque in `t023_stage_01.png`.

```text
VIEWPORT stage=1 visible_primitives=41312 shadow_primitives=41552 draws=53
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Triangle counts match task 022. This change does not add or remove world mesh.
