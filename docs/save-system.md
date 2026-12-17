# Save System

Implemented in `scripts/autoload/game.gd`.

## Files

| Path constant | File | Purpose |
| --- | --- | --- |
| `SAVE_PATH` | `user://save.json` | Current save |
| `SAVE_TMP_PATH` | `user://save.tmp.json` | Temporary file written first, then renamed over the save (atomic write) |
| `SAVE_BAK_PATH` | `user://save.bak.json` | Previous valid save, or a corrupt save kept for inspection |
| `SETTINGS_PATH` | `user://settings.json` | Sound and music toggles (`save_settings`, `load_settings`) |

## Save format (`SAVE_VERSION = 2`)

`save_game()` writes: `save_version`, `progress_started`, `cash`, `lifetime_earnings` (BigNumber strings), `total_stars_earned`, `current_stage`, `max_stage_unlocked`, `upgrade_levels`, `completed_sub_upgrades`, `station_levels`, `helper_levels`, `unlocked_stations`, `unlocked_conveyors`, `unlocked_decor`, `decor_tokens`, `prestige_count`, `prestige_currency`, `prestige_perks`, `completed_pads`, `pad_paid` (BigNumber strings), `daily_goals`, `daily_streak`, `last_daily_day`, `last_goals_day`, `branch_passive_cash`, `character` (`name`, `character`, `skin`, `outfit`), `last_save_unix_time`.

## Write path and dirty saves

- State changes call `mark_dirty()` instead of writing immediately.
- `Game._process` flushes a dirty save every `SAVE_FLUSH_INTERVAL_SEC` (6 s).
- `Game._notification` runs `flush_save_if_dirty()` on `NOTIFICATION_PREDELETE` (unless the main menu is showing).
- Immediate writes: `claim_offline_earnings`, `buy_prestige_perk`, `do_prestige`, «القائمة الرئيسية» in the pause sheet (`save_game()` before returning to the menu), `start_new_game(true)`, and app lifecycle events (`on_app_backgrounded`, `on_app_resumed` on >= 60 s gaps, `on_app_close_requested`, and Android Back when it opens the pause sheet).
- `get_save_write_count()` counts writes (used by tests).

## App lifecycle (pause, save, resume, offline-on-resume)

Handled centrally by `scripts/core/app_lifecycle.gd` (`AppLifecycle`, child of `Main`, `PROCESS_MODE_ALWAYS`) calling public methods on `Game` and `HUD`:

- **Leaving the app** (`NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`): when active gameplay is running (not in the main menu), `Game.on_app_backgrounded()` writes `save_game()` immediately (even if not dirty) and records the background start Unix timestamp once. Repeated `FOCUS_OUT` + `PAUSED` notifications before returning are idempotent and do not overwrite the timestamp or double-save. The joystick input is released, the scene tree pauses (`get_tree().paused = true`), and the pause sheet opens unless already visible.
- **Returning to the app** (`NOTIFICATION_APPLICATION_RESUMED`, `NOTIFICATION_APPLICATION_FOCUS_IN`): gameplay stays paused on the pause sheet until the player taps «كمّل اللعب». `Game.on_app_resumed()` clears the background state once and checks elapsed time against `OFFLINE_MIN_SECONDS` (60 s):
  - No recorded background start or gap < 60 s: does nothing.
  - Gap >= 60 s: computes earnings once with `_calculate_offline_earnings_bn`, adds to any existing pending offline earnings clamped to `_get_offline_cap_seconds()`, writes `save_game()` so `last_save_unix_time` is refreshed (preventing a subsequent cold `load_game()` from counting the same gap again), and emits `offline_earnings_ready` for `OfflineModal`.
  - Repeated `RESUMED` + `FOCUS_IN` counts the gap once. While in the main menu, nothing is saved or awarded on resume (`load_game()` handles cold loads as usual).
- **Close request** (`NOTIFICATION_WM_CLOSE_REQUEST`): calls `Game.on_app_close_requested()`, which writes `save_game()` immediately when not in the main menu.
- **Save compatibility**: no new keys are required and `SAVE_VERSION` stays `2`; old saves load unchanged.

## Load and migration

`load_game(defer_offline_popup)`:

- Missing, empty or unparsable files return false; unparsable or schema-less content is copied to `save.bak.json`.
- Version is read from `save_version`, falling back to `version`, default 1. Versions below 1 or above `SAVE_VERSION` are rejected and backed up.
- Missing keys get defaults: `lifetime_earnings` falls back to current cash, `total_stars_earned` to `prestige_currency`, unlocked conveyors to none, character fields to `المعلم` / `moallem` / `warm` / `classic`. Invalid preset ids fall back to defaults.
- If the loaded version is below `SAVE_VERSION`, the save is rewritten in the current format (`save_game()`), which is the v1 -> v2 migration.
- Offline earnings are computed from `last_save_unix_time`; the popup is deferred when loading from the main menu (`defer_offline_popup = true`) and emitted later by `flush_pending_offline_earnings()`.

## Save inspection for the main menu

`inspect_save_file()` returns `{valid, corrupt, reason, stage, stage_name, cash_bn, cash_text, player_name}` without changing game state. `has_valid_save()` wraps it. Reasons: `missing`, `unreadable`, `empty`, `parse_error`, `empty_object`, `missing_schema`, `bad_version`, `unsupported_version`, `not_started`.

## Reset

`reset_save()` deletes `user://save.json` and restores all defaults, reloads economy data and emits `game_reset`. `start_new_game(write_fresh_save)` calls it and writes a fresh save.
