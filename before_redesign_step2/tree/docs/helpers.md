# Helpers AI and Conveyors

## Manager

`scripts/helpers/helper_manager.gd` (node `Helpers`) pools one `HelperWorker` per role in `WORKER_ROLES`: `cook`, `shop_boy`, `server`, `cleaner`, `tea_boy`, `waiter`, `fryer_chef`, `cashier`, `manager_bakery`, `manager_cart`, `manager_kitchen`, `delivery_rider`, `branch_manager`; plus one `ConveyorBelt` node.

`refresh_helpers()` activates each worker when its `Game` helper is unlocked (`helper_level > 0`). `branch_manager` maps to `branch_manager_<current_stage>` for stages >= 7; `delivery_rider` is inactive before stage 6. It refreshes on `helper_unlocked`, `pad_completed`, `upgrade_changed`, `stage_changed`; `reset_for_prestige()` clears workers, conveyor items and the cook flag on prestige, reset and load.

## Worker (`helper_worker.gd`)

- AI decisions run at about 15 Hz (`AI_TICK_INTERVAL = 0.066`); movement and limb animation interpolate every frame. No NavigationServer, straight-line movement to targets.
- Roles: `cook` stands at `cook_spot` behind the cart and runs the cooking station; `shop_boy` carries bread/taameya to the cart; `server` brings tray items to the front customer; `cleaner` and `waiter` collect table cash; `tea_boy` restores patience of waiting customers; `fryer_chef` feeds the taameya buffer; `cashier` speeds serving; managers inspect stations and boost buffers; `delivery_rider` rides a scooter to `street_exit` and despawns; `branch_manager` stands near the entrance.
- Helper data: `helpers` in `data/economy.json` (`label`, `intro_stage`, `unlock_level`, `base_cost`, `max_level`, `role`; branch managers add `branch_stage`). Most helpers max at level 5, branch managers at 3.
- Passive effects: `get_cleaner_speed_mult` 0.92^level, `get_cleaner_tip_mult` 1 + 0.05*level, `get_patience_mult` 1 + 0.20*tea_boy level, `get_cashier_serve_mult` 0.92^level.
- Helpers are bought on ground upgrade pads (`helpers` cluster via `buy_helper_upgrade`) or granted by stage pads (`helper_id`). When a helper is bought directly, `_sync_helper_unlock_pads` marks the matching unlock pad complete.

## Conveyor belts (`conveyor_belt.gd`)

- Per-machine belts for `bakery`, `taameya`, `potato`, `egg`, `pickles`, `platter` (`MACHINE_IDS`).
- A machine's belt is visible and active only after its conveyor upgrade is bought (`Game.is_conveyor_unlocked(machine_id)`), and for extra stations also only if the station is unlocked. At the start of a game no belt is shown.
- `refresh_machine_visibility()` toggles spur and trunk segment roots and enables `_physics_process` only when any belt is on. It is called on `conveyor_unlocked`.
- Conveyor upgrades: `conveyor_upgrades` in the data (`conveyor_bakery`, `conveyor_taameya`, `conveyor_potato`, `conveyor_egg`, `conveyor_pickles`, `conveyor_platter`), each with `machine_id`, `unlock_level`, `base_cost`, `requires`. Bought via ground upgrade pads (`buy_conveyor_upgrade(id)`), saved in `unlocked_conveyors`, cleared on prestige and reset.
- The `conveyor` helper (unlocked by the stage 3 pad `unlock_conveyor`) speeds up installed belts: `get_speed_multiplier()`; lane 2 logic uses level >= 2 (`is_lane2_active`).
- Items on belts use pooled MultiMeshes (`POOL_SIZE = 8` per machine).
