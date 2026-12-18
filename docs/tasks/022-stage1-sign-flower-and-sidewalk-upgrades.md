# Task 022 — Stage 1 wall-sign flower and sidewalk upgrades

Ahmed asked to take the flower off the back-wall sign, then to put the three Stage 1 upgrades on the sidewalk: the bakery upgrade on the lower-left sidewalk in front of the bread counter, the whole-shop upgrade on the right curb diamond, and the taameya upgrade on the sidewalk beside the tuk-tuk. The cart, fryer, bakery, bread counter, sign words, costs, and unlock rules stay as they were.

## Changes

- The wall sign in `_bakery()` still reads `الطعمية\nمية مية` at `(2.94, 2.15, 0.14)`. The flower that was drawn just to its right, `_flower(Vector3(3.61, 1.86, 0.29))`, is gone. The two flowers on the cart sign `عم حسن\nفول وطعمية` stay. They are the `_flower` calls inside the cart, one on each side of that sign.
- Stage 1 had four purchases and two curb diamonds. Bakery speed and production speed shared the left inset. Capacity and the stage transform shared the right inset, and only the first of each pair was drawn. The three marked upgrades now each have their own pad:
  - `upgrade_bakery_speed` («فرن أسرع», 30) stays on the lower-left sidewalk at `(-6.12, 0, 3.78)`.
  - `upgrade_capacity` («سعة أكبر», 60) stays on the right curb diamond at `(-3.78, 0, 6.12)`. `stage_1_transform` still appears on that same diamond after capacity is bought and the player steps off it.
  - `upgrade_production_speed` («تحضير أسرع», 120) has its own pad at `(-2.40, 0, 4.20)`, on the sidewalk just beside the tuk-tuk and inboard of the right diamond.
- The floor diamonds in `hara_corner.gd` are drawn once per distinct pad position, so the new pad gets the same inset as the two curb pads and the shared right position is not drawn twice.
- `pad_manager.gd` keeps the bakery pad and the taameya pad visible on Stage 1. Capacity and the transform still swap on the right diamond, and the transform is not charged while the player is still standing on capacity.
- Two standing spots sat on the new pad. They move from `(-2.7, 4.18)` and `(-2.0, 4.95)` to `(-4.0, 3.5)` and `(-0.7, 4.9)`, still on the sidewalk and clear of the three pads, the queue, and the fryer cook. The other four standing spots are unchanged.

## Files

- `scripts/world/hara_corner.gd`
- `scripts/world/stage_layouts.gd`
- `scripts/pads/pad_manager.gd`
- `tests/stage1_hara.gd`
- this document and `docs/tasks/README.md`

## Problems and fixes

The sidewalk cell directly beside the tuk-tuk projects onto the tuk roof. The Stage 1 camera looks down at 30 degrees, and the vehicle sits just outside the curb, so a ground point next to it is covered by the body. A pad placed there reads as sitting on the tuk.

The open ground between the cart and the fryer is clear of the pan's collision box, but the pan is tall. The diamond and its label land on the pan and on the cook.

A pad near the counter serve spot `(-1.65, 2.22)` is inside the pad's 1.55 interact radius. Serving the queue then pays the taameya upgrade, and the hara check "no automatic second payment" fails.

The pad that stays on the sidewalk, off the tuk, off the asphalt, and off the fryer, cart, queue, and the other two diamonds is `(-2.40, 0, 4.20)`. It sits on the tiles between the queue and the right curb diamond, immediately left of the tuk-tuk. The two standing spots that occupied that tile were the ones moved.

## Verification

```text
godot --headless --path . --quit
godot --headless --path . --fixed-fps 60 --script tests/stage1_hara.gd
```

Both runs used a temporary `APPDATA` directory, because the hara suite refuses to start when `user://save.json` already exists. Load: exit 0, no script errors. Gameplay: `HARA_SUMMARY passed=50 failed=0 total=50`. At the start the bakery, capacity, and taameya pads are visible and the transform pad is hidden. The player still reaches the bakery, the cart zones, the fryer, the service spot, and all four pads, and buying one pad does not pay the next.

The review image is `logs/captures/t022_stage_01.png`, from `tools/capture_world.gd` on Vulkan Forward Mobile at 540×960 with `CAPTURE_STAGES=1`, `CAPTURE_PREFIX=t022`, `CAPTURE_FRAMES=160`, and `--fixed-fps 60`. Captured after the final positions, in a hidden window. The wall sign has no flower. The cart sign still has both flowers. The three diamonds read «فرن أسرع / 30», «تحضير أسرع / 120», and «سعة أكبر / 60».

```text
VIEWPORT stage=1 visible_primitives=41144 shadow_primitives=41384 draws=52
TRIS stage=1 total=35122 Matte=12684 Metal=5552 Glass=12 Paint=16052 Filaments=822
TRIS_WITH_MM stage=1 static=35122 mm=34 combined=35156
```

Task 021 was `total=35330`, `Matte=12720`, `Metal=5728`, `Paint=16048`. The flower leaves matte and metal triangles out. The extra sidewalk inset adds 4 paint triangles.
