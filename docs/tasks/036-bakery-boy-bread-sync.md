# Task 036 — Bakery boy bread sync

The old bread lane moved inventory independently of «صبي فرن». His board showed six loaves regardless of the load, and five permanent display loaves remained on the hara table even when the oven was empty. The indoor bakery also had two scenery racks with twelve fixed loaves.

## Stock and visuals
- `scripts/helpers/bakery_boy.gd` picks up at the oven endpoint on the existing route in Stages 3–10. The bakery removes at most six loaves, bounded by stock and free counter space. With no stock or space the boy waits. The returned quantity is both the carried count and the visible instance count on the wooden board. At the shop endpoint the entire load enters the bread buffer and the board empties in the same physics tick.
- `scripts/loop/bakery_station.gd`, `scripts/loop/loop_meshes.gd`, `scripts/world/hara_corner.gd` and `scripts/world/env_tiers.gd` replace fixed display bread with one pooled loaf per stock unit. The rack grows past the old twelve-loaf limit. The indoor worktop spreads loaves across separate cells instead of overlapping stacks.
- `scripts/loop/cooking_station.gd` reserves the board's capacity against player and helper deposits and expands the counter display for upgrades. `scripts/helpers/helper_worker.gd` lets the shop boy finish existing loads but leaves new bread runs to the bakery boy while present. Manager bread boosts replenish the bakery. Manual pickups still remove actual stock and update the player's stack.
- `scripts/helpers/conveyor_belt.gd` retains the legacy ID and level 2+ taameya simulation only. In-flight bread reports the runner's actual load. `scripts/helpers/helper_manager.gd` applies helper levels to trip speed. Layout changes retain the load; retiring the runner returns it to the bakery. No belts, new save fields or changes to the progress bars.

## Headless verification
`tests/stage1_hara.gd` checks a full pickup and the live round trip. `tests/upgrades_tab_test.gd` isolates transfers across all eight working layouts, including empty waits, loads of 1–6, a 30-loaf oven, competing deposits, exact delivery, counter visuals, manager production and empty returns.

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --headless --path . --quit
foreach ($suite in 'stage1_hara','upgrades_tab_test') {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
}
```

Godot 4.8 load exited 0.

```text
HARA_SUMMARY passed=134 failed=0 total=134
UPGRADES_TAB_SUMMARY passed=461 failed=0 total=461
```

## Renderer captures
`tools/capture_small_shop.gd -- --bread-sync` waits for the stage art to settle, pauses unrelated production and steps the real runner through pickup. The initial indoor close-up revealed permanent loaves overlapping the live worktop. Removing the decorative racks left only the station's inventory. The outdoor camera angle keeps «فرن الحاج سيد» readable.

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --path . --position 30000,30000 --resolution 900x1100 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --quit-after 360 --script tools/capture_small_shop.gd -- --bread-sync
```

Visually counted in the local PNGs under `logs/captures/`:

| Capture | Stage | Oven | Tray |
| --- | ---: | ---: | ---: |
| `t036_before_pickup.png` | 3 | 8 | 0 |
| `t036_after_pickup.png` | 3 | 2 | 6 |
| `t036_partial_or_return.png` | 3 | 0 | 3 |
| `t036_indoor_after_pickup.png` | 4 | 2 | 6 |
