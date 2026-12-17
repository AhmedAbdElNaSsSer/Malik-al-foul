---
name: app-lifecycle
description: Extends or modifies Android/desktop app lifecycle handling (auto-pause, immediate save, focus out/in, resume offline earnings, close request, Android back) and tests it headless in Malik al-foul. Use when changing pause/resume, focus loss, close-save, or back-button behavior.
---

# App Lifecycle

Read: `docs/save-system.md`, `docs/ui.md`, `docs/testing.md`.

## Files

- `scripts/core/app_lifecycle.gd`: single node (`AppLifecycle`, `PROCESS_MODE_ALWAYS`, group `"app_lifecycle"`) attached to `Main` in `scripts/main.gd`.
- `scripts/autoload/game.gd`: `on_app_backgrounded()`, `on_app_resumed()`, `on_app_close_requested()`, `is_app_backgrounded()`, `get_background_start_unix()`, `debug_set_background_start_unix()`, `OFFLINE_MIN_SECONDS` (60 s), and `NOTIFICATION_PREDELETE` dirty flush.
- `scripts/ui/hud.gd`: `open_pause_sheet()`, `resume_gameplay()`, `handle_back_request()`.
- `scripts/ui/drag_joystick.gd`: resets touch state on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`, and `release_all_input()`.
- `project.godot`: `application/config/quit_on_go_back=false`.
- `tests/lifecycle_test.gd`: headless verification suite.

## Rules and invariants

1. Keep all lifecycle notification routing (`APPLICATION_PAUSED`, `APPLICATION_FOCUS_OUT`, `APPLICATION_RESUMED`, `APPLICATION_FOCUS_IN`, `WM_CLOSE_REQUEST`, `WM_GO_BACK_REQUEST`) inside `scripts/core/app_lifecycle.gd` rather than scattering handlers across UI overlays or autoloads.
2. Never react to transient `Window.NOTIFICATION_WM_WINDOW_FOCUS_OUT` in `AppLifecycle` or `DragJoystick` (`touchtest.gd` verifies walking continues across transient Android window focus events). Only react to `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_APPLICATION_FOCUS_OUT`.
3. While in the main menu (`Game.is_in_main_menu()` or `MainMenuOverlay.visible`), lifecycle notifications must not save, open the pause sheet, or award offline earnings.
4. Keep background/resume transitions idempotent:
   - `PAUSED` + `FOCUS_OUT` must record the background start timestamp and save only once.
   - `RESUMED` + `FOCUS_IN` must clear the background state before awarding offline earnings so the gap is counted at most once.
   - On resume with elapsed >= 60 s, accumulate into pending offline earnings clamped to `_get_offline_cap_seconds()`, save immediately to refresh `last_save_unix_time` (preventing cold `load_game()` double-awards), and emit `offline_earnings_ready`.
   - Keep the scene tree paused on `PauseSheet` on return; only «كمّل اللعب» (or Back on the pause sheet) resumes gameplay.
5. `WM_GO_BACK_REQUEST` priority in `HUD.handle_back_request()`: close `CreditsOverlay` -> ignore on `MainMenuOverlay` -> resume on `PauseSheet` -> close any open modal drawer -> save immediately and open `PauseSheet`. Do not add an app-exit button.
6. Never poll window focus in `_process`; reacting strictly to Godot notifications guarantees headless runs never auto-pause unless a test explicitly sends a notification.

## Testing headless

Run from the repository root (one suite at a time):

```text
godot --headless --path . --quit
godot --headless --path . --script tests/lifecycle_test.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/touchtest.gd
```

In tests:
- Simulate OS notifications with `root.propagate_notification(...)` and direct `_lifecycle.notification(...)`.
- Never sleep to test offline gaps; call `Game.debug_set_background_start_unix(now - seconds)` after triggering `PAUSED`/`FOCUS_OUT`.
- Verify save writes with `Game.get_save_write_count()`.
