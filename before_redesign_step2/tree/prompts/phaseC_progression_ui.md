You are Worker C2 (`progression_ui`) for Phase C of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design\specs.md` (§7), `D:\game\design\05-hud.png`, `D:\game\scripts\autoload\game.gd`, `D:\game\scripts\ui\ui_style.gd`, `D:\game\scripts\ui\hud.gd`, `D:\game\scripts\ui\upgrades_drawer.gd`, and `D:\game\scripts\ui\daily_goals_drawer.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\ui\`
- `D:\game\scenes\ui\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

STRICT DESIGN RULES:
- Match `05-hud.png` designer tin-plaque style (cream `#F4E8CC`, dark green `#1F4F4C`, teal `#2E7A74`, gold `#E0B23A`, red `#B8402F`, ink `#2A211B`).
- Latin digits ONLY (`0-9`) via `Inter` font (`Game.format_number()`).
- Arabic text shaped RTL (`UIStyle.style_label(..., rtl=true)` -> `TEXT_DIRECTION_RTL`, `language="ar"`) using `Lalezar` (titles) and `Cairo` (labels).
- `CoinIcon` next to EVERY cash amount. NEVER write "جنيه" anywhere!

TASKS:
1. **CRITICAL BUG FIX — `UpgradesDrawer` Empty Body**:
   - In Phase B visual verification (`logs/phaseB_upgrades_drawer.png`), opening `UpgradesDrawer` showed the header (`الترقيات`) and 4 tabs (`اللاعب`, `المحطات`, `المساعدين`, `ديكور`), but the scrollable content list below the tabs was completely blank!
   - Inspect `scripts/ui/upgrades_drawer.gd` and `scripts/ui/daily_goals_drawer.gd` carefully to find and fix why the scroll/list area rendered empty (likely `ScrollContainer` missing `size_flags_vertical = Control.SIZE_EXPAND_FILL` or `custom_minimum_size`, OR `_rebuild_tab()` not triggered when `visible` changes, OR `VBoxContainer` inside `ScrollContainer` missing `size_flags_horizontal = Control.SIZE_EXPAND_FILL`).
   - Connect `visibility_changed` in both `UpgradesDrawer` and `DailyGoalsDrawer` so setting `visible = true` OR calling `open()` ALWAYS immediately populates and lays out visible, non-zero-height rows!

2. **Create `D:\game\scripts\ui\branch_map_drawer.gd`** (Branch Map & Prestige modal, in group `"ui_modal"`):
   - Uses `UIStyle.build_modal_shell` (cream tin plaque, dark-green header `"خريطة الفروع"`, red close `X` button).
   - Scrollable list of all 10 stages/branches (`1 عربية الفول` .. `10 السلسلة على النيل`):
     - Shows stage number badge (Latin digits), Arabic name (RTL), unlocked/locked status, `"الحالي"` badge on current stage, `"انتقال"` button calling `Game.switch_stage(s)` for unlocked stages!
     - For Branches 7–10: if `Game.get_branch_passive_cash(s) > 0`, displays a coin chip + `"جمع"` button calling `Game.collect_branch_passive_cash(s)`.
   - **Prestige Section (`فتح فرع جديد / السلسلة`)** at bottom of the modal:
     - Shows current generation (`الجيل 1`, `الجيل 2`...), permanent chain multiplier (`x1.00`, `x1.35`, `x1.82`...), and Prestige Stars (`نجوم: N`).
     - Shows `"بدء جيل جديد"` button (enabled when `Game.can_prestige()`, Stage 7+, showing `+N` stars reward; shows `"متاح في المرحلة 7"` hint when below Stage 7).
     - Shows the 3 permanent Prestige Perks (`start_helper`, `offline_cap`, `income_boost`) with Arabic labels, star costs, and buy buttons (`Game.buy_prestige_perk(id)`).
   - Refreshes live on `visibility_changed`, `Game.stage_changed`, `Game.cash_changed`, `Game.prestige_completed`.

3. **Create `D:\game\scripts\ui\offline_modal.gd`** (Offline Earnings popup, in group `"ui_modal"`):
   - Clean compact centered tin-plaque modal (`"أرباح أثناء الغياب"`).
   - Connects to `Game.offline_earnings_ready(amount: int, elapsed_sec: int)` and opens automatically when `amount > 0`!
   - Displays elapsed offline duration in Latin `HH:MM` format, large `CoinIcon` + Latin earned amount (`+1,250`), `"استلام"` button (`Game.claim_offline_earnings(false)`), and gold `"مضاعفة x2"` button (`Game.claim_offline_earnings(true)`), closing cleanly on claim.

4. **Wire into `D:\game\scripts\ui\hud.gd`**:
   - Add a 3rd compact side-menu button `فروع` (`BranchesBtn`) via `add_side_menu_button(...)` below `مهام` (stays well above the bottom 300px thumb zone!). Give it a subtle notification dot when any branch 7–10 has passive cash to collect or prestige is ready!
   - Instantiate & register `BranchMapDrawer` and `OfflineModal`, exposing `get_branch_map_drawer()` and `get_offline_modal()` for testing!

5. **Audit ALL files in `scripts/ui/`**:
   - Confirm ZERO occurrences of `"جنيه"` anywhere in `scripts/ui/`.
   - Verify with a headless Godot test script that opening `UpgradesDrawer`, `DailyGoalsDrawer`, `BranchMapDrawer`, and `OfflineModal` populates visible child rows with non-zero heights and zero errors!
   - Verify zero parse errors with:
     `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

6. Write concise status report to `D:\game\status\C2_progression_ui.md`.
