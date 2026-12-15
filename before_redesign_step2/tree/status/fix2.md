# Fix 2 Report — Phone Investigation, New Food Cycle, Customer Flow & Guide

## 1. Root Causes Found for the Phone Problems

Investigating `logs/phone1.png`, `logs/joytest.gd`, `project.godot`, `scripts/ui/drag_joystick.gd`, `scenes/world/stage1_world.tscn`, and `scripts/loop/*` showed that touch input and the drag joystick itself were working on Android (the joystick ring is visible and moved the player in `phone1.png`), and `project.godot` (`canvas_items` + `expand`) mapped touch coordinates properly. The phone failures came from three combined gameplay/layout causes:

1. **Discoverability & non-interactive taameya pan stand**:
   - There were no floor zone markers, no station indicators, and no guide arrow.
   - In `phone1.png`, the player walked to the taameya pan stand (`طاسة`), which was purely decorative in `stage1_world.gd` with zero interaction logic. Meanwhile, the old `RawSource` sacks on the far left looked identical to background props (and overlapped duplicate decorative sacks in `stage1_world.gd`), scrolling off-screen as soon as the player walked right.
2. **Tight interaction radii & collider-blocked / behind-cart standing positions**:
   - `CartCollider` at `(-1.6, 1.1, -5.6)` size `(2.8, 2.2, 1.36)` (front face `z = -4.92`, back face `z = -6.28`) leaves a walkable gap behind the cart (`z ≈ -6.64..-7.24`) and behind `PanStandCollider` (`z ≈ -6.1..-7.24`, exactly where the player stood in `phone1.png`).
   - Previously `CookingStation` put deposit/pickup points at `z = -4.55` with `1.35` radius, `RawSource` had `1.3` radius at `(-3.6, -4.7)`, and `CashManager` had `collect_radius = 1.2` (barely 4 cm larger than the `1.16` distance from `TableCollider`'s front/side edge to table center). Walking slightly in front of stations or behind the cart/pan stand triggered nothing. `logs/joytest.gd` only succeeded on desktop because it steered to exact hardcoded coordinates directly on each invisible trigger.
3. **Customer stood far out in the street**:
   - `scripts/loop/customer.gd` hardcoded `serve_point = Vector3(1.15, 0.0, -0.75)` — over 4 meters away from the ful cart/counter, leaving the customer isolated in the middle of the alley (`phone1.png`).

---

## 2. Changes Made

### Economy & Autoload
- **`data/economy.json`**: Removed all raw-ful data; added `bread`, `taameya`, and `sandwich` item values (`sandwich_price = 15`), `bakery` config (`base_interval = 2.2`, `min_interval = 0.45`, `capacity = 6`, `initial_bread = 1`), `assembly` config (`base_cook_time = 0.85`), `taameya_fryer` config, generous `base_collect_radius = 2.0`, `bakery_speed` and `production_speed` upgrades, and 3 unlock pads (`upgrade_bakery_speed` = 30, `upgrade_capacity` = 40, `upgrade_production_speed` = 60). Latin digits only, no "جنيه".
- **`scripts/autoload/game.gd`**: Added reactive stats for `bakery_interval`, `bakery_capacity`, `assembly_time`, `taameya_interval`, and item values; updated upgrade scaling and save/reset defaults.

### Player Mixed Back Stack & Touch Hardening
- **`scenes/player/player.tscn`** & **`scripts/player/player.gd`**: Replaced `"raw"` stack with mixed ordered carry stack supporting `"bread"`, `"taameya"`, and `"sandwich"` simultaneously on the back tray using 3 distinct flat-shaded `MultiMeshInstance3D` pools (`StackBreadMultiMesh`, `StackTaameyaMultiMesh`, `StackSandwichMultiMesh`) with damped-spring sway and zero per-frame allocations.
- **`scripts/ui/hud.gd`**: Fixed stack badge reads to query total count (`get_stack_count("")`) so mixed bread+taameya stacks display correctly.
- **`scripts/ui/drag_joystick.gd`**: Hardened touch input to convert via `get_global_transform_with_canvas().affine_inverse()` and handle `touch.canceled`.

### World Art & Colliders
- **`scripts/world/stage1_world.gd`**: Removed decorative raw-ful sacks/crate on the left (replaced by the interactive Bakery station) and cleared overlapping decorative plates on the cart counter top so the Bread Drop-off, Assembly, and Sandwich Output Tray sit cleanly on the cart.
- **`scenes/world/stage1_world.tscn`**: Added `BakeryCollider` at `(-5.2, 0.75, -5.5)` size `(1.4, 1.5, 1.1)` while keeping all front standing spots outside colliders.

### New Food Cycle, Multi-Customer Flow, Trash Bin & Guide
- **`scripts/loop/loop_meshes.gd`**: Added flat-shaded low-poly builders for baladi bread, taameya patties, bakery clay oven + bread rack, floor ring markers, trash bin + wobbling lid, and the single-mesh floating guide arrow (using shared matte/metal materials, no extra lights).
- **`scripts/loop/bakery_station.gd`** *(new, replaces removed `raw_source.gd` / `raw_source.tscn`)*: Auto-produces baladi bread at `Game.bakery_interval` up to `Game.bakery_capacity`, stacks loaves visually on the rack, standing spot `(-5.1, 0, -3.9)`, generous radius `1.85`.
- **`scripts/loop/taameya_station.gd`** *(new)*: Interactive frying station at the pan stand `(1.6, 0.12, -5.2)`, standing spot `(1.6, 0, -3.9)`, generous radius `1.9` (works both in front and beside/behind pan stand), sizzle animation, gives `"taameya"`.
- **`scripts/loop/cooking_station.gd`**: Reworked into 3 clearly marked cart zones with floor rings and `1.85` radii:
  1. **Bread Drop-off Spot** `(-2.65, 0, -4.0)` — accepts `"bread"` onto the left wooden bread board.
  2. **Cart Assembly Spot** `(-1.60, 0, -4.0)` — accepts `"taameya"` onto the center prep tray and combines 1 bread + 1 taameya into 1 `"sandwich"` with simmering qidra + pooled steam puffs.
  3. **Sandwich Output Tray** `(-0.75, 0, -4.0)` — outputs pooled finished sandwiches for pickup.
- **`scripts/loop/trash_bin.gd`** *(new)*: Visible trash bin at `(-5.4, 0, -1.2)` with red floor ring and `1.8` radius; walking onto it rapidly discards overflow/unwanted carried items with lid wobble animation.
- **`scripts/loop/customer.gd`** & **`scripts/loop/customer_manager.gd`** *(new)*: Pool of 3 Effendi customers with counter queue spots directly in front of the cart (`(0.35, 0, -4.25)`, `(0.55, 0, -2.95)`, `(0.75, 0, -1.75)`), tracked occupancy for all 3 stools at the plastic table `(4.2, 0, -4.2)` (waiting near the table if all 3 stools are occupied), lowered seated eating pose (`SIT_HIP_Y = 0.43`, bent legs, animated eating for `2.5s`, no timer/fail state), cash drop visibly on top of the table (`y = 0.78`), then standing up, freeing the stool, walking out, and re-entering.
- **`scripts/loop/cash_manager.gd`**: Preserves drop Y height (so cash rests visibly on the plastic table), generous `collect_radius >= 1.8` (`2.0`), and exposes `has_cash()` / `get_nearest_cash_pos()` for the guide.
- **`scripts/loop/guide_arrow.gd`** *(new)*: Single cheap bobbing/spinning low-poly arrow dynamically following carried items and world state (`bakery / taameya_fryer -> bread_dropoff -> cart_assembly -> output_tray -> customer -> cash -> upgrade_pad`, and `trash_bin` when over capacity or stuck full).
- **`scripts/loop/loop.gd`** & **`scenes/loop/loop.tscn`**: Wired all new stations, `CustomerManager`, `CashManager`, `TrashBin`, and `GuideArrow`.

### Upgrade Pads
- **`scripts/pads/unlock_pad.gd`** & **`scenes/pads/unlock_pad.tscn`**: Added distance-based fallback (`interact_radius = 1.5`), widened `BoxShape3D` to `(2.0, 1.4, 2.0)`, joined group `"unlock_pad"`, and exposed `is_affordable()` / `is_unlocked()`.
- **`scenes/pads/pads.tscn`**: Placed 3 reachable open pads in the alley: `UpgradeBakerySpeedPad` at `(-3.3, 0, 1.2)`, `UpgradeCapacityPad` at `(-0.4, 0, 2.2)`, and `UpgradeProductionSpeedPad` at `(2.5, 0, 1.2)`.

---

## 3. Test Output Summary

1. **Headless script/scene parse check**:
   - Command: `Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
   - Result: Exited with code `0`, zero script/parse/scene errors.

2. **Full windowed touch-only flow test (`D:\game\logs\flowtest.gd`)**:
   - Save file `%APPDATA%\Godot\app_userdata\ملك الفول\save.json` deleted before run.
   - Command: `Godot_v4.8-stable_win64_console.exe --path D:\game --script D:\game\logs\flowtest.gd --resolution 540x960`
   - Result: Completed in `20.3s`, exited with code `0`, **15/15 checks PASS**:
     - `customer_at_counter`: PASS (front customer at `(0.35, -4.25)` with `x2` order)
     - `got_taameya`: PASS
     - `got_bread`: PASS (auto-baked at bakery)
     - `mixed_carry`: PASS (carried `3` bread + `5` taameya simultaneously on back stack)
     - `bread_dropoff`: PASS
     - `assembled_sandwiches`: PASS
     - `picked_sandwiches`: PASS
     - `served_customer`: PASS
     - `customer_seated_eating`: PASS (body lowered on red stool, eating at blue table while second customer took yellow stool and third queued at counter)
     - `cash_dropped_on_table`: PASS (cash note stack visible on table top)
     - `stool_freed_and_left`: PASS (customer stood up, freed red stool, walked out)
     - `cash_collected`: PASS (`30` cash collected from table)
     - `trash_bin_discarded`: PASS (`4` carried taameya discarded at trash bin, stack cleared to `0`)
     - `bakery_pad_bought`: PASS (`upgrade_bakery_speed` completed, checkmark shown)
     - `bakery_speed_improved`: PASS (`bakery_speed` level `1 -> 2`, bake interval `2.20s -> 1.47s`)

3. **Screenshots verified (`D:\game\logs\flow_*.png`)**:
   - `flow_01_counter_order.png` — Customer at counter with `x2` order bubble, bakery oven + guide arrow, separated floor rings, pads visible.
   - `flow_02_carrying_bread_taameya.png` — Mixed stack (`8 / 10`) with distinct taameya patties and golden baladi bread loaves, trash bin & bakery speed pad visible.
   - `flow_03_bread_dropoff_and_tray.png` — Bread on drop-off board, taameya on assembly prep tray, finished sandwiches on output tray, 3-customer queue.
   - `flow_04_serving.png` — Serving customer at counter via touch joystick, served customer walking toward table with sandwich.
   - `flow_05_customer_seated_eating.png` — Served customer seated and eating on red stool at the blue plastic table while next customer approaches yellow stool and third waits at counter.
   - `flow_06_cash_on_table.png` — Cash note stack sitting on top of the blue plastic table with guide arrow pointing to it, customer standing up and leaving freed red stool.
   - `flow_07_trash_bin.png` — Player discarding carried items at the red-ringed trash bin, `30` cash in wallet, `30 فرن أسرع` pad affordable.
   - `flow_08_after_pad.png` — Completed `upgrade_bakery_speed` pad with teal checkmark, empty stack, bakery rack stocked faster.

---

## 4. Follow-Up Fix — Non-Overlapping Station Zones & High-Visibility Guide Arrow

### Root Cause
Review of `logs/flow_out.txt` showed that after serving a customer at the counter `(0.16, -3.53)`, the player automatically gained taameya (`t=0 -> t=2 -> t=4`) because `TaameyaStation.pickup_radius` (`1.9` around `(1.6, 0, -3.9)` and `2.0` around pan center `(1.6, 0, -5.2)`) reached the counter serve spot (`1.40m` away) and the alley walking lane. Similarly, the `1.85–1.9` radii on the Bakery, 3 Cart zones, Counter serve, and Trash bin overlapped adjacent stations. In screenshots, the gold/red guide arrow was small and blended into the ochre walls, oven, and cart awning.

### Changes Made
1. **Non-overlapping station & counter zones**:
   - **`scripts/loop/taameya_station.gd`**: Tightened `pickup_radius = 1.20` around standing spot `(1.75, 0, -3.90)` (`standing_offset = (0.15, -0.12, 1.30)`) and `side_pickup_radius = 1.20` around the pan stand center `(1.6, 0, -5.2)`. Reachable from front, sides, and back of the pan stand, with clean clearance from the counter serve spot `(0.25, -3.55)` (`1.54m`), front customer `(0.35, -4.25)` (`1.44m`), output tray (`2.65m`), and table/stools (`>= 1.32m` from table walkable edge, `1.86m` from red stool).
   - **`scripts/loop/bakery_station.gd`**: Tightened `pickup_radius = 1.25` around `(-5.10, 0, -3.90)` and `side_pickup_radius = 1.20` around oven center `(-5.20, 0, -5.50)` — clear of Bread Drop-off (`0.35m` gap) and Trash Bin (`0.27m` gap).
   - **`scripts/loop/cooking_station.gd`**: Aligned the 3 cart standing spots & boards (`Bread=(-2.65, 0, -4.00)` `r=0.85`, `Assembly=(-1.74, 0, -4.00)` `r=0.85`, `OutputTray=(-0.90, 0, -4.05)` `r=0.64`) and added exclusive closest-zone selection across the 3 cart spots so adjacent cart zones never transfer the wrong item.
   - **`scripts/loop/customer.gd`**: Centered front-counter serve check slightly forward (`serve_check_offset = (0.05, 0, 0.45)` -> `(0.40, 0, -3.80)`) with `serve_radius = 0.67`, eliminating overlap with the Output Tray (`dist = 1.324m > 0.64 + 0.67`).
   - **`scripts/loop/trash_bin.gd`**: Tightened `discard_radius = 1.20` so it does not overlap the Bakery zone.
2. **High-visibility floating guide arrow**:
   - **`scripts/loop/loop_meshes.gd`**: Enlarged `build_guide_arrow_mesh()` to ~1.5x scale (`1.50m` tall, `0.56` arrowhead radius) with vivid lime-green/chartreuse facets (`#38F24C` / `#B4FF3B`), dark-emerald contrast collar/cap (`#165B28`), and a shared slightly self-lit material (`get_guide_material()`) so it never dulls in shadow.
   - **`scripts/loop/guide_arrow.gd`**: Snaps immediately to the first step on `configure()` so it is visible from frame 1; floats directly over each standing ring/target in front of the cart awning and above the customer order bubble without occlusion.
3. **Test coverage (`logs/flowtest.gd`)**:
   - Added `no_taameya_while_serving` check verifying zero taameya pickup during serving and a `0.65s` hold at the counter serve spot `(0.25, -3.55)`.
   - Added `logs/flow_09_guide.png` screenshot at start showing the guide arrow pointing to the first step (`bakery`).
   - Hardened touch driver re-press if window focus changes during headless/windowed test runs.

### Follow-Up Verification Results
1. **Headless parse check**:
   - `Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit` -> exit code `0`, zero errors.
2. **Windowed touch-only flow test (`logs/flowtest.gd`, save file deleted first)**:
   - Completed in `22.7s`, exit code `0`, **16/16 checks PASS** (including `no_taameya_while_serving: PASS`, confirmed `stk[b=0,t=0,s=3 -> s=1 -> s=0]` at `(0.19, -3.56)` with `t=0` throughout serving and holding at counter).
3. **Visual verification**:
   - `logs/flow_09_guide.png`: Bright lime-green 1.5x guide arrow clearly visible at start pointing to the bakery, unobstructed by HUD or stations.
   - `logs/flow_03_bread_dropoff_and_tray.png` & `logs/flow_06_cash_on_table.png`: Guide arrow floats cleanly in front of the cart awning and above cash on the table; zero accidental pickups (`0 / 10` stack after stepping off assembly and after serving).
