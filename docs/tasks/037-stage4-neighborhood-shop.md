# Task 037 — Stage 4 neighborhood shop

Stage 4 («محل الحي») uses the cutaway in `design/05-gameplay-stage4.png`. It retains the medium shop footprint and entrance but no longer builds Stage 5's six-room kitchen.

## World and service
- `scripts/world/stage_layouts.gd`, `scripts/world/stage1_world.gd` and `scripts/world/neighborhood_shop.gd` give Stage 4 its own work areas, collision, lighting and batched scenery. The Cairo facade has shuttered balconies, AC units, a dish and festoon lights. The dining room has patterned cement tiles, a bordered kilim, eight octagonal tables, 32 seats and a wooden balustrade. A lamp, bench, produce stand, cat and yellow-roofed tuk-tuk frame the entrance.
- The back-left brick oven, sacks and bread table face the prep bench. Three brass ful pots sit on the back-right hearth. Taameya is active beside an empty potato bay; the front-right stove is «محطة البيض». There is no second oven or pickles room. The service pot, glass display and server are at the left front.
- `scripts/loop/bakery_station.gd`, `scripts/loop/loop.gd` and `scripts/helpers/bakery_boy.gd` fit the live loaf pool to the wooden table and route the runner around the prep bench to the staff side of the counter. No scenery loaves, extra inventory, belt meshes or ground purchases are needed.
- `scripts/loop/extra_station.gd`, `scripts/loop/customer_manager.gd` and `scripts/loop/customer.gd` keep later branches' pickles and platters out of the shop and its orders, even on revisits. Initial customers queue at the display, arrivals use the center aisle and only the front order shows a bubble. The existing upgrade requirements remain potato (435), waiter (870) and egg (1,740), then 3,480 for Stage 5. No economy or save changes.
- `scripts/world/camera_rig.gd` honors the shop's minimum framing width on tall screens. `docs/tasks/README.md` indexes this task.

## Headless verification
`tests/stage1_hara.gd` checks framing, station placement, seats, server, queue, the walk to the fryer, both pickups and counter service. `tests/upgrades_tab_test.gd` checks the meshes, pickup zones and colliders at every gate, legacy ownership, and six carried loaves with two left on the rack. It also checks all ten stages for belts and ground pads, all nine progress gates and the hidden Stage 10 bar.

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
HARA_SUMMARY passed=144 failed=0 total=144
UPGRADES_TAB_SUMMARY passed=489 failed=0 total=489
```

## Renderer comparison
`tools/capture_small_shop.gd` enters through the normal Stage 3 transform because a debug jump would pre-unlock both stations. The capture uses a separate save and the off-desktop Vulkan Mobile renderer.

```powershell
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --path . --position 30000,30000 --resolution 478x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --quit-after 1100 --script tools/capture_small_shop.gd -- --neighborhood
} finally { $env:APPDATA = $original }
```

The first render showed a partially covered fryer sign, permanent pickup rings and overlapping orders across the glass. Moving the sign to the pan front, separating the stove plaque, showing only active pickup markers and reducing the queue to one order bubble cleared those overlaps. Checked the portrait framing at 576×1024 and 478×1024 against the reference. Final full frames under ignored `logs/captures/`:

| File | Visible state |
| --- | --- |
| `t037_stage_04_before.png` | 0 / 3, taameya active, both tiled bays empty and locked |
| `t037_upgrades_tab.png` | 1 / 3 on both bars, potato purchased, waiter and egg available, transform disabled |
| `t037_stage_04_after.png` | 2 / 3, both appliances active, four loaves on the rack and six on the moving board |
