# Task 017 — Stage 1: عربية الفول, Hara corner

Implementation: `d789ea6`. Reference: `docs/design/env-redesign-final/stage1_hara_approved.jpg`.

## Scene and gameplay

- Replaced the straight limestone frontage and café furniture with perpendicular brick and plaster storefronts, shish shutters, iron balconies, AC units, dish, lamp, alley, flags, bulbs and a brass fanous. The tiled pavement has two black-and-white curb runs joined by a chamfer, with a tuk-tuk on the asphalt.
- The bakery has a raised shutter, lit oven and flour sacks. Its bread rack and pickup zone now sit on the wooden counter. The cart is turned toward the street; its boards, moving lid, tray and interaction zones turn with it. The right station has an aproned cook and a large oil pan with the animated frying batch in the center.
- The former six dining places are standing spots. Customers still order, eat, pay and leave; cash lands on the pavement. Only the front order bubble is shown on Stage 1.
- Stage 1 data defines four purchases, not two. Two insets share them in pairs: bakery speed then production speed, capacity then transformation. The second purchase appears after the first is completed and the player leaves its radius. This changes simultaneous availability but preserves the four IDs, prices, payment code and saved progress. No economy or unlock-pad asset edits.

## Problems and fixes

- The 1024×768 reference cannot fill 540×960 without cropping or stretching. The two projected curb directions have slopes near ±0.5, so the orthographic camera uses azimuth −45°, elevation 30°, size 22.6. Extra portrait height shows the upper floors and road. Colliders follow the curb cut, screen edges and station footprints.
- Side-by-side review exposed an obscured laundry sign, clipped tuk-tuk and overlit loaves. The awning was shortened and lifted, the vehicle moved along the curb, and the oven light range reduced. Sign text uses the existing Lalezar font and measured multiline bounds, facing outward from each storefront.
- The initial checkout lacked the generated Godot class and font cache. A temporary project imported the existing fonts, icon and builder class headlessly; only generated cache data went into `.godot/`.
- Static paint and small light sources receive separate batches with shadow casting disabled. The fire and fanous use two short-range, shadowless lights; the halos share one additive MultiMesh. The shop sun orientation and settings are restored on leaving Stage 1.

## Files

- `scripts/world/`: `hara_corner.gd`, `hara_weather.gdshader`, `env_tiers.gd`, `stage1_world.gd`, `stage_layouts.gd`.
- `scripts/loop/`: `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd`, `loop.gd`, `customer.gd`, `customer_manager.gd`.
- `scripts/pads/pad_manager.gd`, `tools/capture_world.gd`, `tests/stage1_hara.gd`, this document and `docs/tasks/README.md`.

## Verification

Use Godot 4.8 with a fresh user data directory. The test refuses to replace an existing save and removes its own test save after the transformation.

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Load: exit 0, no errors. No pre-existing `tests/` scripts were present in this checkout. The new suite passed twice: `HARA_SUMMARY passed=50 failed=0 total=50`. It sweeps the player's collision shape along station and pad routes, checks live pickups, assembly, service, payment, pad handoff and Stage 2 restoration.

The headless driver has no GPU output. For the review image, `tools/capture_world.gd` ran on Vulkan Forward Mobile embedded in a hidden Windows parent at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t017`, `CAPTURE_FRAMES=160` and `--fixed-fps 60`. Outputs: `logs/captures/t017_stage_01.png` and `logs/captures/t017_compare.png` (reference left, game right).

```text
VIEWPORT stage=1 visible_primitives=41344 shadow_primitives=41808 draws=53
TRIS stage=1 total=35330 Matte=12720 Metal=5728 Glass=12 Paint=16048 Filaments=822
TRIS_WITH_MM stage=1 static=35330 mm=34 combined=35364
```

The static count covers generated world meshes and halo instances. The visible pass includes characters and other runtime geometry; shadow submissions are separate. These counts are from a desktop RTX 3060 Laptop GPU, not an Android frame-rate measurement.
