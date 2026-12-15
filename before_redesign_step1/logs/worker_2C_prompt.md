You are Worker 2C (Economy Tuning & Simulation) for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY CREATE OR MODIFY THESE FILES:
- D:\game\data\economy.json
- D:\game\scripts\autoload\game.gd
- D:\game\docs\economy_schema.md
- D:\game\logs\economy_sim.gd (NEW — headless GDScript economy simulator)

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

READ THIS FIRST:
Read `D:\game\design_ref\economy_numbers_r2.md` in full, AND read the current `D:\game\data\economy.json` and `D:\game\scripts\autoload\game.gd`.

REQUIREMENTS FROM `design_ref/economy_numbers_r2.md` (MUST IMPLEMENT EXACTLY):
1. `r` per stage (`cost_growth_r`), stages 1..16:
   `[1.45, 1.45, 1.50, 1.55, 1.60, 1.65, 1.70, 1.70, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75]`
2. `stage_cost_scale`, stages 1..10:
   `[0.5, 5.2, 38.0, 20.4, 174.0, 81.0, 1775.0, 5061.0, 1547.0, 29364.0]`
   Stages 11..16 start at `29364.0` and rise steadily (geometric growth; store each value in JSON — tune the geometric step so total play time across the 16 stages / 6 prestige generations hits >= 50 hours!).
3. Exact Cost formula: `round5(base * stage_cost_scale[s] * r^(n - 1))`, with `s = max_stage_unlocked` (highest stage reached).
   - Support optional per-item `"early_mult"` (or per-item `"stage_1_2_mult"`) in JSON so Stage 1 gives the first helper (`cook` or `shop_boy`) in under 5 minutes and Stage 1–2 early costs feel snappy, while keeping `more_customers` exact 1:2:4:8 ladder (`50 -> 100 -> 200 -> 400`, `use_stage_cost_scale: false, growth_override: 2.0`)!
4. Exact Income formula: `base * price_mult^0.5 * (1 + a * (lvl - 1))`, with `x2` milestones at levels 10, 25, and 50. Store `a` in JSON (`0.05..0.10`, e.g., `0.08`).
5. Exact Stars formula: `floor(3 * sqrt(lifetime_earnings / 5e6)) - stars_already_earned`; income multiplier `1 + 0.10` per star.
6. Station level cap: `13` (make sure `is_station_upgrade_maxed` STILL uses `mini(station_max_level, stage_cap)` — CTO bug fix must stay!).
7. **Final Pad 60% Station-Upgrades Gate**:
   - Store `"final_pad_station_gate_share": 0.6` in JSON (`economy_tuning_placeholders` / `economy_tuning`).
   - Add `{"type": "station_upgrades_share", "stage": N, "share": 0.6}` into each stage's `final_pad.requires[]` (alongside or replacing raw pad-only checks, while keeping existing `pad` requirement support working in `are_requirements_met`!).
   - Implement `"station_upgrades_share"` in `Game.are_requirements_met(reqs)` and `Game.get_missing_requirements(reqs)`:
     - Counts how many station upgrade levels have been bought across the stations unlocked for that stage vs total available station upgrade levels for that stage (`stage_cap` per axis × 3 axes × stage stations), and returns `true` when `bought_ratio >= share` (0.60)!
     - Returns a clear Arabic missing text with Latin digits like `"ترقيات المحطات 35% / 60%"` when below 60%!
   - ALSO keep `pad` requirement checking working cleanly so both pad-requires tests and 60%-gate tests pass!
8. **Cheap Minor Items Between Big Ones (No >20 min Affordability Gaps)**:
   - Make sure between expensive stage jumps / pads, there are affordable minor upgrades / sub-upgrades / decor / station axes so the player NEVER goes more than ~20 minutes of active play without something affordable!
   - Add cheap minor `sub_upgrades` or minor `upgrades` in `data/economy.json` if the simulation detects any gap > 20 minutes!

9. **HEADLESS ECONOMY SIMULATOR (`D:\game\logs\economy_sim.gd`)**:
   - Write a real headless Godot `SceneTree` script `D:\game\logs\economy_sim.gd` that loads `data/economy.json` and uses the REAL `Game` formulas (`upgrade_cost_bn`, `station_upgrade_cost_bn`, `helper_upgrade_cost_bn`, `pad_cost_bn`, `get_item_price_bn`, `get_prestige_reward`, `get_prestige_multiplier`) to simulate active play across all 16 stages and 6 prestige generations!
   - It MUST print:
     - `SIM_FIRST_HELPER_MIN=...` (time in minutes to hire first helper on Stage 1 — MUST be `< 5.0` min!)
     - `SIM_LONGEST_GAP_MIN=...` (longest gap in minutes between any two affordable purchases across active play — MUST be `<= 20.0` min!)
     - `SIM_TOTAL_HOURS=...` (total active play time across the 6 prestige generations / 16 stages — MUST be `>= 50.0` hours!)
     - Per-stage minutes breakdown (`Stage 1..16`) and per-generation hours breakdown (`Gen 1..6`).
   - Run `D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --script D:\game\logs\economy_sim.gd` and **iteratively tune ONLY JSON values** in `data/economy.json` (keeping the exact Stage 1..10 `stage_cost_scale` and Stage 1..16 `cost_growth_r` from `economy_numbers_r2.md`!) until ALL 3 tuning requirements hold:
     1. First helper in Stage 1 `< 5.0` minutes
     2. Longest gap between affordable purchases `<= 20.0` minutes
     3. Total play time `>= 50.0` hours (clearly state whether that's across 16 stages in 1 run or across 6 prestige generations)
   - Also keep Stage 1 early game fun & playable for `flowtest.gd` (e.g. `upgrade_bakery_speed` pad cost 30, `stage_1_transform` affordable quickly once upgrades/pads are bought, `more_customers` exact 50/100/200/400 ladder).
   - Update `D:\game\docs\economy_schema.md` with the final tuned values, the `station_upgrades_share` (`0.6`) gate, and the simulation results summary!

After editing and tuning, run BOTH:
1. `D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --script D:\game\logs\economy_sim.gd`
2. `D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero errors and all 3 economy simulation targets passing! Print the full simulation output in your final summary.
