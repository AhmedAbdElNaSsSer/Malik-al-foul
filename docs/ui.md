# UI: HUD, Menu Button, Main Menu, Credits, Character

All UI scripts are in `scripts/ui/`. Shared palette, fonts and StyleBox builders are in `ui_style.gd` (`UIStyle`). Fonts: Lalezar (titles), Cairo (Arabic body), Inter (digits).

## HUD (`hud.gd`, `scenes/ui/hud.tscn`)

- Top banner `StageProgressPanel`: full-width stage progress bar (`StageProgressBar`), percentage (`StageProgressPctLabel`), and Arabic status/missing line (`StageProgressMissingLabel`, «ناقص: ...» or «جاهز: افتح المرحلة الجديدة»), driven by `Game.get_stage_progress_info()` and throttled at `PROGRESS_REFRESH_INTERVAL = 0.20` s.
- Top-left: ☰ `MenuButton` (procedural `menu_icon.gd`) opening the pause modal, with `StageTag` beside it (stage name + number). Top-right `Wallet` (cash, `Game.format_number`), top-center `StackBadge` (carried count / capacity).
- Stage arrival banner (`_show_arrival` / `_show_arrival_text`): reads `arrival_text` from the stage config in `data/economy.json`. It shows when advancing to the next stage and on New Game (`Game.new_game_started`) for the current stage (Stage 1 has its own opening line). Non-blocking, RTL, fades after 3.5 s.
- Main menu overlay (`scenes/main_menu.tscn`, `scripts/main_menu.gd`, `CanvasLayer` layer 2) sits above the live 3D world; `HUD.set_hud_visible()` hides the HUD root while the menu is open.
- Core station clusters (`Game.get_ground_pad_clusters()`: `bakery`, `taameya`, `cart`) are bought on ground upgrade pads (`unlock_pad.gd`); all other upgrades, stations, conveyors, helpers and decor are bought in `UpgradesDrawer` (`upgrades_drawer.gd`).
- `FloatingLayer`: pooled floating cash labels (`FLOAT_POOL_SIZE = 6`).
- Top-left: ☰ `MenuButton` (`menu_icon.gd`) opening the pause modal; right side `SideMenu` with `upgrades` «ترقيات» (`SideBtn_upgrades`), `daily_goals` «مهام», `branches` «فروع» (`BranchesBtn`).
- Player name plaque (`_setup_player_name_plaque`), rush hour banner (`_setup_rush_banner`), zoom buttons (`_setup_zoom_controls`).
- HUD refresh is throttled (`UI_REFRESH_INTERVAL = 0.12`).
- Modal drawers are registered with `register_modal_drawer()`; `close_all_modals()` and `is_any_modal_open()` manage them. Drawers use `SmoothScrollContainer` for touch scrolling.
- Android back (`NOTIFICATION_WM_GO_BACK_REQUEST`, with `application/config/quit_on_go_back=false` in `project.godot`): routed from `AppLifecycle` (`scripts/core/app_lifecycle.gd`) to `HUD.handle_back_request()`. Priority order: closes `CreditsOverlay` if open; ignores while `MainMenuOverlay` is open (its own dialog handler closes confirm/settings popups); resumes gameplay if `PauseSheet` is open; closes any open modal drawer; otherwise writes `Game.save_game()` immediately and opens `PauseSheet`.
- Leaving the app (`NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_APPLICATION_FOCUS_OUT`): `AppLifecycle` saves immediately, releases joystick drag input (`DragJoystick` also resets on both `PAUSED` and `FOCUS_OUT`), pauses the scene tree, and opens `PauseSheet` unless already open or in the main menu. On return (`RESUMED` / `FOCUS_IN`), the game stays paused on `PauseSheet` until the player taps «كمّل اللعب»; if offline earnings were awarded for a >= 60 s gap, `OfflineModal` is shown underneath and revealed on resume.

## Drawers

| Drawer | Script | Content |
| --- | --- | --- |
| Upgrades «ترقيات» | `upgrades_drawer.gd` | Top «المرحلة الجاية» card (`get_stage_progress_info`), 6 non-ground tabs (`الخدمة`, `أنا`, `المنيو`, `المساعدين`, `الديكور`, `إضافات`), row cap + «عرض المزيد», live 0.12 s refresh |
| Missions & daily goals «مهام» | `daily_goals_drawer.gd` | Two tabs: Stage missions («مهام المرحلة») and Daily goals («المهام اليومية»), streak, decor tokens, manual rush hour |
| Branch map «فروع» | `branch_map_drawer.gd` | 16 stages, travel with `switch_stage`, branch passive cash, prestige and star perks, generation title |
| Character «شخصيتي» | `character_drawer.gd` | Name, character, skin, outfit |
| Offline earnings | `offline_modal.gd` | Opens on `offline_earnings_ready` |

## ☰ pause modal (`scripts/ui/pause_menu.gd`)

