# Task 041 — Main menu, HUD ☰ pause modal and Stage 1 arrival line

Egyptian-themed main menu overlay for «ملك الفول» matching `design/07-main-menu-ref.jpg` (included in this branch), an in-game ☰ pause modal, sound mute persisted in settings, and a Stage 1 `arrival_text` shown on New Game. Only UI/menu code and `data/economy.json` changed; Stage 1-5 gameplay, economy numbers and save format are untouched (existing saves load unchanged).

## What was done

### Main menu (`scenes/main_menu.tscn`, `scripts/main_menu.gd`)

- `MainMenu` is a `CanvasLayer` (layer 2) instanced in `scenes/main.tscn`; `scripts/main.gd` calls `open_menu()` deferred at boot. It overlays the live 3D world with a warm gradient backdrop (`MenuBackdrop`, plus teal/gold bottom trim) and hides the HUD root via `HUD.set_hud_visible(false)`. It never pauses the tree, so boot stays fast and the world stays live behind the overlay.
- Layout built in code (1080x1920 canvas, anchors for taller screens):
  - Top bar: settings/info gear button, sound mute button (procedural speaker icon, red X when muted), and a cream cash pill with coin icon and `Game.format_number(Game.cash)` (Latin digits); a brown pill under it shows the saved stage «المرحلة N» when a save exists.
  - Title plaque: teal rim, brown wood inner frame, gold mosaic tile rows, «ملك الفول» in Lalezar (RTL, SALE yellow with ink outline and shadow) and a cream ribbon «فول وطعمية».
  - Primary «استمرار اللعب»: teal rim, brown wood frame, glossy green button with gold play triangle and a cream stage pill «المرحلة N». Enabled only when `Game.has_save()` (parseable `user://save.json` with `current_stage`); otherwise it is disabled, grey, and both stage pills are hidden. Pressing it closes the menu and resumes the already-loaded game state/current stage.
  - Secondary «لعبة جديدة»: gold rim, glossy warm gold button with star icon. When `Game.has_progress()` it opens `scripts/ui/confirm_dialog.gd` («لعبة جديدة؟», body warning that progress resets to Stage 1 with Latin digit, buttons «إلغاء» / «ابدأ من جديد»); only confirm calls `Game.start_new_game()`. Without any progress it starts immediately.
  - Settings/Info modal: sound toggle («الصوت: مفتوح» / «الصوت: مقفول»), title/tagline, current stage and cash, «الإصدار 1.0», «تمام».
- Arabic text uses `UIStyle.style_label(..., rtl=true)`; numbers use `Game.format_number()`.

### HUD ☰ and pause modal (`scripts/ui/hud.gd`, `scripts/ui/pause_menu.gd`)

- `MenuButton` (☰, procedural `scripts/ui/menu_icon.gd`) sits in the HUD top-left corner at (44, 74); `StageTag` shifts right to offset 152 so nothing overlaps. It is registered as a joystick blocked control.
- `PauseMenu` is registered in `ModalsLayer` with `register_modal_drawer()` and `PROCESS_MODE_ALWAYS`. Opening it (`HUD.open_pause_menu()` via ☰) closes open drawers, calls `Game.save_game()`, blocks joystick input (`set_input_blocked(true)` resets touch state) and pauses the tree.
- Items: «متابعة اللعب» (resume), «القائمة الرئيسية» (closes, saves, opens the main menu via the `main_menu` group), «لعبة جديدة» (same confirmation dialog as the main menu, then `Game.start_new_game()`), and a sound toggle row with speaker icon + state text. `close_drawer()` aliases `close_menu()` so `HUD.close_all_modals()` unpauses correctly. Existing HUD buttons, drawers, upgrades tab and stage progress bar are unchanged.

### Sound toggle (`scripts/autoload/game.gd`)

- New `sound_enabled` (default true), `set_sound_enabled()`, `toggle_sound()`, `sound_changed(enabled)`; mutes the Master bus with `AudioServer.set_bus_mute`. Persisted in `user://settings.json` (`SETTINGS_PATH`), separate from `user://save.json` so saves stay compatible and `reset_save()` keeps the preference.

### Game helpers and Stage 1 arrival (`scripts/autoload/game.gd`, `scripts/ui/hud.gd`, `data/economy.json`)

