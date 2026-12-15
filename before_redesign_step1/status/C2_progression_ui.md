# Worker C2 (`progression_ui`) Status Report

## Completed Changes (strictly under `scripts/ui/`)
1. **Fixed `UpgradesDrawer` & `DailyGoalsDrawer` empty body (`scripts/ui/upgrades_drawer.gd`, `scripts/ui/daily_goals_drawer.gd`)**:
   - Root cause: `UpgradesDrawer` and `DailyGoalsDrawer` set `visible = false` in `_ready()` and only populated their lists inside `open_drawer()`. Setting `drawer.visible = true` directly (e.g. in `logs/flowtest.gd`) left `_list_box` empty.
   - Connected `visibility_changed` in both drawers to immediately refresh/rebuild when `visible` becomes `true`, added `open()` / `close()` wrappers alongside `open_drawer()` / `close_drawer()`, and ensured initial build runs in `_ready()`.
   - Configured `ScrollContainer` (`size_flags_horizontal = SIZE_EXPAND_FILL`, `size_flags_vertical = SIZE_EXPAND_FILL`, explicit `custom_minimum_size.y`), inner `VBoxContainer` (`size_flags_horizontal = SIZE_EXPAND_FILL`, `size_flags_vertical = SIZE_SHRINK_BEGIN`), card `SIZE_EXPAND_FILL`, and synchronous `remove_child` before `queue_free()` on rebuilds.

2. **Created `scripts/ui/branch_map_drawer.gd` (`ui_modal` group)**:
   - Built with `UIStyle.build_modal_shell` (`"خريطة الفروع"`, cream tin plaque, dark-green header, red `X` close).
   - Scrollable list of all 10 stages (`1 عربية الفول` .. `10 السلسلة على النيل`) with Latin stage badge, RTL Arabic name, `"الحالي"` badge on current stage, `"انتقال"` (`Game.switch_stage(s)`), `"مقفل"` locked badge, and for branches 7–10 a `CoinIcon` + `"جمع"` button (`Game.collect_branch_passive_cash(s)`) when passive cash > 0.
   - Bottom Prestige section (`"فتح فرع جديد / السلسلة"`) showing generation (`الجيل N`), permanent multiplier (`x1.00`..), stars (`نجوم: N`), `"بدء جيل جديد"` (`Game.do_prestige()` when `Game.can_prestige()`, otherwise `"متاح في المرحلة 7"` hint), and the 3 prestige perks (`start_helper`, `offline_cap`, `income_boost`) wired to `Game.buy_prestige_perk(id)`.
   - Refreshes live on `visibility_changed`, `Game.stage_changed`, `Game.cash_changed`, `Game.prestige_completed`, and 1s passive polling while open.

3. **Created `scripts/ui/offline_modal.gd` (`ui_modal` group)**:
   - Compact centered tin-plaque modal (`"أرباح أثناء الغياب"`).
   - Connects to `Game.offline_earnings_ready(amount, elapsed_sec)` (and checks pending offline earnings on `_ready`) to auto-open when `amount > 0`.
   - Displays Latin `HH:MM` elapsed duration, large `CoinIcon` + Latin `+amount`, `"استلام"` (`Game.claim_offline_earnings(false)`), and gold `"مضاعفة x2"` (`Game.claim_offline_earnings(true)`), closing cleanly on claim.

4. **Wired into `scripts/ui/hud.gd`**:
   - Added 3rd side-menu button `فروع` (`BranchesBtn`) below `مهام` via `add_side_menu_button(...)` with notification dot when any branch 7–10 has passive cash > 0 or `Game.can_prestige()`.
   - Instantiated & registered `BranchMapDrawer` and `OfflineModal`, exposing `get_branch_map_drawer()` and `get_offline_modal()`.

## Verification
- Audited `scripts/ui/*.gd` and `scenes/ui/*` for `"جنيه"`: **0 occurrences**.
- Headless Godot HUD/modal verification script: **PASS** (non-zero sizes & populated children on all 4 modals: `UpgradesDrawer` all 4 tabs `6/10/12/5`, `DailyGoalsDrawer` `3`, `BranchMapDrawer` `10` branches + `5` prestige rows, `OfflineModal` `01:30` / `+2,479`).
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`: exited `0` with **0 errors**.
