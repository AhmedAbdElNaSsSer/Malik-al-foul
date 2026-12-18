# Task 033 — Stage 3 small shop

Stage 3 («المحل الصغير») stays outdoors. Stage 4 is now the first indoor stage. The shared hara keeps the portrait camera, bakery, fryer, standing queue, bottom entry and exit, sidewalk payment tile and wide serving area. Stage 1 keeps its single pot and Stage 2 its paired pots.

## Shop and progression
- `scripts/world/stage_layouts.gd`, `scripts/world/hara_corner.gd` and `scripts/world/stage1_world.gd` replace the cart and closed right-hand storefront with a striped awning, Arabic sign and tiled counter with open pots, plates and bread. Collision extends toward the facade, leaving the front service point clear.
- `scripts/loop/loop.gd`, `scripts/loop/cooking_station.gd` and `scripts/loop/guide_arrow.gd` position the trays and steam on the new worktop. The three cooking markers appear only at their active spots in the shop. The idle bakery arrow is hidden there. No ground purchases were added.
- `scripts/autoload/game.gd` and `scripts/helpers/helper_worker.gd` give the existing server a minimum level of 1 in Stage 3, including on old saves. A higher purchased level takes precedence. The worker picks up and serves behind the counter; upgrades improve turnaround and carrying capacity. No hire is required, and the free level does not change earlier branches.
- `data/economy.json` defines the prerequisites of `stage_3_transform`. The next-stage card sells «سير متحرك» for 175, «فرن العيش» for 350 (bakery speed) and «كاونتر أوسع» for 700 (counter quality), in any order. At 3/3, «محل الحي» costs 1,400. The normal helper purchase uses the same conveyor unlock price in Stage 3. Completed purchases, existing conveyor ownership, already capped station axes and partial pad payments are respected.
- `scripts/ui/upgrades_drawer.gd`, `scripts/ui/stage_progress.gd` and `scripts/ui/hud.gd` keep the card visible while locked and show matching progress there and under the inventory badge. Progress is independent of cash. Previous branches hide the card and bar. The yellow «ترقيات» button opens the existing drawer.

## Transition wording
Each destination's `arrival_text` appears on the HUD for 4 seconds including fades. The Arabic label wraps right-to-left; the banner ignores input and does not pause service. Opening a save or revisiting a branch does not replay it.

| Transition | Sentence |
| --- | --- |
| 1 → 2 | ايوة ياعم الدنيا زهزهت معاك وجبت قدرة جديدة للفول بالزيت الحار |
| 2 → 3 | الفلوس جريت معاك بقي وفتحت محل والدنيا هتحلو |
| 3 → 4 | يا سلام يا معلم، كبرت المحل وبقيت تفطّر الحي كله |
| 4 → 5 | الطابور وصل لآخر الحارة، قولنا نفتح مطعم ونقعّد الناس |
| 5 → 6 | وسع يا عم، المطعم كبر والرزق زاد |
| 6 → 7 | ريحة الفول وصلت وسط البلد، أهو فتحنا هناك كمان |
| 7 → 8 | مصر الجديدة طلبت فطار، بعتّ لهم فرع بحاله |
| 8 → 9 | أهل المعادي قالوا وإحنا مالنا؟ أدي فرع ليهم كمان |
| 9 → 10 | من عربية في الحارة لسلسلة على النيل، بقيت ملك الفول يا معلم |

## Headless verification
Run from the worktree in PowerShell with a fresh save directory per command:

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
Godot_v4.8-stable_win64_console.exe --headless --path . --quit
foreach ($suite in 'stage1_hara','upgrades_tab_test') {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    Godot_v4.8-stable_win64_console.exe --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
}
```

Load exited 0. `tests/stage1_hara.gd` covers arrival, worker and player service, payment, exit and restoring other stages. `tests/upgrades_tab_test.gd` covers the locked card, all purchase effects and prices, both progress displays, save credit, branch visits and all nine sentences.

```text
HARA_SUMMARY passed=117 failed=0 total=117
UPGRADES_TAB_SUMMARY passed=158 failed=0 total=158
```

## Renderer comparison
`tools/capture_small_shop.gd` uses an isolated save, buys capacity and bakery speed, transforms through the drawer and buys the conveyor. The headless driver has no framebuffer, so these PNGs use Vulkan Mobile off desktop:

```powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
Godot_v4.8-stable_win64_console.exe --path . --position 30000,30000 --resolution 478x1024 --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --fixed-fps 60 --script tools/capture_small_shop.gd
```

Compared `logs/captures/t033_stage_02.png`, `t033_stage_03.png`, `t033_upgrades_tab.png` and `t033_transition.png` with `ahmed_stage3_design.jpg`. The first pass crowded the sign's flowers and the canopy obscured the cook's cap. Insetting the lettering, raising the front stripe edge, bringing the worker forward and spreading dishes across a wider counter resolved those overlaps. The final shop view shows the outdoor queue and clear worktop. The drawer capture shows 1/3 in both places with 1,655 cash and the 1,400 transform still locked. The transition capture shows the 2 → 3 sentence above the moving queue. Captures are local under ignored `logs/`. The task is indexed in `docs/tasks/README.md`.
