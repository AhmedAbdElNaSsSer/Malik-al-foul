You are the ORCHESTRATOR (Pro) for finishing the Godot 4.8 Android game "ملك الفول" in D:\game. The owner wants the REST of the whole game built now. Do NOT install anything on the phone and do NOT use adb. Do not run npm. Do not delete user files; put backups in D:\game\logs. Do not git push.

REFERENCES (read first):
- D:\game\design_ref\plan.md : full game plan, 10 stages, stations, helpers, customer types, economy curve (~50 h).
- D:\game\design_ref\economy.py : economy model used to derive the curve.
- D:\game\design\specs.md, D:\game\design_ref\specs.md and the designer boards D:\game\design\01-art-direction.png, 02-gameplay-stage1.png, 04-characters.png, 05-hud.png : the look to match (low-poly, flat shaded, warm Cairo palette, designer HUD). The game is an idle-arcade game in the style of the Foodstars reel.
- D:\game\CONTRACT.md : existing file ownership. D:\game\status\fix2.md : latest fixes and current cycle.
- Godot console exe: D:\tools\godot\Godot_v4.8-stable_win64_console.exe.

CURRENT STATE (keep it working): stage 1 with the cycle Ahmed approved:
- Bakery (فرن العيش) produces bread automatically (bakery speed upgrade pad).
- Taameya fryer: player picks up taameya.
- Player carries bread + taameya (mixed back stack), drops bread at the bread drop-off spot at the cart, puts taameya at the assembly spot, the cart assembles sandwiches onto the output tray.
- Player picks sandwiches from the output tray, serves the customer at the counter (customer walked to the counter and shows an order bubble).
- Served customer walks to a table, sits on a free stool (stool occupancy), eats briefly, pays (cash drops on the table), stands, leaves; next customer comes.
- Trash bin discards carried items when walked on. Guide arrow points to the next step. Upgrade pads. Save/load in the Game autoload.
Do not break this cycle.

TASKS:
0. RADIUS FIX (known risk): the cart station radii were shrunk (bread drop-off / assembly 0.85, output tray 0.64, counter serve 0.67). Every station must react reliably when the player walks up to it from the front or sides, while zones must not overlap so the wrong item is never given or taken. Use generous standing zones in front of each station (target about 1.2-1.5 where space allows) plus "closest zone wins" tie-breaking instead of tiny radii. Verify with the touch test that walking up to each spot from slightly off-center still works.
1. STAGE SYSTEM + 10 STAGES: implement all 10 stages from plan.md section 2.1 (عربية الفول, الكشك, المحل الصغير, محل الحي, المطعم الشعبي, المطعم الكبير, فرع وسط البلد, فرع مصر الجديدة, فرع المعادي, السلسلة / المقر على النيل). Each stage has its own look/layout built from the existing low-poly builders in the designer style, its new stations/menu items, and a final transformation pad that rebuilds the area into the next stage (smooth light sweep / pop-in, no camera shake). Stages 7-10 are branches reusing the loop with new layouts, customers and decor.
2. ECONOMY: extend data\economy.json to the full curve in plan.md section 2.7 and economy.py: per-stage pad ladders (1:2:4:8), upgrade tracks with growth g per stage, menu prices, station levels (speed/capacity/quality), player tracks (speed, carry capacity, and any tool tracks that make sense). Keep the current item values consistent with the current cycle.
3. HELPERS & AUTOMATION: shop boy helper, server, waiter (stage 4+), delivery rider (stage 6+), conveyor belt, managers (stage 5+), branch managers (stage 7+), as unlockable by pads, with simple cheap AI.
4. CUSTOMERS: more customer types from the designer character board (school kid, umm, tuk-tuk driver, elderly man, delivery rider, VIP in stage 9...), each with distinct look, following the same counter -> table -> eat -> pay -> leave flow (delivery orders can use a delivery point).
5. NEW STATIONS / MENU: potato fryer, egg station, pickles, family platter counter, etc. as the plan lists per stage, integrated into sandwich/order assembly where sensible without breaking the approved cycle.
6. PROGRESSION SYSTEMS from the plan where feasible: offline earnings, daily goals, rush hour, prestige/branch map for stages 7-10, decor sets. Implement them simply but working; list anything skipped.
7. UI: Latin digits only everywhere, Arabic text shaped correctly (RTL), coin icon next to numbers, no "جنيه", designer HUD style.
8. PERFORMANCE: target 120 fps, never below 60 on S23 Ultra, mobile renderer; pool/instance repeated meshes, no per-frame allocations in hot loops, no extra real-time lights/shadows per stage.

ORCHESTRATION: you orchestrate and review. Spawn up to 3-4 parallel worker agy sessions with model gemini-4-hydrogen-high, each owning separate files, with a written CONTRACT for this phase in D:\game\CONTRACT_full.md (file ownership, interfaces, signals, data schema). Workers write status to D:\game\status\ and logs to D:\game\logs\. Pass prompts to agy through stdin (Get-Content -Raw file | agy --model ...), not -p with multiline text. Integrate their work yourself, fix integration issues, and review diffs.
Work in phases (for example: phase A radius fix + stage system + stages 2-4; phase B stages 5-7 + helpers/managers; phase C stages 8-10 + progression systems + polish). After EACH phase: run "Godot --headless --path D:\game --quit" and confirm no errors, and run a windowed simulated-touch desktop test (InputEventScreenTouch/ScreenDrag only, never setting player position; extend D:\game\logs\flowtest.gd) that completes the core cycle and exercises the new stage content (e.g. unlock pads, transformation to the next stage, helpers working). Delete the save %APPDATA%\Godot\app_userdata\ملك الفول\save.json before clean runs. For testing later stages you may add a debug-only stage jump used ONLY by the test script.
At the end: save 4-5 windowed desktop screenshots of different stages to D:\game\logs\final_stage_XX.png, re-export the debug APK headless: Godot --headless --path D:\game --export-debug Android D:\game\build\malik-el-foul-debug.apk (do NOT install), and write D:\game\status\full_game.md (English): stages and features done, test results per phase, APK size, screenshots, known gaps.
