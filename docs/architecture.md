# Architecture and Scene Tree

The game is a Godot 4 project (renderer: `mobile`) in portrait 1080x1920 with `canvas_items` stretch. The entry scene is `scenes/main.tscn` (`run/main_scene`).

## Scene tree of `scenes/main.tscn`

```text
Main (Node3D, scripts/main.gd)
├── World (instance scenes/world/stage1_world.tscn, scripts/world/stage1_world.gd)
│   ├── WorldEnvironment
│   ├── SunLight (DirectionalLight3D)
│   └── WorldCollision (StaticBody3D with named box colliders)
├── CameraRig (Node3D, scripts/world/camera_rig.gd)
│   └── Camera3D (fov 30)
├── Player (instance scenes/player/player.tscn, scripts/player/player.gd, CharacterBody3D, group "player")
├── Loop (instance scenes/loop/loop.tscn, scripts/loop/loop.gd, group "loop")
│   ├── BakeryStation
│   ├── TaameyaStation
│   ├── CookingStation (instance scenes/loop/cooking_station.tscn)
│   ├── CustomerManager
│   ├── CashManager
│   ├── TrashBin
│   └── GuideArrow
├── Helpers (instance scenes/helpers/helpers.tscn, scripts/helpers/helper_manager.gd, group "helpers")
├── Pads (instance scenes/pads/pads.tscn, scripts/pads/pad_manager.gd)
│   └── Pooled stage UnlockPad instances + clustered ground upgrade pads (scenes/pads/unlock_pad.tscn)
└── UI (instance scenes/ui/hud.tscn, scripts/ui/hud.gd, CanvasLayer)
    └── Root (Control)
        ├── Joystick (scripts/ui/drag_joystick.gd, group "joystick")
        ├── TopProgressBar (stage progress bar toward next shop/stage)
        ├── StageTag, Wallet, StackBadge
        └── FloatingLayer
```

The HUD builds more nodes at runtime in code: the ☰ `MenuButton`, the `SideMenu` (buttons «مهام», «فروع», «شخصيتي»), a `ModalsLayer` holding the drawers, and a `MenuOverlayLayer` (CanvasLayer 20, `PROCESS_MODE_ALWAYS`) holding `MainMenuOverlay`, `PauseSheet` and `CreditsOverlay`. See [UI](ui.md).

`Loop` also creates the extra stations (`potato`, `egg`, `pickles`, `platter`) and the delivery station on demand (`_ensure_extra_stations()`, `_ensure_delivery_station()`).

`scripts/main.gd` sets `Engine.max_fps = 120`, keeps the screen on, and attaches `AppLifecycle` (`scripts/core/app_lifecycle.gd`, `PROCESS_MODE_ALWAYS`, group `"app_lifecycle"`), which centralizes Android/desktop lifecycle notifications (pause/focus-out, resume/focus-in, close request, and Android back).

## Module responsibilities

| Area | Files |
| --- | --- |
| Global state, economy, save | `scripts/autoload/game.gd` (autoload `Game`), `scripts/core/big_number.gd`, `scripts/core/app_lifecycle.gd`, `data/economy.json` |
| Player | `scripts/player/player.gd` (movement, carry stack, character appearance) |
| Core loop | `scripts/loop/loop.gd` (zone arbitration, stage layout application), `bakery_station.gd`, `taameya_station.gd`, `cooking_station.gd`, `extra_station.gd`, `delivery_station.gd`, `cash_manager.gd`, `trash_bin.gd`, `guide_arrow.gd`, `loop_meshes.gd` |
| Customers | `scripts/loop/customer.gd`, `scripts/loop/customer_manager.gd` |
| Helpers | `scripts/helpers/helper_manager.gd`, `helper_worker.gd`, `conveyor_belt.gd` |
| Pads | `scripts/pads/pad_manager.gd`, `unlock_pad.gd`, `unlock_pad.gdshader` |
| World | `scripts/world/stage1_world.gd` (builds all 16 stages), `stage_layouts.gd` (`class_name StageLayouts`), `lowpoly_builder.gd`, `camera_rig.gd` |
| UI | `scripts/ui/*.gd` |

## Node lookup by group

Scripts find each other through groups instead of hard paths: `player`, `loop`, `helpers`, `joystick`, `pad_manager`, `camera_rig`, `unlock_pad`, `ui_modal`. `Game` is reached as the autoload `/root/Game`.

## Startup flow

1. `Game._ready()` loads `data/economy.json`, loads `user://settings.json`, and initialises daily goals.
2. If the main menu should be skipped (`Game.should_skip_main_menu()`: `MALIK_SKIP_MENU=1` environment variable, or `--skip-menu` / `--skip-main-menu` on the command line), `Game.load_game(false)` runs immediately.
3. Otherwise `Game` stays in main-menu mode (`_in_main_menu = true`) and only inspects the save with `inspect_save_file()`. The HUD shows the main menu; «كمل» calls `Game.load_game(true)`, «لعبة جديدة» calls `Game.start_new_game(true)`.
4. World, pads, helpers and customers react to `Game.stage_changed`, `game_loaded`, `game_reset` and `prestige_completed`.

## Data-driven design

All tuning lives in `data/economy.json`: stages and their pads, upgrades, sub-upgrades, stations, helpers, conveyor upgrades, decor, prestige perks and generations. Code reads it once in `Game._load_economy()`. Positions for each stage come from `StageLayouts.get_layout(stage_num)`.
