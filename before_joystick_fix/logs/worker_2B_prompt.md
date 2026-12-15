You are Worker 2B for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY CREATE OR MODIFY THESE FILES:
- D:\game\scripts\ui\ui_style.gd
- D:\game\scripts\ui\hud.gd
- D:\game\scripts\ui\upgrades_drawer.gd
- D:\game\scripts\ui\branch_map_drawer.gd
- D:\game\scripts\ui\daily_goals_drawer.gd
- D:\game\scripts\ui\offline_modal.gd
- D:\game\scripts\ui\character_drawer.gd (NEW)

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

RULES:
- Latin (English) digits ONLY in ALL UI text (0-9), even inside Arabic strings! Never use Arabic-Indic digits. Never use "جنيه".
- All Arabic labels must use Cairo or Lalezar font with `rtl = true` (`text_direction = TEXT_DIRECTION_RTL`, `language = "ar"`), and numeric/Latin labels must use Inter with `rtl = false`.
- Keep pinch zoom (`ZoomInBtn`/`ZoomOutBtn`), touch fixes, `DragJoystick` blocked controls & modal registration, `SmoothScrollContainer` smooth scrolling, level gating (`«يفتح في لفل N»` with `LockIcon`), and `«زباين أكتر»` working 100%!
- Avoid generic/AI visuals — keep and enrich the warm Egyptian tin-plaque Cairo aesthetic (cream `#F4E8CC`, dark green `#1F4F4C`, teal `#2E7A74`, gold `#E0B23A`, ink `#2A211B`).

EXISTING APIs YOU CAN CALL (implemented in Wave 1):
- `Game`:
  - `cash_bn: BigNumber`, `cash: int`, `lifetime_earnings_bn: BigNumber`, `total_stars_earned: int`, `prestige_currency: int`, `prestige_count: int`.
  - `format_number(val)` (accepts int, float, or BigNumber — formats K/M/B/T/aa/ab/...).
  - `upgrade_cost_bn(id)`, `station_upgrade_cost_bn(st_id, axis)`, `helper_upgrade_cost_bn(h_id)`, `sub_upgrade_cost_bn(sub_id)`, `decor_cash_cost_bn(stage, decor_id)` (or fallback `*_cost`).
  - `is_upgrade_requirements_met(id) -> bool`, `get_upgrade_missing_text(id) -> String`, `get_sub_upgrades_for(main_upgrade_id) -> Array`, `is_sub_upgrade_completed(sub_id) -> bool`, `is_sub_upgrade_unlocked(sub_id) -> bool`, `buy_sub_upgrade(sub_id) -> bool`, `_sub_upgrades_cfg: Dictionary`.
  - Signal `sub_upgrade_completed(sub_id: String)`.
  - `get_max_stage_count() -> int` (16), `get_prestige_generations() -> Array` (6 generations), `get_current_generation_info() -> Dictionary`.
  - Character customization: `player_name`, `player_character`, `player_skin`, `player_outfit`, `set_player_name(s)`, `set_player_character(id)`, `set_player_skin(id)`, `set_player_outfit(id)`, `get_character_presets()`, `get_skin_presets()`, `get_outfit_presets()`, signal `character_customized(char_id, skin_id, outfit_id, display_name)`.
  - New helpers in `_helpers_cfg`: `cook`, `cleaner`, `tea_boy`, `fryer_chef`, `cashier` (plus `branch_manager_11`..`branch_manager_16`).

DETAILED TASKS:

1. D:\game\scripts\ui\ui_style.gd (Feature #11 UI Polish):
   - Keep all existing constants and methods (`get_fonts`, `make_plaque_style`, `style_label`, `apply_button_styles`, `build_modal_shell`) intact!
   - Polish `make_plaque_style` subtly with clean corner detail (`corner_detail = 6`) and add helper `make_subtle_inset_style(bg, border, radius)` and `style_line_edit(le, font, font_size, color)` for the character name input.

2. D:\game\scripts\ui\hud.gd (CTO Throttled UI + Feature #7 Hold-to-Upgrade + Feature #10 Player Name & Wardrobe Button + BigNumber):
   - **CTO PERFORMANCE FIX — THROTTLED `cash_changed` AT 4–10 Hz**:
     - Do NOT run `_refresh_wallet()`, `_refresh_upgrade_button()`, `_refresh_branches_badge()` on every single `cash_changed` signal!
     - Track `const UI_REFRESH_INTERVAL := 0.12` (~8.3 Hz, inside 4–10 Hz), `var _ui_dirty: bool = false`, `var _ui_refresh_accum: float = 0.0`, `var _hud_refresh_count: int = 0` (`func get_hud_refresh_count() -> int`).
     - In `_on_cash_changed`: accumulate floating cash delta (using `BigNumber` via `Game.cash_bn` so huge earnings work!), set `_ui_dirty = true`.
     - In `_process(delta)`: if `_ui_dirty`, increment `_ui_refresh_accum += delta`; when `_ui_refresh_accum >= UI_REFRESH_INTERVAL`, reset accum & flush `_refresh_wallet()`, `_refresh_upgrade_button()`, `_refresh_branches_badge()`, increment `_hud_refresh_count`.
     - Still flush immediately on `upgrade_changed`, `stage_changed`, `sub_upgrade_completed`, `prestige_completed` so taps feel instant!
   - **FEATURE #7 — HOLD-TO-UPGRADE ON MAIN HUD `UpgradeButton`**:
     - Connect `_upgrade_button.button_down` and `_upgrade_button.button_up` (plus `mouse_exited`? Careful: on mobile touch keep holding until `button_up` or release!).
     - Keep single tap via `pressed` (or trigger first purchase on `button_down` and suppress duplicate `pressed` if already fired on `button_down` — wait: if someone connects/triggers `button.pressed.emit()` in tests, `pressed` MUST still work! Best pattern: single tap fires via `pressed` as usual; while `button_down` is active, after `HOLD_INITIAL_DELAY = 0.32` s, fire repeat `Game.buy_upgrade(_tracked_upgrade_id)` every `HOLD_REPEAT_INTERVAL = 0.08` s, setting a `_hold_did_repeat = true` flag so releasing after a hold doesn't fire an extra `pressed`! Stop immediately on `button_up`, if `buy_upgrade` returns `false`, if cash runs out, if maxed, or if locked!).
     - Expose `func is_hold_upgrading() -> bool` for verification.
   - **FEATURE #10 — CHARACTER NAME IN HUD + WARDROBE BUTTON**:
     - Display `Game.player_name` on a neat compact Cairo plaque directly below/attached to `StageTag` (e.g. `PlayerNamePlaque`, dark teal/cream pill, `mouse_filter = MOUSE_FILTER_IGNORE`, right-aligned Cairo font, updated on `Game.character_customized` and `stage_changed` and `_ready()`). Make sure it does NOT overlap `ZoomControls` (shift `_zoom_controls.offset_top` down slightly from `184` to `236` if `PlayerNamePlaque` sits at `top=168..220`!).
     - Instantiate `CharacterDrawerScript` (`res://scripts/ui/character_drawer.gd`) as `CharacterDrawer`, register via `register_modal_drawer(_character_drawer)`, expose `func get_character_drawer() -> Control`.
     - Add side-menu button `add_side_menu_button("character", "شخصيتي", _toggle_character_drawer, UIStyle.RED, UIStyle.CREAM, "CharacterBtn")` (automatically registered as blocked control on `DragJoystick`!).
   - **BigNumber Display**:
     - Use `Game.format_number(Game.cash_bn)` for `_wallet_label`, `Game.upgrade_cost_bn(_tracked_upgrade_id)` and `Game.cash_bn.gte(cost_bn)` in `_refresh_upgrade_button()`, and `BigNumber` delta for `_spawn_floating_cash(amount_bn, screen_pos)`.

3. D:\game\scripts\ui\upgrades_drawer.gd (CTO Throttled Refresh + Feature #7 Hold-to-Upgrade + Feature #9 Sub-Upgrades UI + New Helpers + BigNumber):
   - **CTO PERFORMANCE FIX & HOLD SAFETY — IN-PLACE REFRESH + THROTTLED `cash_changed`**:
     - Throttle `_on_cash_changed` refreshes to `0.12` s (~8.3 Hz) in `_process(delta)` using `_cash_dirty = true`.
     - CRITICAL FOR HOLD-TO-UPGRADE: On `upgrade_changed`, `station_upgraded`, `helper_unlocked` — DO NOT call `_rebuild_list()` (which destroys the currently-held Button mid-hold and breaks hold-repeat AND causes scroll jitter)! Instead, call `_refresh_cards_in_place()` (running all `_refresh_callbacks`) so labels, costs, levels, and button enabled states update instantly in-place WITHOUT destroying buttons! Only call `_rebuild_list()` on tab switch, `stage_changed`, `decor_unlocked`, `sub_upgrade_completed`, or when opening the drawer!
   - **FEATURE #7 — HOLD-TO-UPGRADE ON ALL BUY BUTTONS IN `UpgradesDrawer`**:
     - Add a clean helper `_attach_hold_repeat(btn: Button, buy_callable: Callable)` used on:
       - Player tab upgrade buttons (`Game.buy_upgrade`)
       - Stations tab axis buttons (`Game.buy_station_upgrade`)
       - Helpers tab buy buttons (`Game.buy_helper_upgrade`)
     - Behavior:
       - Track `_held_btn: Button`, `_held_callable: Callable`, `_hold_elapsed: float`, `_hold_repeat_accum: float`, `_hold_did_repeat: bool`.
       - On `btn.button_down`: start tracking this button (`_held_btn = btn`, `_held_callable = buy_callable`, `_hold_elapsed = 0.0`, `_hold_did_repeat = false`).
       - In `_process(delta)`: if `_held_btn != null`:
         - If not `is_instance_valid(_held_btn)` or not `visible` or `_held_btn.disabled` or (`_scroll != null` and `_scroll.has_method("is_dragging")` and `_scroll.call("is_dragging")`) or (`_scroll != null` and `_scroll.should_ignore_button_press()`): cancel hold!
         - Increment `_hold_elapsed += delta`. Once `_hold_elapsed >= 0.30`: increment `_hold_repeat_accum += delta`; every `0.075` s, call `_held_callable.call()`. If it returns `false` (cash ran out / maxed / locked), cancel hold immediately! Otherwise set `_hold_did_repeat = true`.
       - On `btn.button_up`: cancel hold.
       - On `btn.pressed`: if `_scroll != null and _scroll.should_ignore_button_press()`: return; if `_hold_did_repeat` (for this button): reset flag and return (avoid double-buy on release); else call `buy_callable.call()`.
       - Notice this works BOTH for real touch/mouse holds AND for programmatic test `button_down` holds AND for normal single `pressed` taps!
   - **FEATURE #9 — SUB-UPGRADES REQUIRED BEFORE MAIN UPGRADE**:
     - Update `_build_player_tab()` (and add Specialty Upgrades section right inside Player tab OR show sub-upgrades for any upgrade that has `requires` / `Game.get_sub_upgrades_for(up_id)`):
       - Include `PLAYER_TRACK_IDS` (`capacity`, `bakery_speed`, `production_speed`, `speed`, `collect_radius`, `more_customers`, `tool_power`) PLUS specialty upgrades (`foul_oil`, `shakshuka_menu`, `ghee_foul_menu`, `stuffed_taameya_menu`, `pastrami_menu`, `vip_lounge`, `royal_menu`, `nile_terrace`, `flagship_crown`) so players can see & buy sub-upgrades and specialty main upgrades right in the drawer!
       - For any upgrade with sub-upgrades (`Game.get_sub_upgrades_for(up_id)` non-empty):
         - Inside that upgrade's card (below the main row), render a neat sub-upgrades strip showing each sub-upgrade:
           - If completed: green check pill `"تم ✓"` + sub-upgrade label.
           - If not completed: compact gold/grey buy button with CoinIcon + `Game.format_number(sub_cost_bn)` + sub-upgrade label calling `Game.buy_sub_upgrade(sub_id)`.
         - When the main upgrade is level-unlocked (`is_upgrade_unlocked_for_level(up_id)`) BUT its sub-upgrades are NOT all completed (`not Game.is_upgrade_requirements_met(up_id)`):
           - Disable the main upgrade buy button (grey locked style) AND show a clear Arabic missing-requirements label: `"مقفل — أكمل: %s" % Game.get_upgrade_missing_text(up_id)`!
           - Once all sub-upgrades are bought, `sub_upgrade_completed` triggers `_rebuild_list()` and the main upgrade unlocks cleanly!
   - **NEW HELPERS IN HELPERS TAB**:
     - Update `HELPER_ORDER` and `HELPER_FALLBACK_LABELS` to include ALL helpers in logical unlock order:
       `["cook", "shop_boy", "server", "cleaner", "conveyor", "tea_boy", "waiter", "fryer_chef", "manager_bakery", "manager_cart", "cashier", "delivery_rider", "manager_kitchen", "branch_manager_7", "branch_manager_8", "branch_manager_9", "branch_manager_10", "branch_manager_11", "branch_manager_12", "branch_manager_13", "branch_manager_14", "branch_manager_15", "branch_manager_16"]`.
     - Preserve `LockIcon` + `"يفتح في لفل N"` (Latin digits!) for all level-locked items!
   - **BigNumber Compatibility**:
     - Use `Game.upgrade_cost_bn`, `Game.station_upgrade_cost_bn`, `Game.helper_upgrade_cost_bn`, `Game.sub_upgrade_cost_bn`, `Game.decor_cash_cost_bn` and `Game.cash_bn.gte(...)` everywhere!

4. NEW FILE: D:\game\scripts\ui\character_drawer.gd (Feature #10 — Character / Wardrobe Screen):
   - Small, tasteful tin-plaque modal using `UIStyle.build_modal_shell(self, "تخصيص الشخصية", _fonts, close_drawer)` (panel size ~`900 x 1140`), `add_to_group("ui_modal")`, `open_drawer()` / `close_drawer()`, dim tap closes.
   - Sections (inside `SmoothScrollContainer` so it always fits comfortably on any phone aspect ratio):
     1. **Name Card (`اسم الشخصية`)**:
        - Styled `LineEdit` (`name = "NameInput"`, max_length = 20, placeholder `"اكتب اسمك..."`, Cairo font, prefilled with `Game.player_name`) + gold `"حفظ"` button (`name = "SaveNameBtn"`). Pressing Save or `text_submitted` calls `Game.set_player_name(name_input.text)`!
     2. **Character Archetype Selector (`اختر الشخصية`)**:
        - 2x2 grid of buttons from `Game.get_character_presets()` (`moallem`, `shab`, `hagga`, `usta`, named `CharBtn_<id>`). Active selection highlighted in gold with teal border; tapping calls `Game.set_player_character(id)`!
     3. **Skin Tone Selector (`لون البشرة`)**:
        - Row of 4 swatch buttons from `Game.get_skin_presets()` (`light`, `warm`, `bronze`, `deep`, named `SkinBtn_<id>`) with a colored circular/rounded swatch + Arabic label. Tapping calls `Game.set_player_skin(id)`!
     4. **Outfit Selector (`الملابس والألوان`)**:
        - Grid/list of 5 outfit buttons from `Game.get_outfit_presets()` (`classic`, `teal_cairo`, `royal_gold`, `street_red`, `alex_blue`, named `OutfitBtn_<id>`) showing dual color preview swatches (robe + apron) + Arabic label. Tapping calls `Game.set_player_outfit(id)`!
   - Updates active button highlights immediately on `Game.character_customized` and on `open_drawer()`.
   - Make sure `LineEdit` and buttons work cleanly with `SmoothScrollContainer` (`mouse_filter` set properly).

5. D:\game\scripts\ui\branch_map_drawer.gd, daily_goals_drawer.gd, offline_modal.gd:
   - `branch_map_drawer.gd`:
     - Build rows for ALL `Game.get_max_stage_count()` stages (1..16, including Minya, Cairo, Alexandria!).
     - Throttle `_on_cash_changed` in-place updates to `0.15`s.
     - Use `BigNumber` (`Game.get_branch_passive_cash_bn(s)`, `Game.format_number(...)`).
     - In Prestige panel: display current generation title & number (`الجيل N / 6` from `Game.get_current_generation_info()`), lifetime earnings (`Game.format_number(Game.lifetime_earnings_bn)`), total stars earned + spendable stars, exact multiplier (`x%.2f`), reward stars (`+N`), and a clear short note `"يبدأ جيل جديد بتصفير النقود والأكل مع الاحتفاظ بالنجوم والمزايا"` so Feature #8 is crystal clear!
     - Check `has_branch_notification()` across `range(7, Game.get_max_stage_count() + 1)`.
   - `daily_goals_drawer.gd` & `offline_modal.gd`:
     - Format all cash values with `Game.format_number(...)` (`BigNumber`-safe, including `get_pending_offline_cash_bn()`).

After editing, run:
`D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero parse/load errors! Summarize all changes concisely at the end.