- `Game.has_save()`, `Game.has_progress()`, `Game.start_new_game()` (`reset_save()`, `save_game()`, emits `new_game_started`).
- `data/economy.json`: Stage 1 now has `"arrival_text": "أهلًا بيك يا معلم! نوّرت الحارة، يلا نبدأ الفول من الأول"`.
- `hud.gd`: `_show_arrival()` split into `_show_arrival_text()`; `_on_new_game_started()` shows the current stage's arrival line after a New Game (both from the main menu and from the pause modal). The menu/pause modal close before starting so the banner is visible (HUD root shown, tree unpaused).

### Shared UI helpers

- `scripts/ui/menu_widgets.gd`: `build_modal()` (dim + centered cream panel with dark-green header and red X), `style_button()`, `make_text_button()`, `make_icon_button()` reused by the main menu, settings modal, confirm dialog and pause modal.
- Procedural icons: `scripts/ui/gear_icon.gd`, `speaker_icon.gd`, `play_icon.gd`, `star_icon.gd`, `menu_icon.gd`.

### Reference-matched redesign (`design/07-main-menu-ref.jpg`)

The first pass used a simple gradient backdrop and plain rounded plaques. The menu was rebuilt to follow the mockup closely:

- Backdrop: light golden-hour grade over the live hara scene (dark only at the top edge and above the bottom bar) so the street scene reads as the illustration.
- Top bar: dark charcoal rounded-square gear/sound buttons with a top highlight; top-right dark slate capsules holding a gold coin counter (cash) and a purple faceted gem counter (`Game.decor_tokens`), each with a green «+» badge, and a brown/gold «المرحلة N» pill under them.
- Title: `TitleCartouche` custom-drawn control — dark wood frame with gold bevel, pointed top crest, side lobes, bottom point, cream mosaic band with alternating teal/gold/orange diamond tiles, corner rivets and dark chocolate inner field; two-line extruded gold title «ملك / الفول» (dark extrusion label under the gold face) and a custom-drawn `ParchmentRibbon` with folded end tabs, highlight and creases carrying «فول وطعمية».
- Buttons: «استمرار اللعب» now has a layered teal rim → teal panel → brown wood frame with gold trim and corner rivets (`corner_rivets.gd`) → glossy green face (top highlight strip) with play triangle, and its cream pill reads «المرحلة N - اسم المرحلة». «لعبة جديدة» has a gold/brown rim, glossy amber face and a star with sparkles (`star_icon.gd` `sparkles`). Gloss, rivets and icon colors were tuned after screenshot review.
- Bottom bar: full-width `WoodenBottomBar` custom-drawn wooden plank footer with teal/gold top trim, grain and seams; two tan gold-trimmed buttons «المتجر» (procedural `cart_icon.gd`) and «الإنجازات» (procedural `trophy_icon.gd`). They close the menu and call `HUD.open_drawer_by_id("upgrades" | "daily_goals")`, opening the existing upgrades and missions drawers.

### Files touched

- Modified: `data/economy.json`, `scenes/main.tscn`, `scripts/main.gd`, `scripts/autoload/game.gd`, `scripts/ui/hud.gd`, `scripts/ui/star_icon.gd`, `docs/ui.md`, `docs/testing.md`, `docs/tasks/README.md`.
- Added: `scenes/main_menu.tscn`, `scripts/main_menu.gd`, `scripts/ui/menu_widgets.gd`, `scripts/ui/confirm_dialog.gd`, `scripts/ui/pause_menu.gd`, `scripts/ui/menu_icon.gd`, `scripts/ui/gear_icon.gd`, `scripts/ui/speaker_icon.gd`, `scripts/ui/play_icon.gd`, `scripts/ui/star_icon.gd`, `scripts/ui/gem_icon.gd`, `scripts/ui/cart_icon.gd`, `scripts/ui/trophy_icon.gd`, `scripts/ui/corner_rivets.gd`, `tests/main_menu_test.gd`, `docs/tasks/041-main-menu.md`, `design/07-main-menu-ref.jpg`.

