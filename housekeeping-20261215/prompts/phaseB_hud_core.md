You are Worker B4 (`hud_core`) for Phase B of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design\specs.md` (§7 HUD), `D:\game\design\05-hud.png`, `D:\game\scripts\autoload\game.gd`, `D:\game\scripts\ui\ui_style.gd`, `D:\game\scripts\ui\hud.gd`, and `D:\game\scenes\ui\hud.tscn` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\ui\`
- `D:\game\scenes\ui\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

DESIGN RULES (STRICT):
- Match `05-hud.png` designer tin-plaque look (cream `#F4E8CC`, dark green `#1F4F4C`, teal `#2E7A74`, gold `#E0B23A`, ink `#2A211B`, rounded borders, subtle drop shadow, NO glossy plastic, NO glass UI).
- ALL digits MUST be Latin (`0-9`) using `Inter` font (`Game.format_number()`).
- ALL Arabic text MUST use RTL shaping (`UIStyle.style_label(..., rtl=true)` -> `TEXT_DIRECTION_RTL`, `language="ar"`) with `Lalezar` (titles) and `Cairo` (labels).
- Show a `CoinIcon` next to EVERY cash price/reward. NEVER write the word "جنيه" anywhere!
- Keep the default gameplay HUD clean and minimal like `05-hud.png`; keep the bottom 300px thumb zone clear on the left for the drag joystick!

TASKS:
1. Update `D:\game\scripts\ui\hud.gd` (and `hud.tscn` if needed — or build modular overlay drawers cleanly in scripts under `scripts/ui/`):
   - Connect to `Game.stage_changed`: immediately update top-left `StageTag` (`_stage_num_label` + `_stage_name_label`) so Stage 1..10 displays `1 عربية الفول`, `2 الكشك`, ..., `10 السلسلة على النيل`!
   - Update bottom-right `UpgradeButton`: dynamically track `Game.get_cheapest_upgrade_id()` (highlighting the cheapest affordable upgrade, showing its `Lv N`, Arabic label or `ترقية`, coin + cost; grey when unaffordable, gold when affordable). Tapping it buys that cheapest upgrade!
   - Add a **Rush Hour banner** (top-center below `StackBadge`, hidden when inactive): warm gold/red tin plaque `"زحمة الفطار  x2  0:24"` (Latin digits!) driven by `Game.rush_hour_changed`.
   - Add compact top-right side buttons (below the Wallet plaque, right margin 44px, vertical stack of 2 small chunky plaques `152x64` so they stay well above the bottom 300px thumb zone):
     - `ترقيات` button -> toggles `UpgradesDrawer` (`scripts/ui/upgrades_drawer.gd`)
     - `مهام` button (with small red notification dot when a daily goal is claimable!) -> toggles `DailyGoalsDrawer` (`scripts/ui/daily_goals_drawer.gd`)
     - Leave clean slot / public hook `add_side_menu_button(...)` or clean structure so Phase C can add the `فروع` (Branch Map / Prestige) button & Offline Earnings modal cleanly!

2. Create `D:\game\scripts\ui\upgrades_drawer.gd`:
   - Clean designer-styled modal panel (cream plaque with dark-green header, close `X` button, 4 tab buttons: `اللاعب` Player, `المحطات` Stations, `المساعدين` Helpers, `ديكور` Decor):
     - **Player tab**: lists `capacity`, `speed`, `bakery_speed`, `production_speed`, `collect_radius`, `tool_power` with Arabic title, `Lv N`, and buy button (coin + Latin price).
     - **Stations tab**: lists unlocked stations (`bakery`, `taameya`, `assembly`, `counter`, `tables`, plus unlocked `potato`, `egg`, `pickles`, `platter`, `delivery`) with 3 upgrade axis buttons per station: `سرعة` (speed), `سعة` (capacity), `جودة` (quality) showing `Lv` + coin + price!
     - **Helpers tab**: lists unlocked helpers/managers (`shop_boy`, `server`, `conveyor`, `waiter`, `delivery_rider`, managers) with level & upgrade button (or locked status with stage hint).
     - **Decor tab**: lists stage decor sets (`lights`, `plants`, `banners`, `lanterns`) with bonus (`+2%`, `+3%`) and buy button (coin or decor tokens).
   - Refreshes live on `Game.cash_changed`, `Game.upgrade_changed`, `Game.station_upgraded`, `Game.helper_unlocked`, `Game.decor_unlocked`, `Game.stage_changed`.

3. Create `D:\game\scripts\ui\daily_goals_drawer.gd`:
   - Clean designer-styled modal showing Daily Streak (`سلسلة الأيام: N`), `decor_tokens` counter, and the 3 Daily Goals from `Game.get_daily_goals()` with Arabic description, Latin progress (`3 / 5`), reward chip (coin + reward), and Claim (`استلام`) button calling `Game.claim_daily_goal(i)`!
   - Also include a compact `"بدء الزحمة"` (Start Rush Hour) button if Rush Hour is not active and off cooldown, so players can trigger rush hour easily!

4. Make sure `DragJoystick` ignores input when a modal drawer is open (or modal blocks clicks cleanly so dragging inside a scroll list doesn't move the player!).

5. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

6. Write concise status report to `D:\game\status\B4_hud_core.md`.
