You are Worker C3 (`loop_polish`) for Phase C of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\scripts\loop\bakery_station.gd`, `D:\game\scripts\loop\taameya_station.gd`, `D:\game\scripts\loop\cooking_station.gd`, `D:\game\scripts\loop\extra_station.gd`, `D:\game\scripts\loop\delivery_station.gd`, `D:\game\scripts\loop\trash_bin.gd`, `D:\game\scripts\loop\customer.gd`, `D:\game\scripts\loop\customer_manager.gd`, `D:\game\scripts\loop\guide_arrow.gd`, `D:\game\scripts\helpers\helper_worker.gd`, and `D:\game\scripts\helpers\conveyor_belt.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\loop\`
- `D:\game\scripts\helpers\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. **CRITICAL VISUAL FIX — Floor Ring Elevation Across All Stations**:
   - In Phase B screenshots of Stages 5–7, floor markers sat too close to `y = 0.0` and could clip with indoor tile floors.
   - Ensure EVERY floor ring mesh across `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd`, `extra_station.gd`, `delivery_station.gd`, and `trash_bin.gd` sits cleanly at world `y = 0.028` (i.e. local `y = -0.092` on stations placed at `y = 0.12`, and local `y = 0.028` on stations placed at `y = 0.0`) so every standing ring renders crisply above ALL 10 stage floors!

2. **VIP Customer Polish (Stages 9–10)**:
   - In `scripts/loop/customer.gd` and `scripts/loop/customer_manager.gd`:
     - Ensure VIP customers in Stages 9–10 visibly stand out (distinct gold lapel/tie/crown-band accent + golden order bubble + subtle golden floor ring beneath them while waiting at the counter, zero extra lights!) and have generous spawn frequency (~35% in Stage 9, ~45% in Stage 10) ordering `"platter"` (if unlocked) or `"sandwich"` at `2.5x` payout!
     - Preserve Stage 1 approved behavior 100% (`effendi` / `schoolkid`, `"sandwich"` only!).

3. **Helper & Conveyor Polish + Zero-Allocation Audit**:
   - Audit `_physics_process` and `_process` in `scripts/loop/*.gd` and `scripts/helpers/*.gd` to ensure zero unnecessary per-frame array/object allocations and clean multi-table support (Waiter collects cash from ALL 2–3 tables in Stages 4–10; Delivery Rider visibly parks at the delivery bay in Stage 6–10 and drives cleanly out & back; Branch Manager NPC gently waves/nods near the entrance in Stages 7–10).
   - Verify `GuideArrow` smoothly guides through all 10 stages, including Stage 10's flagship crown pad (`stage_10_flagship`), without ever hiding or getting stuck.

4. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\C3_loop_polish.md`.