Built by the HUD (`_setup_menu_button`, `register_modal_drawer`) as `PauseMenu` in `ModalsLayer` with `PROCESS_MODE_ALWAYS`. Opened by the HUD ☰ `MenuButton` (`HUD.open_pause_menu()`): it closes drawers, saves the game, blocks joystick input (`set_input_blocked(true)` resets touch state) and pauses the tree. Items: «متابعة اللعب» (resume), «القائمة الرئيسية» (closes, saves, opens the main menu overlay via the `main_menu` group), «لعبة جديدة» (same reset confirmation as the main menu before `Game.start_new_game()`), and a sound toggle (`Game.toggle_sound()`, master bus mute, stored in `user://settings.json`). `close_drawer()` aliases `close_menu()` so `HUD.close_all_modals()` unpauses correctly.

## Main menu (`scenes/main_menu.tscn`, `scripts/main_menu.gd`)

`MainMenu` is a `CanvasLayer` (layer 2) instanced in `scenes/main.tscn`; `main.gd` opens it deferred at boot, above the live 3D world with a light golden-hour grade (`MenuBackdrop`) so the hara scene shows through. Its `Root` control is in groups `ui_modal` and `main_menu`. Built in code with `UIStyle`, `scripts/ui/menu_widgets.gd` (`build_modal`, `style_button`, `make_text_button`, `make_icon_button`), `scripts/ui/confirm_dialog.gd`, `scripts/ui/corner_rivets.gd` and procedural icons (`coin_icon.gd`, `gem_icon.gd`, `gear_icon.gd`, `speaker_icon.gd`, `play_icon.gd`, `star_icon.gd`, `cart_icon.gd`, `trophy_icon.gd`).

- Layout matches `design/07-main-menu-ref.jpg` (1080x1920 canvas, anchors for taller screens): top-left dark charcoal rounded-square gear/sound buttons; top-right dark slate capsules with coin + gem (decor tokens) counters, each with a green «+» badge, and a brown/gold «المرحلة N» pill below; centered `TitleCartouche` control: gold-beveled dark wood frame with pointed crest, side lobes, bottom point, mosaic diamond band and dark chocolate field holding the two-line extruded gold «ملك / الفول» title and the `ParchmentRibbon` «فول وطعمية»; bottom stack with the teal-rim / brown wood frame (corner rivets) and glossy green «استمرار اللعب» button carrying a cream pill «المرحلة N - اسم المرحلة», and the gold-rim glossy amber «لعبة جديدة» button with a sparkling star; full-width `WoodenBottomBar` with teal/gold top trim and tan buttons «المتجر» (cart icon) and «الإنجازات» (trophy icon).
- «استمرار اللعب» is enabled only when `Game.has_save()` (a parseable `user://save.json` with `current_stage`); otherwise it is disabled, grey, and both stage pills are hidden. Pressing it closes the menu and resumes the already-loaded game state / current stage.
- «المتجر» closes the menu and calls `HUD.open_drawer_by_id("upgrades")` (the upgrades/shop drawer); «الإنجازات» opens the daily goals / missions drawer (`"daily_goals"`).
- «لعبة جديدة»: if `Game.has_progress()` (save exists, or current stage/cash/progress non-zero) it opens `ConfirmDialog` («لعبة جديدة؟» + warning that progress resets to Stage 1, buttons «إلغاء» / «ابدأ من جديد»). Only on confirm does it close the menu and call `Game.start_new_game()` (`reset_save()`, `save_game()`, emits `new_game_started` so the HUD shows the Stage 1 arrival line). Without any progress it starts immediately.
- Settings/Info modal: sound toggle («الصوت: مفتوح» / «الصوت: مقفول»), game title/tagline, current stage and cash, version, «تمام».
- The menu closes before new game so the HUD arrival banner is visible.

## Sound setting (`game.gd`)

`Game.sound_enabled` (default true), `Game.set_sound_enabled()`, `Game.toggle_sound()` and `sound_changed(enabled)`. Persisted in `user://settings.json` (`SETTINGS_PATH`, outside the save so `reset_save()` keeps the preference); applied with `AudioServer.set_bus_mute` on the Master bus. Existing saves are unchanged.

## Credits (`credits_overlay.gd`)

«الحقوق» screen. Shows `res://assets/CREDITS.txt` if present and non-empty; otherwise a built-in placeholder listing the fonts. `assets/CREDITS.txt` lists the 3D asset sources (KayKit, Kenney, Quaternius, Poly Pizza; CC0 1.0), the fonts, and a placeholder section for planned Meshy-generated items (CC BY 4.0 attribution).

## Character, skins, outfits, name

Presets are constants in `game.gd`: `CHARACTER_PRESETS` (`moallem`, `ostaz`, `shatra`, `chef`), `SKIN_PRESETS` (`warm`, `light`, `bronze`, `deep`), `OUTFIT_PRESETS` (`classic`, `emerald`, `royal`, `crimson`). Setters `set_player_name` (trimmed, max 20 chars, default «المعلم»), `set_player_character`, `set_player_skin`, `set_player_outfit` emit `character_customized`, which `player.gd` applies with `apply_character_appearance()`. Saved under `character` in the save file.

## Conventions

- UI strings are Egyptian Arabic; numbers are always Latin digits (`Game.format_number`).
- Use existing `UIStyle` helpers and procedural icons (`coin_icon.gd`, `lock_icon.gd`, `menu_icon.gd`, `stack_icon.gd`, `arrow_up_icon.gd`).
