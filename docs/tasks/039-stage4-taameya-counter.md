# Task 039 — Stage 4 taameya counter

Stage 4 now has two matching commercial fryers. Only the taameya station changed appearance; the potato and egg bays still stay empty until purchased.

- `scripts/world/neighborhood_shop.gd` replaces the freestanding cauldron and pedestal with a steel cabinet using the potato fryer's worktop, rear lip and front knobs. The taameya top has a round steel basin, amber oil, golden-green patties and a ribbed side drainer. Both tops are 0.87 m high and 1.22 m deep. The narrower 1.76 m taameya top leaves 0.07 m between the units.
- `scripts/world/stage_layouts.gd` moves only the Stage 4 taameya origin to floor level at the potato fryer's depth. Its standing spot stays at `(0.97, 0, -1.43)`. The live station, production, helper routes, save format and other stage layouts are unchanged.
- `tests/stage1_hara.gd` checks the approach, active pickup zone, live patties, stack increase and blocked entry into the cabinet. `tests/upgrades_tab_test.gd` checks both front worktop corners and the absence of the pedestal across unlock and legacy save states. Initially the arrival animation lowered the pan rim into the pedestal probe. Transforming shop-space bounds with `GeneratedArt` keeps the checks aligned during the animation.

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
HARA_SUMMARY passed=152 failed=0 total=152
UPGRADES_TAB_SUMMARY passed=555 failed=0 total=555
```

## Full-frame render

`tools/capture_small_shop.gd --taameya-counter` uses the neighborhood transition and drawer purchases to capture only the unlocked shop.

```powershell
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --path . --position 30000,30000 --resolution 576x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --quit-after 1200 --script tools/capture_small_shop.gd -- --taameya-counter
} finally { $env:APPDATA = $original }
```

Visual inspection of `logs/captures/t039_stage_04_taameya.png` confirmed the two aligned steel cabinets, inset pan and side tray, with no black pedestal. Both potato and egg are visible and the bakery boy crosses the open aisle with six loaves on the board.
