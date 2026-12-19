# Task 038 — Stage 4 reference polish

`design/05-gameplay-stage4.png` shows a cutaway kitchen with no signs. Stage 4 now uses the fixtures themselves to distinguish work areas. Unpurchased stations leave only the shared floor, with no purchase markers or blocking walls.

## Changes
- `scripts/world/neighborhood_shop.gd` removes the four kitchen plaques and brass locks. Cream walls and a brick doorway enclose the bakery. Its oven, flour sacks and prep plates surround the existing live bread table. The middle arch opens onto a small wood shelf; its lower cupboard conceals the discard bin while retaining the interaction. The stone hearth has four arched fires below a bowl and three lidded brass pots.
- The round taameya cauldron stands on terracotta tiles. `unlock_potato` adds the steel fryer, wire basket and tray of fries. `unlock_egg` adds both patterned half-walls, a broad skillet and two pans on a double burner. The service counter has a larger pot, spice jars and colorful trays under glass. The eight tables, kilim, street furniture, sidewalk chalkboard, cat and tuk-tuk frame the shop.
- `scripts/world/stage_layouts.gd` and `scripts/world/stage1_world.gd` align the camera, warm lighting, server, pickup spots and colliders. `scripts/loop/extra_station.gd` keeps production and pickup active on purchase but suppresses the generic models only in Stage 4. No save fields, purchase prices or bread transfer logic changed.
- `tests/stage1_hara.gd` checks the partition, ceramic fronts, arrival and pickup access. `tests/upgrades_tab_test.gd` checks label absence, vertices above each floor in the static batches, station visibility, pickup zones, collision, legacy potato-only ownership and egg-first purchases. The runner check conserves eight loaves through pickup and delivery (six on the board, two left on the rack). The suites also cover belt-free transfers, disabled ground pads, Stage 1–9 progress and the hidden Stage 10 bar.

## Headless verification

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --quit
    foreach ($suite in 'stage1_hara','upgrades_tab_test') {
        $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
        & $godot --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
    }
} finally { $env:APPDATA = $original }
```

Godot 4.8 load and both suites exited 0.

```text
HARA_SUMMARY passed=147 failed=0 total=147
UPGRADES_TAB_SUMMARY passed=543 failed=0 total=543
```

## Renderer comparison

`tools/capture_small_shop.gd` enters through the normal Stage 3 transform, serves the initial arrivals, buys the two stations via the drawer and waits for a loaded bakery trip. The first pass obscured the hearth fires and prep plates, and the player spawned within the egg pickup radius. Moving the hearth back and up, lowering the bakery partition, separating the fryer and adjusting the pickup and spawn positions cleared those overlaps.

```powershell
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --path . --position 30000,30000 --resolution 576x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --quit-after 1200 --script tools/capture_small_shop.gd -- --neighborhood
} finally { $env:APPDATA = $original }
```

Full-frame Vulkan Mobile captures compared against the reference, under ignored `logs/captures/`:

- `t038_stage_04_before.png`: 0 / 3, bare terracotta beside the cauldron and bare cream tile in front.
- `t038_stage_04_after.png`: 2 / 3, both appliances and the egg walls in place, four real loaves on the rack and six on the runner's board.