## How to test (headless)

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$original = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --quit
    foreach ($suite in 'stage1_hara','upgrades_tab_test') {
        $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
        & $godot --headless --path . --fixed-fps 60 --script "tests/$suite.gd"
    }
    $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid())
    & $godot --headless --path . --script tests/main_menu_test.gd
} finally { $env:APPDATA = $original }
```

Each run gets a fresh `APPDATA` so the real user save is never touched.

## Problems hit and fixes

- Boot tests (`stage1_hara`, `upgrades_tab_test`) instantiate `scenes/main.tscn` directly without any "skip menu" call. Pausing the tree or disabling physics under the menu would freeze customers/player frames and break them. The main menu therefore overlays the live world without pausing; the joystick is neutralised by `register_modal` + the full-rect `Root` control (`ui_modal` group), and `HUD.set_hud_visible(false)` only toggles the HUD root's `visible` flag, which the suites' own-property checks (`hud._arrival.visible`, `hud._stage_progress.visible`, drawer/card `.visible`) do not depend on. Both suites still pass unchanged.
- Pausing with the tree while the joystick finger was held could leave a stale touch vector after resume, because `DragJoystick._input` stops running while paused. `PauseMenu.open_menu()` calls `set_input_blocked(true)` before pausing, which resets all touch state; `close_menu()` unblocks after unpausing.
- `HUD.close_all_modals()` calls `close_drawer()` when present, else sets `visible = false`; without an alias it would hide the pause modal without unpausing. Added `PauseMenu.close_drawer() -> close_menu()`.
- Showing the Stage 1 arrival banner while the menu was still open would have faded behind the overlay; the new-game handlers close the menu first, then call `Game.start_new_game()`.
- Keeping the sound preference inside `save.json` would reset it on `reset_save()` and change the save schema; moved it to `user://settings.json`.
- Headless Godot uses the dummy renderer, so a screenshot comparison was not possible without opening a window (not allowed). Layout was verified numerically instead: at a 1080x1920 canvas the title plaque spans 88..992 x 392..877, continue frame 100..980 x 1324..1554 (stage pill 184x68), new game frame 100..980 x 1582..1752, top bar 44..1036 x 56..160, wallet pill 736..1036, settings modal 840x736, pause modal 840x672, confirm dialog 760x438; HUD ☰ is 44..140 x 74..162 and StageTag 152..400 x 74..161, clear of Wallet (736..1036), zoom (44..108 x 184..314), SideMenu (884..1036 x 184..520) and the progress bar (320..760 x 266..324). In the reference-matched redesign the final 1080x1920 layout is: title cartouche 240..840 x 132..644, ribbon 430x94 overlapping its bottom edge, top-left buttons at (36,34) and (148,34) 96x96, coin pill 631..893 and gem pill 907..1050 at y 34..126, stage badge 838..1050 x 138..204, continue frame 195..885 x 1266..1536 (pill «المرحلة N - الاسم» 348x66), new game frame 255..825 x 1544..1708, wooden bottom bar 1766..1920 with buttons 275..527 and 553..805.
- The first `TitleCartouche` draw failed polygon triangulation (`Invalid polygon data, triangulation failed`) because the right half of the top crest was sampled in reverse order, crossing the crest outline. Sampling both halves from the apex outwards fixed it; the menu test now finishes without renderer errors.
- After the first redesign screenshot, review fixes: removed the two side-mid rivets that crowded the green button, lowered gloss band height/alpha and matched its corner radius, reduced title outline/extrusion weight and freed space above the ribbon, lighter star fill with a thicker outline, gold-trimmed tan nav buttons on a darker wood bar, and the cartouche was narrowed to 600 px so the stage badge no longer touches its frame.

## Results

Godot 4.8 console, headless, fresh `APPDATA` per run:

```text
Load check (--headless --path . --quit): exit 0, no parse errors
HARA_SUMMARY passed=181 failed=0 total=181
UPGRADES_TAB_SUMMARY passed=580 failed=0 total=580
MAIN_MENU_TEST_SUMMARY passed=75 failed=0 total=75
```

`tests/main_menu_test.gd` checks: boot opens the menu with the HUD hidden; RTL title «ملك الفول»; continue disabled and stage pills hidden without a save; cash pill Latin digits; settings modal opens/closes; sound toggle mutes the Master bus, updates the speaker icon and settings label, and writes `user://settings.json`; new game without a save starts immediately and shows the Stage 1 arrival line (RTL); ☰ sits top-left with StageTag shifted and existing HUD widgets intact; pause modal pauses the tree, has the four required controls, toggles sound, resumes; drawers still open and close when pause opens; new game from pause asks for confirmation, cancel keeps progress, confirm resets to Stage 1 and shows the arrival line; pause → main menu saves, shows continue with «المرحلة 1» and cash, continue resumes; a legacy save (cash 1234, stage 4) loads unchanged with «المرحلة 4» and "1,234"; new game with a save shows the confirm dialog, cancel keeps it, confirm resets and rewrites the save with Stage 1.
