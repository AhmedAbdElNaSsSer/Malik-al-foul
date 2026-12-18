# Task 032 — Stage 2 hara and two-pot cart

Stage 2 now continues the outdoor «عربية الفول» scene. The cart in the reference occupies the same space as Stage 1, so the upgrade replaces the bread rack with a second brass ful pot instead of changing the footprint, camera or collision. Stage 3 is the first indoor shop.

## Changes and fixes
- `scripts/world/stage_layouts.gd` and `scripts/world/stage1_world.gd` route both stages through the hara layout, weathered surfaces, lighting and sidewalk collision. The server helper's Stage 2 home is the existing front service point. The wide serving polygon and its queue cutout are unchanged.
- `scripts/world/hara_corner.gd` and `scripts/loop/cooking_station.gd` share cart-local pot centers. The two pots are 1.44 m apart at the same height and depth. The first render showed empty prep boards and a canopy post across the right lid. Shifting the row slightly left and showing the smaller boards only when stocked keeps both pots readable. Stage 1 retains its rack and single pot.
- `scripts/loop/loop.gd` and `scripts/loop/customer_manager.gd` select compact stations and street service by layout. This prevents the old indoor stool fallback and a fourth buyer sharing the third slot. Buyers enter at the bottom curb, face the cart, pay on the front tile and leave below the frame.
- `data/economy.json` and `scripts/ui/hud.gd` use the cart name with badge `2` and a gold «ترقيات» button in Stage 2. Prices and purchase requirements are unchanged. Ground upgrades remain disabled.
- `tests/stage1_hara.gd` follows the drawer transition into Stage 2, checks the cart, HUD, service, payment, exit and food buffers, then verifies indoor restoration at Stage 3 and the return to Stage 1. `docs/tasks/README.md` indexes this task.

## Headless checks
Run each command with a fresh `APPDATA` directory to isolate saves.

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
Godot_v4.8-stable_win64_console.exe --headless --path . --quit
foreach ($suite in 'stage1_hara','upgrades_tab_test') {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    Godot_v4.8-stable_win64_console.exe --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
}
```

Load exited 0. Both suites in this checkout passed:

```text
HARA_SUMMARY passed=100 failed=0 total=100
UPGRADES_TAB_SUMMARY passed=102 failed=0 total=102
```

## Visual verification
`tools/capture_world.gd` ran off desktop with Vulkan Mobile, 464×1024, fixed 60 fps, `CAPTURE_STAGES=1,2`, `CAPTURE_PREFIX=t032`, `CAPTURE_FRAMES=280`. Compared `logs/captures/t032_stage_01.png` and `logs/captures/t032_stage_02.png` against `ahmed_stage2_approved.png`. Both show the same portrait alley, bunting, lantern, shutters, shop signs, curb and tuk-tuk. The white-clad figure with the order bubble is the front buyer and remains visible at the cart's left front. Stage 2 shows the two pots in one row, readable Arabic, Latin badge `2`, the yellow upgrades button on the right and no ground diamonds, tables or rugs.
