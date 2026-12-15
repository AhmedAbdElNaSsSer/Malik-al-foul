You are Worker 3A (Test Author & Runner) for "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY CREATE OR MODIFY THESE FILES:
- D:\game\logs\flowtest.gd
- D:\game\logs\touchtest.gd

DO NOT modify any game source files under scripts/, scenes/, data/, or project.godot! If a test reveals a real bug in game code, log it clearly in your report so the orchestrator can fix it.

TASK 1: Create D:\game\logs\flowtest.gd (27-check gameplay flow test using simulated touch `InputEventScreenTouch` / `InputEventScreenDrag` via `Input.parse_input_event`):
- Must run cleanly in windowed mode: `D:\tools\godot\Godot_v4.8-stable_win64_console.exe --path D:\game --script D:\game\logs\flowtest.gd --resolution 540x960`
- Remember the NEW behind-cart cooking rule: at Stage 1 before the `cook` helper is hired, the player MUST walk BEHIND the cart (`cooking_station.get_cook_spot()`, `z < cart.z - 0.5`) to assemble bread + taameya into sandwiches!
- Include 27 real checks covering:
  1. Scene boot & core nodes ready (`World`, `Player`, `Loop`, `Helpers`, `Pads`, `UI`)
  2. Stage 1 HUD tag shows stage 1 & `"عربية الفول"` (Latin digit `"1"`)
  3. Simulated touch drag walks player to Bakery standing spot & picks up bread
  4. Simulated touch drag walks player to Bread Drop-off spot & deposits bread
  5. Simulated touch drag walks player to Taameya Fryer & picks up taameya
  6. Simulated touch drag walks player to Cart Assembly spot & deposits taameya
  7. Verify standing in front of cart does NOT cook (output stays 0)
  8. Simulated touch drag walks player BEHIND cart (`get_cook_spot()`) & cooks sandwich onto Output Tray
  9. Simulated touch drag walks player to Output Tray & picks up sandwich
  10. Simulated touch drag walks player to Counter Serve spot & serves front customer (no taameya picked up while serving!)
  11. Served customer walks to table, sits on free stool, eats
  12. Customer drops cash on table, stands up, frees stool, walks away toward street exit
  13. Simulated touch drag walks player near table & collects cash (cash increases, HUD updates)
  14. Guide arrow active and pointing to valid step
  15. Trash bin discards carried item when player walks onto it via simulated touch
  16. Floor unlock pad payment via touch walking onto Stage 1 pad (`upgrade_bakery_speed`)
  17. Stage 1->2 transformation (after completing Stage 1 requirements/pads or advancing to Stage 2, HUD updates to stage 2 `"الكشك"`)
  18. Shop Boy helper unlocked & visibly moving/stocking bread on Stage 2
  19. Cook helper unlocked & stands BEHIND cart cooking automatically on Stage 2
  20. Stage 3 Conveyor Belt visibly active & linked behind machines
  21. Stage 4 has 2 tables (6 stools) + unlocked potato & egg stations
  22. Stage 5 pickles station + bakery/cart managers visible
  23. Stage 6 has 3 tables (9 stools) + delivery station + delivery rider + Rush Hour trigger
  24. Stage 8 Heliopolis + decor unlock increases bonus mult
  25. Stage 10 Nile flagship + VIP customer & high-stage layout
  26. Upgrades Drawer opens cleanly with populated tabs & Latin digits only
  27. Branch Map Drawer + Prestige UI + Offline Earnings modal open & claim cleanly
- Print `PASS [i/27] <name>: <detail>` or `FAIL [i/27] <name>: <detail>` for each check, and final summary `FLOWTEST_SUMMARY passed=X failed=Y total=27`.
- Always delete `%APPDATA%\Godot\app_userdata\ملك الفول\save.json` before running, and exit with code 0 if 27/27 pass (or code 1 if any fail).

TASK 2: Create D:\game\logs\touchtest.gd (18-check touch / joystick / pinch zoom / smooth scroll suite):
- Uses ONLY `InputEventScreenTouch` and `InputEventScreenDrag` via `Input.parse_input_event`!
- Checks:
  1. Continuous ~2.5s drag walks player continuously without dropping `_active` or changing tracked finger index
  2. Second finger tap elsewhere during drag does not stop walking
  3. Second finger tap on HUD `UpgradeButton` during drag triggers upgrade without stopping walking
  4. Second finger tap on HUD `ZoomInBtn` during drag zooms camera without stopping walking
  5. `touch.canceled` on unrelated finger index (1, 2) does not stop walking
  6. `NOTIFICATION_WM_WINDOW_FOCUS_OUT` during drag does not stop walking
  7. Two-finger pinch IN zooms camera closer and clamps at `0.65x`
  8. Zero player drift during pinch IN
  9. Two-finger pinch OUT zooms camera farther and clamps at `1.60x`
  10. Zero player drift during pinch OUT
  11. Lifting one finger after pinch keeps movement suspended (zero drift)
  12. Fresh single-finger touch after full lift resumes walking cleanly
  13. Branch Map drawer opens via `BranchesBtn`
  14. Vertical touch drag starting directly on `SwitchBtn_2` scrolls monotonically without switching stage
  15. Kinetic inertia coasts smoothly after drag release
  16. Branch Map scroll stays stable across passive poll + cash tick (zero reset/jitter)
  17. Clean tap on `SwitchBtn_2` switches stage cleanly
  18. Upgrades Drawer vertical touch drag starting on a buy button scrolls cleanly without buying/deducting cash
- Print `PASS [i/18]` / `FAIL [i/18]` and final `TOUCHTEST_SUMMARY passed=X failed=Y total=18`.

Run BOTH `flowtest.gd` and `touchtest.gd` (deleting save.json before each run) and verify they pass! Remember to read the actual UI/loop/joystick code first so node paths and helper calls match 100%.
