# Status Report: Worker B4 (`hud_core`)

## Scope & Ownership
Only files under `D:\game\scripts\ui\` (and this report `D:\game\status\B4_hud_core.md`) were modified or created.

## Implemented Changes
1. **`D:\game\scripts\ui\ui_style.gd`**
   - Added `apply_button_styles(...)` and `build_modal_shell(...)` helpers using the tin-plaque palette (`CREAM #F4E8CC`, `DARK_GREEN #1F4F4C`, `TEAL #2E7A74`, `GOLD #E0B23A`, `RED #B8402F`, `INK #2A211B`) and RTL Arabic / LTR `Inter` typography helpers.

2. **`D:\game\scripts\ui\drag_joystick.gd`**
   - Added `set_input_blocked(blocked: bool)` and `is_input_blocked() -> bool` checking any visible node in group `"ui_modal"` so `DragJoystick` ignores input and cancels active drags when modal drawers are open.

3. **`D:\game\scripts\ui\upgrades_drawer.gd`**
   - Created `UpgradesDrawer` modal (in group `"ui_modal"`) with 4 tabs (`اللاعب`, `المحطات`, `المساعدين`, `ديكور`), `CoinIcon` + `Inter` Latin prices, RTL `Cairo`/`Lalezar` Arabic labels, and live refresh on `Game.cash_changed`, `Game.upgrade_changed`, `Game.station_upgraded`, `Game.helper_unlocked`, `Game.decor_unlocked`, `Game.stage_changed`, and `Game.daily_goals_updated`.
   - **Player tab**: lists `capacity`, `speed`, `bakery_speed`, `production_speed`, `collect_radius`, `tool_power` with `Lv N` and buy button (`Game.buy_upgrade`).
   - **Stations tab**: lists unlocked stations (`Game.is_station_unlocked`) with `سرعة` (`speed`), `سعة` (`capacity`), `جودة` (`quality`) axis buttons (`Game.buy_station_upgrade`).
   - **Helpers tab**: lists helpers and managers with level/upgrade buttons (`Game.buy_helper_upgrade`) or locked stage hints (`المرحلة N`).
   - **Decor tab**: lists stage decor sets (`lights`, `plants`, `banners`, `lanterns`) with `+N%` bonus, cash + token cost, and `Game.buy_decor`.

4. **`D:\game\scripts\ui\daily_goals_drawer.gd`**
   - Created `DailyGoalsDrawer` modal (in group `"ui_modal"`) showing `Game.get_daily_streak()`, `Game.decor_tokens`, the 3 goals from `Game.get_daily_goals()` with progress bar (`progress / target`), `CoinIcon` reward chips, and `استلام` buttons calling `Game.claim_daily_goal(i)`.
   - Added a compact `بدء الزحمة` button at the bottom to trigger `Game.trigger_rush_hour(25.0)` when Rush Hour is inactive and off manual cooldown (`RUSH_MANUAL_COOLDOWN_SEC = 60.0`).
   - Added static `has_claimable_goal() -> bool` helper for HUD notification badge updates.

5. **`D:\game\scripts\ui\hud.gd`**
   - Connected `Game.stage_changed` to update `StageTag` (`StageNumLabel` + `StageNameLabel`) and resize cleanly across Stages 1..10.
   - Updated `UpgradeButton` to dynamically track `Game.get_cheapest_upgrade_id()`, showing the upgrade's Arabic label, `Lv N`, `CoinIcon` + Latin cost (gold when affordable, grey when unaffordable/maxed), and buying it on press.
   - Added `RushHourBanner` (`RushHourBanner` below `StackBadge`), hidden when inactive, showing `زحمة الفطار  x2  0:24` driven by `Game.rush_hour_changed` and live countdown in `_process`.
   - Added top-right `SideMenu` (`152x64` plaques below `Wallet`) with `ترقيات` and `مهام` (with red claimable notification dot) and public hooks `add_side_menu_button(...)`, `set_side_button_badge(...)`, `register_modal_drawer(...)`, `close_all_modals(...)`, `is_any_modal_open()`, `get_upgrades_drawer()`, and `get_daily_goals_drawer()` for Phase C integration.

## Verification
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`: exited with code `0`, zero parse errors.
- `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit-after 5 res://scenes/ui/hud.tscn`: exited with code `0`, zero runtime errors.
