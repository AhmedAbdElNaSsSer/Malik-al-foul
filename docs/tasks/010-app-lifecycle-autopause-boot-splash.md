# 010 — Auto-Pause and Save When the App Is Left + Boot Splash Logo

Point 2 of [008-next-plan-after-step2-review.md](008-next-plan-after-step2-review.md) (Change 2), plus a boot-splash add-on.

## Goal

- When the player leaves the app (Android home / app switch / screen off, notification shade or call overlay, desktop focus out, quit, back), save immediately and pause the game.
- On return: a light resume state (the pause sheet), no lost progress, no duplicate offline earnings.
- Save format stays backward compatible.
- Add-on: the boot splash shows the game's existing logo instead of the Godot logo.

## Journey log

1. A first worker run on `gemini-4-hydrogen-medium` was stopped mid-way when the worker model rule changed to the Pro models; its partial edits were reverted (kept only as a patch in the gitignored `logs/` folder) so nothing half-written reached `main`.
2. The `agy` account was switched with Antigravity Tools until `agy models` listed the Pro models, and the task ran on `gemini-4-neon-high` with a short brief (relevant files + docs/skills only). The coordinator reviewed the diff and re-ran every suite headless.
3. **Lifecycle coordinator**: new `scripts/core/app_lifecycle.gd` (`PROCESS_MODE_ALWAYS`, child of `Main`, group `app_lifecycle`, not an autoload) handles all six notifications:
   - `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`: `Game.on_app_backgrounded()` saves immediately and records the background start once; joystick input is released; the tree pauses on the pause sheet.
   - `NOTIFICATION_APPLICATION_RESUMED`, `NOTIFICATION_APPLICATION_FOCUS_IN`: `Game.on_app_resumed()` — the game stays on the pause sheet («كمّل اللعب» resumes); a gap of 60 s or more (`OFFLINE_MIN_SECONDS`) is added once to the pending offline earnings (capped), saved so `last_save_unix_time` moves forward, and shown through the existing offline modal.
   - `NOTIFICATION_WM_CLOSE_REQUEST`: `Game.on_app_close_requested()` saves before quitting.
   - `NOTIFICATION_WM_GO_BACK_REQUEST`: `HUD.handle_back_request()` — closes credits or an open drawer, resumes from the pause sheet, otherwise saves and opens the pause sheet. `application/config/quit_on_go_back=false` so back no longer quits the app. The duplicate back handlers in `pause_sheet.gd` and `credits_overlay.gd` were removed.
4. No duplicate offline earnings: resume without a recorded background does nothing; PAUSED + FOCUS_OUT then RESUMED + FOCUS_IN count the gap once; a later cold `load_game()` does not count it again; nothing is awarded in the main menu. `SAVE_VERSION` stays 2 and no save keys were added.
5. **Boot splash**: `tools/render_boot_splash.gd` renders the existing `res://icon.svg` logo (unchanged) centered on a 1080x1920 #1F4F4C canvas into `assets/branding/boot_splash.png`; `project.godot` sets `boot_splash/image`, `show_image=true`, `bg_color` #1F4F4C, `stretch_mode=1` (Keep, no distortion), `use_filter=true`. Android launcher icon fields in `export_presets.cfg` are unset, so the launcher uses `config/icon` (the same logo). `tools/verify_boot_splash.gd` checks the settings and image headless.

## Files touched

- Code: `scripts/core/app_lifecycle.gd` (new), `scripts/main.gd`, `scripts/autoload/game.gd`, `scripts/ui/hud.gd`, `scripts/ui/pause_sheet.gd`, `scripts/ui/credits_overlay.gd`, `scripts/ui/drag_joystick.gd`, `project.godot`.
- Splash: `assets/branding/boot_splash.png`, `tools/render_boot_splash.gd`, `tools/verify_boot_splash.gd`.
- Tests: `tests/lifecycle_test.gd` (new, 13 checks).
- Docs / skills: `docs/save-system.md`, `docs/ui.md`, `docs/architecture.md`, `docs/AGENT_CONTEXT.md`, `docs/testing.md`, `docs/build-and-export.md`, `.agents/skills/run-tests`, new `.agents/skills/app-lifecycle`.

## How to test (headless)

`godot --headless --path . --script tests/lifecycle_test.gd` (simulates the notifications on the lifecycle node), then the other suites in [../testing.md](../testing.md); `godot --headless --path . --script res://tools/verify_boot_splash.gd` for the splash.

## Results (headless, run by the coordinator)

- Load check: exit 0
- `LIFECYCLE_TEST_SUMMARY passed=13 failed=0 total=13`
- `MENU_TEST_SUMMARY passed=16 failed=0 total=16`
- `FEATURE_AUDIT_SUMMARY passed=52 failed=0 total=52`
- `UPGRADE_AUDIT_SUMMARY passed=139 failed=0 total=139`
- `FLOWTEST_SUMMARY passed=27 failed=0 total=27`
- `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (4 of 4 runs)
- `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12`
- economy_sim: `SIM_TOTAL_HOURS=53.03`, `SIM_ALL_PASSED=true`
- `PROFILE_RESULT avg_ms=8.33 p95_ms=8.41 worst_ms=8.62 frames_over_16ms=0/180`
- verify_boot_splash: `PASS: boot splash verified`

## Notes

- Not verified on a device yet (no APK built or installed in this task).
- Godot's headless import rewrites several `.import` files with CRLF-only differences and generates two untracked texture PNGs; none are committed.
