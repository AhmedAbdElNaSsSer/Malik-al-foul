# Task 034 — Stage 3 bakery boy

The diagonal conveyor cut across the shared hara. The small shop now shows «صبي فرن» walking between the bread table and the back of the counter, clear of the standing queue. He carries six baladi loaves on a wooden board toward the shop and brings the empty board back.

## Implementation and saves
- `data/economy.json` and `scripts/ui/upgrades_drawer.gd` use «صبي فرن» and «صبي فرن ينقل العيش السخن من الفرن للمحل». The original `unlock_conveyor` slot costs 175 and earns one of the three credits toward «محل الحي». The helper purchase shortcut still credits partial payments.
- `scripts/autoload/game.gd` keeps `helper_levels.conveyor` intact. If only the completed `unlock_conveyor` pad survives, loading restores level 1. No new save fields or second purchase are required.
- `scripts/helpers/conveyor_belt.gd` retains the existing automatic ingredient transfers and level scaling but builds no tracks, rollers or moving item meshes. `scripts/loop/guide_arrow.gd` hides the separate green guide while the Stage 3 runner is active.
- `scripts/helpers/helper_manager.gd` creates the runner only in Stage 3 with the upgrade owned. `scripts/helpers/helper_worker.gd` provides the shared rig, cream shirt, red apron and banded cap. `scripts/helpers/bakery_boy.gd` animates the curved route, turns, handoffs and board independently of inventory transfers. Stages 1 and 2 have no runner, even on branch revisits.

## Headless verification
Run the Godot 4.8 console from the worktree with a fresh save directory for each command:

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --headless --path . --quit
foreach ($suite in 'stage1_hara','upgrades_tab_test') {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
}
```

Load exited 0. `tests/stage1_hara.gd` checks the unlock, absence of belt geometry and arrow, loaded and empty legs, reload, worktop clearance and queue separation. The first clearance check caught a tray corner entering the bakery envelope on approach. Starting the lift earlier cleared it across the full cycle. `tests/upgrades_tab_test.gd` checks legacy helper-only and pad-only saves, branch visits, wording, cost and both progress bars.

```text
HARA_SUMMARY passed=127 failed=0 total=127
UPGRADES_TAB_SUMMARY passed=165 failed=0 total=165
```

## Renderer captures
`tools/capture_small_shop.gd` accepts `--bakery-boy` to capture the price before purchase and both trips after purchase. As in task 033, the framebuffer comes from Vulkan Mobile positioned off desktop:

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --path . --position 30000,30000 --resolution 478x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --script tools/capture_small_shop.gd -- --bakery-boy
```

The initial board obscured the runner on the return leg and the loaves were dark in the shade. Lowering the carrying pose and brightening the runner's material kept the other characters unchanged. The final local captures in `logs/captures/` show:

- `t034_stage_03_bakery_boy.png` — loaded board, 1/3 progress, no belt or green arrow.
- `t034_stage_03_boy_return.png` — empty wooden board on the way back.
- `t034_upgrades_tab.png` — «صبي فرن» in the original slot at 175, alongside 350 and 700.
