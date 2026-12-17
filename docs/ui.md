# UI: HUD, Menu Button, Main Menu, Credits, Character

All UI scripts are in `scripts/ui/`. Shared palette, fonts and StyleBox builders are in `ui_style.gd` (`UIStyle`). Fonts: Lalezar (titles), Cairo (Arabic body), Inter (digits).

## HUD (`hud.gd`, `scenes/ui/hud.tscn`)

- Top banner `StageProgressPanel`: full-width stage progress bar (`StageProgressBar`), percentage (`StageProgressPctLabel`), and Arabic status/missing line (`StageProgressMissingLabel`, «ناقص: ...» or «جاهز: افتح المرحلة الجديدة»), driven by `Game.get_stage_progress_info()` and throttled at `PROGRESS_REFRESH_INTERVAL = 0.20` s.
- Top-left `StageTag` (stage name + number), top-right `Wallet` (cash, `Game.format_number`), top-center `StackBadge` (carried count / capacity).
- Core station clusters (`Game.get_ground_pad_clusters()`: `bakery`, `taameya`, `cart`) are bought on ground upgrade pads (`unlock_pad.gd`); all other upgrades, stations, conveyors, helpers and decor are bought in `UpgradesDrawer` (`upgrades_drawer.gd`).
- `FloatingLayer`: pooled floating cash labels (`FLOAT_POOL_SIZE = 6`).
- Right side: ☰ `MenuButton` (`menu_icon.gd`) opening the pause sheet; below it `SideMenu` with `upgrades` «ترقيات» (`UpgradesBtn`), `daily_goals` «مهام», `branches` «فروع», `character` «شخصيتي».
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

## ☰ pause sheet (`pause_sheet.gd`)

Opened by `HUD.open_pause_sheet()`, which closes drawers, blocks joystick input and pauses the tree. Items: «كمّل اللعب» (resume), «الإعدادات» with «الصوت» and «الموسيقى» toggles (`Game.set_sound_enabled`, `Game.set_music_enabled`, stored in `user://settings.json`), «الحقوق» (credits), «القائمة الرئيسية» (calls `Game.save_game()` first; if saving fails it shows an error with retry / leave-without-saving options).

## Main menu (`main_menu_overlay.gd`)

Shown at launch unless skipped (see [Architecture](architecture.md)). Uses the app icon art with the title «ملك الفول».

- «كمل» is visible only when `Game.inspect_save_file()` is valid; emits `continue_requested` -> `HUD._on_main_menu_continue()` -> `Game.load_game(true)`.
- «لعبة جديدة» emits `new_game_requested`; if a valid save exists it first shows a reset confirmation («لعبة جديدة؟», «امسح وابدأ من جديد» / «إلغاء»). Then `Game.start_new_game(true)`.
- «الإعدادات» and «الحقوق» buttons.
- Save summary line: «آخر حفظ: المرحلة N · name · cash».
- Returning from the pause sheet uses `HUD.open_main_menu()`.

## Credits (`credits_overlay.gd`)

«الحقوق» screen. Shows `res://assets/CREDITS.txt` if present and non-empty; otherwise a built-in placeholder listing the fonts. `assets/CREDITS.txt` lists the 3D asset sources (KayKit, Kenney, Quaternius, Poly Pizza; CC0 1.0), the fonts, and a placeholder section for planned Meshy-generated items (CC BY 4.0 attribution).

## Character, skins, outfits, name

Presets are constants in `game.gd`: `CHARACTER_PRESETS` (`moallem`, `ostaz`, `shatra`, `chef`), `SKIN_PRESETS` (`warm`, `light`, `bronze`, `deep`), `OUTFIT_PRESETS` (`classic`, `emerald`, `royal`, `crimson`). Setters `set_player_name` (trimmed, max 20 chars, default «المعلم»), `set_player_character`, `set_player_skin`, `set_player_outfit` emit `character_customized`, which `player.gd` applies with `apply_character_appearance()`. Saved under `character` in the save file.

## Conventions

- UI strings are Egyptian Arabic; numbers are always Latin digits (`Game.format_number`).
- Use existing `UIStyle` helpers and procedural icons (`coin_icon.gd`, `lock_icon.gd`, `menu_icon.gd`, `stack_icon.gd`, `arrow_up_icon.gd`).
