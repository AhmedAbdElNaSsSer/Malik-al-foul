# Autoloads, Singletons and Signals

There is one autoload: `Game` (`scripts/autoload/game.gd`, registered in `project.godot` under `[autoload]`). `BigNumber` (`scripts/core/big_number.gd`) is not an autoload; it is preloaded where needed (`const BigNumberScript := preload("res://scripts/core/big_number.gd")`). `StageLayouts`, `LowPolyBuilder`, `LoopMeshes` and `UIStyle` are `RefCounted` helper classes.

## Signals emitted by `Game`

| Signal | Emitted when |
| --- | --- |
| `cash_changed(total: int)` | Cash added or spent (`add_cash_bn`, `try_spend_bn`), load, reset |
| `stack_changed(kind, count, capacity)` | `notify_stack()` from the player carry stack |
| `order_changed(remaining)` | `notify_order()` from the front customer |
| `upgrade_changed(id, level)` | A player/specialty upgrade is applied, or a sub-upgrade is bought (`buy_sub_upgrade` emits it with level 1) |
| `station_upgraded(station_id, axis, level)` | A station axis level increases |
| `pad_completed(id)` | `complete_pad()` finishes a stage pad |
| `stage_changed(stage_number, stage_name, is_transformation)` | `advance_stage()` (transformation = true), `switch_stage()`, debug jump, load, reset, prestige |
| `helper_unlocked(helper_id, level)` | `buy_helper_upgrade()` or a pad that grants a helper |
| `conveyor_unlocked(conveyor_id, machine_id)` | `buy_conveyor_upgrade()` |
| `sub_upgrade_completed(sub_id)` | Emitted by `buy_sub_upgrade()` after the purchase is recorded (it also emits `upgrade_changed(sub_id, 1)`) |
| `decor_unlocked(stage_num, decor_id)` | `buy_decor()` |
| `rush_hour_changed(active, remaining_sec, multiplier)` | Rush hour starts/ends, load, reset |
| `daily_goals_updated()` | Daily goal claimed, load, reset |
| `mission_progress(mission_id, current, target)` | Active mission progress advances in `_evaluate_missions()` |
| `mission_completed(mission_id)` | Mission reaches target once in `_evaluate_missions()` |
| `offline_earnings_ready(amount, elapsed_sec)` | Offline earnings computed on load (elapsed >= 60 s) |
| `prestige_completed(generation, multiplier)` | `do_prestige()` |
| `character_customized(char_id, skin_id, outfit_id, display_name)` | Name/character/skin/outfit changed, load, reset |
| `settings_changed(sound_enabled, music_enabled)` | Sound or music toggled |
| `game_loaded()` | `load_game()` finished |
| `game_reset()` | `reset_save()` |
| `gameplay_entered(from_continue)` | Main menu Continue / New Game finished (`notify_gameplay_entered`) |

Note: `hud.gd` and `unlock_pad.gd` connect directly to `sub_upgrade_completed` and also refresh through `upgrade_changed`.

## Other signals

| Source | Signals |
| --- | --- |
| `scripts/loop/customer.gd` | `order_served`, `payment_dropped`, `stool_freed`, `exited_street`, `order_updated`, `left_angry(customer, comment)` |
| `scripts/loop/customer_manager.gd` | `payment_dropped`, `customer_left_angry` |
| `scripts/loop/cash_manager.gd` | `cash_collected(amount, world_pos)` |
| `scripts/loop/loop.gd` | `cash_collected(amount, world_pos)` (re-emitted for the HUD floating cash) |
| `scripts/loop/delivery_station.gd` | `delivery_completed(item_kind, payout)` |
| `scripts/loop/trash_bin.gd` | `items_discarded(count)` |
| `scripts/player/player.gd` | `stack_changed(kind, count, capacity)` |
| `scripts/ui/main_menu_overlay.gd` | `continue_requested`, `new_game_requested`, `credits_requested` |
| `scripts/ui/pause_sheet.gd` | `resume_requested`, `main_menu_requested`, `credits_requested` |
| `scripts/ui/credits_overlay.gd`, `offline_modal.gd`, drawer scripts | `closed` (drawers) |

## Key `Game` state

`cash` / `cash_bn`, `lifetime_earnings_bn`, `total_stars_earned`, `current_stage`, `max_stage_unlocked`, `decor_tokens`, `prestige_count`, `prestige_currency`, `player_name`, `player_character`, `player_skin`, `player_outfit`, derived stats (`carry_capacity`, `player_speed`, `collect_radius`, `tool_power`, `bakery_interval`, `bakery_capacity`, `assembly_time`, `taameya_interval`), and `sound_enabled` / `music_enabled`.

"Player level" (`get_player_level()`) equals `max_stage_unlocked`; `unlock_level` fields in the data are compared against it.
