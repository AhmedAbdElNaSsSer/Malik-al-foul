# Task 040 — Stage 5 «المطعم الشعبي»

Stage 5 uses the neighborhood cutaway from `b80b000` instead of the generic six-room interior. The reference is `design/06-gameplay-stage5.jpg`. Stage 4 keeps its original counter length, single bread deck, lighting and station layout. No economy or save-format changes.

## Layout and interactions

- `scripts/world/stage_layouts.gd` and `scripts/world/stage1_world.gd` route Stage 5 to the neighborhood kitchen, lighting, furniture and collisions. The service counter extends 0.90 m to the right. Its collision covers the extension in both states, so no extra station collider protrudes into the aisle.
- `scripts/world/neighborhood_shop.gd` leaves the wood bare until `unlock_pickles`. On purchase the world rebuild adds two glass jars and four ceramic bowls beside the sneeze guard. Stage 5 also adds mosaic backsplashes and arch trim, woven baskets beside the cupboard, a second bread shelf, lit wooden side fences, sidewalk flowers and stone paving. The steel taameya station, potato fryer, egg grill, three-pot hearth, eight tables and kilim use the existing shop builders.
- `scripts/loop/loop.gd`, `scripts/loop/extra_station.gd` and `scripts/loop/customer_manager.gd` use the staff-side pickup at `(0.02, 0, 0.52)` and the existing serving point at `(-1.03, 0, 0.52)`. The default pickup radii overlapped the narrow entrance. The Stage 5 egg and pickle zones now leave the path from spawn clear. The queue stays on the terrace, and later platter ownership cannot create an unavailable order. The hidden discard point remains at `(0, 0, -4.84)`.
- `scripts/loop/bakery_station.gd` distributes real inventory between both shelves. `scripts/helpers/bakery_boy.gd` uses the Stage 4 route around the prep bench. Both managers stand off the route near their stations.

## Headless verification

`tests/stage1_hara.gd` checks the aisle, pickup, manual pickle sale, manager positions and production boosts, live bread on both decks and discard between the baskets. `tests/upgrades_tab_test.gd` probes the baked geometry above the counter as well as station visibility, zone registration and manager hires. The drawer run checks both progress bars at 0/3 through 3/3 and gates `stage_5_transform` on `unlock_pickles`, `unlock_manager_bakery` and `unlock_manager_cart`.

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
HARA_SUMMARY passed=181 failed=0 total=181
UPGRADES_TAB_SUMMARY passed=580 failed=0 total=580
```

## Portrait comparison

`tools/capture_small_shop.gd --restaurant` enters via normal transformations, upgrades bakery capacity and uses the drawer to buy all three Stage 5 upgrades. The off-desktop Vulkan run uses the gameplay camera with the HUD hidden.

```powershell
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --path . --position 30000,30000 --resolution 576x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --quit-after 1200 --script tools/capture_small_shop.gd -- --restaurant
} finally { $env:APPDATA = $original }
```

The first comparison showed faint fence bulbs, a square-looking backsplash and a flat road. Moving the glow in front of the bulbs, revising the star pattern and adding stone paving brought the portrait closer to the reference. Both final 576×1024 frames were inspected:

- `logs/captures/t040_stage_05_before.png` — clear wood to the right of the glass, both tiled arches and both light strings visible.
- `logs/captures/t040_stage_05_after.png` — jars and bowls on the same wood, both managers present, 12 loaves on the rack and 6 on the moving board.
