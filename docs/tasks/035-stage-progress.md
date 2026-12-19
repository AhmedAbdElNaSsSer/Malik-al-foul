# Task 035 — Stage progress and bakery deliveries

Stages 1–9 require the three upgrades listed before their transform in `data/economy.json`. The HUD and «الترقيات» show the same count in Latin digits. Cash alone cannot start a transition. At 3/3 the next-stage button still requires the outstanding transform price. Stage 10 and visits to earlier branches hide both the bar and the next-stage card. Ground purchases stay disabled.

| Stage | Required upgrades, in card order | Prices | Next stage |
| --- | --- | --- | --- |
| 1 | فرن أسرع، سعة أكبر، تحضير أسرع | 30 / 60 / 120 | 240 |
| 2 | صبي المحل، زيت حار، عامل تقديم | 75 / 150 / 300 | 600 |
| 3 | صبي فرن، فرن العيش، كاونتر أوسع | 175 / 350 / 700 | 1,400 |
| 4 | قلاية بطاطس، جرسون، محطة بيض | 435 / 870 / 1,740 | 3,480 |
| 5 | ركن المخلل، معلم الفرن، معلم القدرة | 815 / 1,630 / 3,260 | 6,520 |
| 6 | أطباق عائلية، الدليفري، معلم المطبخ | 1,320 / 2,640 / 5,280 | 10,560 |
| 7 | مدير وسط البلد، شكشوكة، توسعة الفرع | 2,015 / 4,030 / 8,060 | 16,120 |
| 8 | مدير مصر الجديدة، سمنة بلدي، طعمية محشية | 2,960 / 5,920 / 11,840 | 23,680 |
| 9 | مدير المعادي، فول بالبسطرمة، ركن كبار الزوار | 4,200 / 8,400 / 16,800 | 33,600 |

## Purchases and saves
- `scripts/autoload/game.gd` uses the pending stage price minus old payments when another tab sells the same unlock. Subsequent levels use normal pricing. Player tracks start at 1, recipes at 0. The branch expansion credits existing assembly quality at level 2 or higher. The two Stage 3 station purchases remain extra levels, with credit for capped axes.
- Loading preserves previous branches, helper levels, recipes and unlocked stations. Full payments or completed pads restore missing effects without incrementing existing levels. Delivery restores both the rider and station. Past transitions stay complete without granting skipped purchases. No save keys changed.
- `scripts/ui/stage_progress.gd` supplies both bars. `scripts/ui/upgrades_drawer.gd` removes the previous stage’s buttons and bindings when the destination changes, and uses stage-neutral Arabic wording.

## Automatic supply
The scene, script and data audit found no additional belt meshes or player-facing belt labels. `scripts/helpers/conveyor_belt.gd` already runs only inventory transfers, including the second ingredient at level 2. The original `conveyor` and `unlock_conveyor` keys remain.

`scripts/helpers/helper_manager.gd` and `scripts/helpers/bakery_boy.gd` route «صبي فرن» through the outdoor shop in Stage 3 and across the back kitchen aisle in Stages 4–10. Each layout change updates the route. Stages 1–2 never show the runner. `scripts/loop/guide_arrow.gd` suppresses the guide while automatic supply is owned, including on branch visits.

## Verification
Run from the worktree in PowerShell with fresh saves:

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --headless --path . --quit
foreach ($suite in 'stage1_hara','upgrades_tab_test') {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
}
```

`tests/stage1_hara.gd` checks regular purchases, service and the indoor handoff. The newly required shop boy could supply sandwiches before the manual queue test. The test verifies the hire, pauses that worker for the controlled deposit and restores him afterward. `tests/upgrades_tab_test.gd` walks all nine transitions, checks the final state, replays legacy saves and visits all ten layouts with both automatic transfers active. It checks the empty transfer node, absence of belt and roller meshes, guide visibility and runner presence.

Load exited 0. Godot 4.8 console results:

```text
HARA_SUMMARY passed=132 failed=0 total=132
UPGRADES_TAB_SUMMARY passed=389 failed=0 total=389
```

## Renderer captures
`tools/capture_small_shop.gd` runs off desktop with Vulkan Mobile and exits after writing the four PNGs:

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
& $godot --path . --position 30000,30000 --resolution 478x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --script tools/capture_small_shop.gd -- --stage-progress
```

Inspected `logs/captures/t035_stage_01.png`, `t035_stage_02.png`, `t035_stage_04.png` and `t035_upgrades_tab.png`. The outdoor material was too bright indoors, so only the shaded Stage 3 route retains its extra fill. The final Stage 4 capture shows the loaded bread board without a belt or guide. The Stage 2 drawer and HUD both show `1 / 3` with the 600 button locked. Captures remain local under ignored `logs/`.
