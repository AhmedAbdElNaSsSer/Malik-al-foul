# Customers, Waiting Area, Patience and Delivery

## Customer (`scripts/loop/customer.gd`)

Pooled customers with 7 character variants: `effendi`, `schoolkid`, `grandmother`, `tuktuk_driver`, `elderly_man`, `vip`, `delivery_guest`. States:

```text
WALKING_TO_COUNTER -> WAITING_AT_COUNTER -> WALKING_TO_TABLE -> (WAITING_FOR_STOOL) -> SITTING_EATING -> WALKING_OUT
                                   \-> LEAVING_ANGRY (patience ran out)
```

- The front counter customer shows an order bubble (item and quantity x1..x4) and accepts items one by one while the player is in the serve zone.
- After being served the customer walks to a free stool, sits, eats (`eat_duration` 2.5 s), drops cash on the table (`payment_dropped`), frees the stool (`stool_freed`) and leaves through `street_exit`, shrinking near the exit.
- Customers leaving the street emit `exited_street` and return to the pool.

## Waiting area and patience

- The waiting area is the counter queue, drawn by `stage1_world._build_waiting_area` around `waiting_area_center`.
- `BASE_PATIENCE_SEC = 30`, multiplied by `Game.get_patience_mult()` (1 + 0.20 per `tea_boy` level).
- The patience timer counts down only in `WAITING_AT_COUNTER` (`_process_waiting_at_counter`). A patience bar above the customer is shown in `WAITING_AT_COUNTER` and `WAITING_FOR_STOOL`, coloured green/yellow/red.
- At 0 the customer calls `_trigger_angry_leave()`: shows one of `ANGRY_COMMENTS` (6 Egyptian lines such as «أنا ماشي!», «فين الأكل؟») for about 1.4 s, emits `left_angry`, and walks out faster (`LEAVING_ANGRY`).
- `tea_boy` restores patience through `CustomerManager.boost_waiting_patience(sec)` -> `restore_patience`.
- Customers who are served but find all stools busy wait in `WAITING_FOR_STOOL` (`_waiting_for_stool` list) until `stool_freed`.

## Customer manager (`customer_manager.gd`)

- Pool of up to `MAX_CUSTOMER_POOL = 14`; visible cap 10 (`MAX_VISIBLE_DESKTOP`) or 8 in weak-device mode (`MAX_VISIBLE_WEAK`).
- Spawn interval: `max(0.32, 2.2 * 0.76^(more_customers level - 1))`, x0.75 during rush hour.
- Tables/stools come from the stage layout (`tables`); `_rebuild_tables` builds them per stage.
- Registers the `counter_serve` zone with `Loop`.
- `reset_for_prestige()` clears active customers.

## Delivery

- `delivery_station.gd`: visible from stage 6 when `delivery_rider` or the `delivery` station is unlocked. Accepts `platter` or `sandwich` in the `delivery_point` zone, pays 1.35x the item price and calls `Game.record_delivery_completed()`.
- The `delivery_rider` helper loads orders, rides to `street_exit` and despawns off-street (`is_despawned_off_street`).

## Other loop objects

- `cash_manager.gd`: pooled MultiMesh cash stacks (max 32 drops), collected by walking near them or by helpers.
- `trash_bin.gd`: discards overflow or unwanted carried items.
- `guide_arrow.gd`: floating arrow pointing to the next step; target recomputed every `TARGET_UPDATE_INTERVAL` (0.2 s).
