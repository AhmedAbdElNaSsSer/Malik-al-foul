# Upgrades, Helpers, Stations, Pads & Level Gating Audit — ملك الفول

**Before-fix baseline** (`D:\game\logs\upgrade_audit_before.json` / `D:\game\logs\audit_before_run.txt`): **87 PASSED / 21 FAILED (Total 108)**  
**After-fix extended audit** (`D:\game\logs\upgrade_audit_results.json` / `D:\game\logs\audit_after_run.txt`): **144 PASSED / 0 FAILED (Total 144)**

---

## Ahmed's Report: Why Buying a Worker/Helper in the Upgrades Drawer Showed No Visible Effect

Before the fixes, buying a helper from `UpgradesDrawer` appeared to have no visible effect for four concrete reasons:

1. **Modal overlay masked the spawn pop and off-camera station spawns**: `UpgradesDrawer` covers the center of the portrait viewport (`960x1280`). `HelperWorker.set_active(true)` played its `0.55s` pop-in bounce (`_bounce_timer`) immediately on purchase behind the modal, and workers stationed away from the bottom pad area (`manager_bakery` at the oven, `delivery_rider` at the street bay, `waiter` at the tables, `manager_kitchen` at the side stations) spawned outside or at the edge of the current camera framing.
   - **Fix**: `UpgradesDrawer` now records newly hired (`Lv 0 -> 1`) helpers as `_pending_focus_helper_id` and, on `close_drawer()`, re-triggers the pop bounce and calls `CameraRig.pan_briefly_to(focus_pos, 0.50)` so the camera smoothly pans to the newly spawned helper near its station before returning to the player.
2. **Station managers had zero gameplay effect**: `manager_bakery`, `manager_cart`, and `manager_kitchen` spawned and nodded in place, but `BakeryStation.boost_from_manager()` and `CookingStation.boost_from_manager()` did not exist, `manager_kitchen` did not boost `ExtraStation`s, and `Game` did not apply manager speed/price bonuses.
   - **Fix**: Added `boost_from_manager()` to `bakery_station.gd`, `cooking_station.gd`, and `extra_station.gd`, wired `manager_bakery`, `manager_cart`, and `manager_kitchen` into `Game._recalculate_stats()`, `Game.get_item_price()`, and `ExtraStation.get_production_interval()`.
3. **`delivery_rider` left the Delivery station locked in `Game`**: Buying `delivery_rider` via the drawer made the scooter rider appear, but left `Game.is_station_unlocked("delivery") == false` (hiding the Delivery upgrade card in the Stations tab and leaving the floor pad uncompleted), and spawned the rider at `street_entry + (-0.9, 0, 1.85)` near the corner instead of at the Delivery station bay.
   - **Fix**: `Game.buy_helper_upgrade("delivery_rider")` now unlocks `_unlocked_stations["delivery"] = true`, `_sync_helper_unlock_pads(helper_id)` marks matching floor pads completed, and `HelperWorker` spawns `delivery_rider` directly at `_delivery_pos` beside the Delivery counter.
4. **Stage-gate & persistence gaps**: After buying helpers or reloading saves, `Game.load_game()` did not clear stale in-memory `_helper_levels` / `_station_levels` / `_upgrade_levels` before parsing JSON.
   - **Fix**: `Game.load_game()` now resets all progression dictionaries cleanly before loading saved data.

---

## New Systems Added

### 1. «زباين أكتر» (`more_customers`)
- Added to `data/economy.json` under `upgrades.more_customers` (`label: "زباين أكتر"`, `base_cost: 50`, `growth: 2.0`, `unlock_level: 2`, `max_level: 8`, `is_player_track: true`).
- Pricing follows an exact **1 : 2 : 4 : 8** ladder (`50 -> 100 -> 200 -> 400 -> 800 -> 1600 -> 3200`).
- Each level in `CustomerManager` reduces spawn interval (`2.2 * pow(0.76, lvl - 1)`) and increases max concurrent customers (`base_cnt + counter_bonus + (lvl - 1)`), strictly capped by `get_max_customer_capacity()` (total stools + counter queue slots, up to `MAX_CUSTOMER_POOL = 14`).
- Persisted in `user://save.json` via `_upgrade_levels`; cash deducted once per purchase.

### 2. Consistent Level (`لفل`) Gating Across All Upgrades & Helpers
- **Definition of `لفل` (Level)**: `Game.get_player_level()` equals `Game.max_stage_unlocked` (`1..10`), matching the stage number badge shown as `لفل` in the UI.
- **Economy Curve (`data/economy.json`)**:
  - Level 1: `capacity`, `bakery_speed`, `production_speed`, core stations (`bakery`, `taameya`, `assembly`, `counter`, `tables`), `lights` decor.
  - Level 2: `speed`, `collect_radius`, `more_customers`, `foul_oil`, `shop_boy`, `server`, `plants` decor.
  - Level 3: `tool_power`, `conveyor`, `banners` decor.
  - Level 4: `waiter`, `potato`, `egg`, `lanterns` decor.
  - Level 5: `pickles`, `manager_bakery`, `manager_cart`.
  - Level 6: `platter`, `delivery`, `delivery_rider`, `manager_kitchen`.
  - Level 7–10: `branch_manager_7..10` and high-stage specialty menus (`shakshuka_menu` at 7; `ghee_foul_menu` & `stuffed_taameya_menu` at 8; `pastrami_menu` & `vip_lounge` at 9; `royal_menu`, `nile_terrace`, `flagship_crown` at 10).
- **Enforcement & UI**:
  - `Game.buy_upgrade`, `Game.buy_station_upgrade`, `Game.buy_helper_upgrade`, and `Game.buy_decor` all refuse (`return false`, zero cash deducted) when `get_player_level() < unlock_level`. `Game.get_cheapest_upgrade_id()` skips locked upgrades.
  - Locked cards in `UpgradesDrawer` display a procedural `LockIcon` and `يفتح في لفل N` (Latin digits) with no purchasable button.
  - Reaching the required level unlocks cards automatically via `Game.stage_changed`, playing a gentle scale pop + golden glow tween (`_trigger_unlock_feedback_if_new`, no shaking).

---

## Full Audit Table

### A. Player Track & «زباين أكتر»

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `player:capacity` | Carry cap +2 and player holds new cap | **PASS** — `cap 10->12, max_added=12` | **PASS** — `cap 10->12, max_added=12` |
| `player:speed` | Walk speed +0.4 m/s | **PASS** — `speed 4.20->4.60` | **PASS** — `speed 4.20->4.60` |
| `player:bakery_speed` | Bakery interval decreases | **PASS** — `bakery_interval 2.200->1.467` | **PASS** — `bakery_interval 2.200->1.467` |
| `player:production_speed` | Assembly cook & taameya pickup intervals decrease | **PASS** — `asm 0.850->0.607, taa 0.240->0.171` | **PASS** — `asm 0.850->0.607, taa 0.240->0.171` |
| `player:collect_radius` | Cash collect radius increases & collects farther cash | **PASS** — `radius 2.00->2.25 collected_at_2.13m=true` | **PASS** — `radius 2.00->2.25 collected_at_2.13m=true` |
| `player:tool_power` | Station interaction/production efficiency improves at Lv 2 | **FAIL** — `tool_power` changed `1.00->1.20` with no rate/transfer/price/visual change at Lv 2 (visual tiers only at Lv 4/7/10) | **PASS** — Wired `tool_power` into `Game._recalculate_stats()`, `BakeryStation`, `CookingStation`, `ExtraStation`, `DeliveryStation`, `Customer` (`pick=0.140->0.128 xfer=0.120->0.110 asm=0.607->0.552 taa=0.171->0.156`) |
| `player:more_customers:ladder` | Exact 1:2:4:8 price ladder and single cash deduction | *N/A (new)* | **PASS** — `costs=[50, 100, 200, 400]` |
| `player:more_customers:effect` | Raises spawn rate & max concurrent customers within seat+queue cap | *N/A (new)* | **PASS** — `rate 0.45->1.36 conc 4->6/6 spawned 4->6 active 4->6` |
| `player:more_customers:persist` | Persists level & spawn rate across save/reload | *N/A (new)* | **PASS** — `lvl=5 rate=1.36` |

### B. Core Stations (5 Stations × 3 Axes)

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `station:bakery:speed` | Bakery bake interval decreases | **PASS** — `interval 2.200->2.068` | **PASS** — `interval 2.200->2.068` |
| `station:bakery:capacity` | Bakery capacity increases above 12 | **FAIL** — Clamped at `MAX_VISUAL_BREAD=12` in `bakery_station.gd` (`Lv6 actual=12 vs Game.bakery_capacity=16`) | **PASS** — Removed visual clamp from `get_capacity()` (`cap 6->8, Lv6 actual=16 expected=16`) |
| `station:bakery:quality` | Increases sold sandwich price | **FAIL** — Sandwich price unchanged (`15->15`): `bakery:quality` only affected unsold `'bread'` | **PASS** — Added `bakery:quality` bonus (`+6%/lvl`) to sandwich price in `Game.get_item_price()` (`15->16`) |
| `station:taameya:speed` | Taameya pickup interval decreases | **PASS** — `interval 0.240->0.226` | **PASS** — `interval 0.240->0.226` |
| `station:taameya:capacity` | Increases taameya fryer batch/capacity | **FAIL** — `station_level('taameya','capacity')` was never read in `taameya_station.gd` or `game.gd` | **PASS** — Added `get_pickup_batch()` reading `station_level('taameya','capacity')` (`batch 1->2`) |
| `station:taameya:quality` | Increases sold sandwich price | **FAIL** — Sandwich price unchanged (`15->15`): `taameya:quality` only affected unsold `'taameya'` (and `+4%/lvl` rounded `16.2` down to `16` after bakery) | **PASS** — Added `+6%/lvl` `taameya:quality` bonus to sandwich price in `Game.get_item_price()` (`16->17`) |
| `station:assembly:speed` | Assembly cook time decreases | **PASS** — `cook_time 0.850->0.799` | **PASS** — `cook_time 0.850->0.799` |
| `station:assembly:capacity` | Assembly bread/taameya/tray max capacity increases | **FAIL** — Clamped to `MAX_BREAD_BUFFER=12` in `cooking_station.gd` (`actual 12->12 vs Game=13`) | **PASS** — Removed visual clamp from buffer getters (`max_bread 12->13, max_tray 12->13`) |
| `station:assembly:quality` | Sandwich price increases | **PASS** — `sandwich price 15->16` | **PASS** — `sandwich price 17->18` |
| `station:counter:speed` | Customer serve interval decreases | **FAIL** — `serve_interval` unchanged (`0.160->0.160`): `counter:speed` never read in `customer.gd` | **PASS** — Added `get_effective_serve_interval()` reading `counter:speed` (`0.160->0.150`) |
| `station:counter:capacity` | Counter queue/pool capacity increases | **FAIL** — `active_pool_count` unchanged (`3->3`): `counter:capacity` never read in `customer_manager.gd` | **PASS** — `_compute_target_pool_count()` reads `counter:capacity` (`pool/queue 3->4`) |
| `station:counter:quality` | Item prices increase | **PASS** — `sandwich price 16->17` | **PASS** — `sandwich price 18->19` |
| `station:tables:speed` | Customer eating duration decreases | **FAIL** — `eat_duration` unchanged (`2.500->2.500`): `tables:speed` never read in `customer.gd` | **PASS** — `get_effective_eat_duration()` reads `tables:speed` (`2.500->2.350`) |
| `station:tables:capacity` | Increases order size or table capacity/payout | **FAIL** — `tables:capacity` never read in `customer_manager.gd` or `customer.gd` | **PASS** — `tables:capacity` scales `get_max_order_qty()` & `_compute_payment()` (`pay 38->40`) |
| `station:tables:quality` | Increases customer table payment/tips | **FAIL** — Payment unchanged (`17->17`): `tables:quality` never read in `game.gd` or `customer.gd` | **PASS** — `_compute_payment()` applies `tables:quality` tip multiplier (`payment 40->42`) |

### C. Helpers / Workers (12 Helpers)

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `helper:shop_boy` | Spawns visible, animates, carries bread/taameya, syncs pad | **PASS** (code), but pad not synced | **PASS** — `vis=true pos_d=4.88 anim_d=0.549 buf_delta=2 pad_synced=true` |
| `helper:server` | Spawns visible, carries sandwich & serves customer | **PASS** | **PASS** — `vis=true pos_d=0.74 served=true` |
| `helper:conveyor` | Lv1 Lane 1 bread; Lv2 Lane 2 taameya | **PASS** | **PASS** — `vis_l1=true l2_active=true` |
| `helper:waiter` | Spawns visible, patrols tables, collects cash | **PASS** | **PASS** — `vis=true pos_d=2.20 collected_77=true` |
| `helper:manager_bakery` | Spawns visible, boosts bakery production & income | **FAIL** — `bakery.boost_from_manager()` missing; neither interval nor price improved | **PASS** — `vis=true anim=0.147 bi=2.200->2.024 price=72->76` |
| `helper:manager_cart` | Spawns visible, boosts assembly speed & quality | **FAIL** — `cooking.boost_from_manager()` missing; neither assembly time nor price improved | **PASS** — `vis=true anim=0.154 ai=0.850->0.782 price=76->80` |
| `helper:delivery_rider` | Spawns scooter rider, returns cash, unlocks delivery station | **FAIL** — Buying via drawer left `is_station_unlocked('delivery')=false` | **PASS** — `vis=true pos_d=4.45 paid=true st_unlocked=true st_vis=true` |
| `helper:manager_kitchen` | Spawns visible, boosts extra kitchen stations | **FAIL** — Never boosted extra stations (`potato interval unchanged 2.400`) | **PASS** — `vis=true anim=0.154 pot_int=2.400->2.208` |
| `helper:branch_manager_7` | Visible on Stage 7; passive cash while away | **PASS** | **PASS** — `vis=true anim=0.623 passive_1.5s=8` |
| `helper:branch_manager_8` | Visible on Stage 8; passive cash while away | **PASS** | **PASS** — `vis=true anim=0.637 passive_1.5s=30` |
| `helper:branch_manager_9` | Visible on Stage 9; passive cash while away | **PASS** | **PASS** — `vis=true anim=0.637 passive_1.5s=52` |
| `helper:branch_manager_10` | Visible on Stage 10; passive cash while away | **PASS** | **PASS** — `vis=true anim=0.637 passive_1.5s=88` |

### D. Extra Stations & Delivery Station (5 Stations × 3 Axes)

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `station:potato:speed/capacity/quality` | Decreases interval, raises cap & sell price | **PASS** (`2.400->2.256`, `6->7`, `175->189`) | **PASS** (`2.400->2.256`, `6->7`, `175->189`) |
| `station:egg:speed/capacity/quality` | Decreases interval, raises cap & sell price | **PASS** (`2.600->2.444`, `6->7`, `210->227`) | **PASS** (`2.600->2.444`, `6->7`, `210->227`) |
| `station:pickles:speed/capacity/quality` | Decreases interval, raises cap & sell price | **PASS** (`2.200->2.068`, `8->10`, `280->302`) | **PASS** (`2.200->2.068`, `8->10`, `280->302`) |
| `station:platter:speed/capacity/quality` | Decreases interval, raises cap & sell price | **PASS** (`3.200->3.008`, `4->5`, `770->832`) | **PASS** (`3.200->3.008`, `4->5`, `770->832`) |
| `station:delivery:speed` | Delivery pack & load speed improve | **FAIL** — `delivery:speed` never read in `delivery_station.gd` or `helper_worker.gd` | **PASS** — `pack 0.220->0.207 load 2.200->2.068` |
| `station:delivery:capacity` | Delivery batch capacity increases | **FAIL** — `delivery:capacity` never read in `delivery_station.gd` or `helper_worker.gd` | **PASS** — `batch 1->2` |
| `station:delivery:quality` | Delivery payout multiplier increases | **FAIL** — `delivery:quality` never read in `delivery_station.gd`, `helper_worker.gd`, or `game.gd` | **PASS** — `mult 1.350->1.458` |

### E. Specialty Menu Upgrades (9 Items)

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `specialty:foul_oil` | Deducts 150 once & raises menu prices | **PASS** (`price 15->17`) | **PASS** (`spent=150/150 price 23->26`) |
| `specialty:shakshuka_menu` | Deducts 4030 once & raises menu prices | **PASS** (`price 17->20`) | **PASS** (`spent=4030/4030 price 173->203`) |
| `specialty:ghee_foul_menu` | Deducts 5920 once & raises menu prices | **PASS** (`price 20->24`) | **PASS** (`spent=5920/5920 price 294->341`) |
| `specialty:stuffed_taameya_menu` | Deducts 11840 once & raises menu prices | **PASS** (`price 24->27`) | **PASS** (`spent=11840/11840 price 341->396`) |
| `specialty:pastrami_menu` | Deducts 8400 once & raises menu prices | **PASS** (`price 27->32`) | **PASS** (`spent=8400/8400 price 573->668`) |
| `specialty:vip_lounge` | Deducts 16800 once & raises menu prices | **PASS** (`price 32->36`) | **PASS** (`spent=16800/16800 price 668->747`) |
| `specialty:royal_menu` | Deducts 12100 once & raises menu prices | **PASS** (`price 36->41`) | **PASS** (`spent=12100/12100 price 1067->1224`) |
| `specialty:nile_terrace` | Deducts 24200 once & raises menu prices | **PASS** (`price 41->45`) | **PASS** (`spent=24200/24200 price 1224->1359`) |
| `specialty:flagship_crown` | Deducts 48400 once & raises menu prices | **PASS** (`price 45->53`) | **PASS** (`spent=48400/48400 price 1359->1584`) |

### F. Floor Unlock Pads (40 Pads Across Stages 1–10)

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| Stage 1 pads (`upgrade_bakery_speed`, `upgrade_capacity`, `upgrade_production_speed`, `stage_1_transform`) | Exact cost deducted once & reward applied | **PASS** (`30`, `60`, `120`, `240`) | **PASS** (`30`, `60`, `120`, `240`) |
| Stage 2 pads (`unlock_shop_boy`, `unlock_foul_oil`, `unlock_server`, `stage_2_transform`) | Exact cost deducted once & reward applied | **PASS** (`75`, `150`, `300`, `600`) | **PASS** (`75`, `150`, `300`, `600`) |
| Stage 3 pads (`unlock_conveyor`, `upgrade_bakery_s3`, `upgrade_counter_s3`, `stage_3_transform`) | Exact cost deducted once & reward applied | **PASS** (`175`, `350`, `700`, `1400`) | **PASS** (`175`, `350`, `700`, `1400`) |
| `pad:s4:unlock_potato`, `unlock_waiter`, `stage_4_transform` | Exact cost deducted once & reward applied | **PASS** (`435`, `870`, `3480`) | **PASS** (`435`, `870`, `3480`) |
| `pad:s4:unlock_egg` | Deducts 1740 once & unlocks egg station | **FAIL** — Deducted `1668 != 1740` (audit/pad state interference before fix) | **PASS** — `paid=1740 station(egg):unlocked=true vis=true` |
| Stage 5 pads (`unlock_pickles`, `unlock_manager_bakery`, `unlock_manager_cart`, `stage_5_transform`) | Exact cost deducted once & reward applied | **PASS** (`815`, `1630`, `3260`, `6520`) | **PASS** (`815`, `1630`, `3260`, `6520`) |
| Stage 6 pads (`unlock_platter`, `unlock_delivery`, `unlock_manager_kitchen`, `stage_6_transform`) | Exact cost deducted once & reward applied | **PASS** (`1320`, `2640`, `5280`, `10560`) | **PASS** (`1320`, `2640`, `5280`, `10560`) |
| Stage 7 pads (`unlock_branch_mgr_7`, `unlock_shakshuka`, `upgrade_branch_7`, `stage_7_transform`) | Exact cost deducted once & reward applied | **PASS** (`2015`, `4030`, `8060`, `16120`) | **PASS** (`2015`, `4030`, `8060`, `16120`) |
| Stage 8 pads (`unlock_branch_mgr_8`, `unlock_ghee_foul`, `unlock_stuffed_taameya`, `stage_8_transform`) | Exact cost deducted once & reward applied | **PASS** (`2960`, `5920`, `11840`, `23680`) | **PASS** (`2960`, `5920`, `11840`, `23680`) |
| Stage 9 pads (`unlock_branch_mgr_9`, `unlock_pastrami_foul`, `unlock_vip_lounge`, `stage_9_transform`) | Exact cost deducted once & reward applied | **PASS** (`4200`, `8400`, `16800`, `33600`) | **PASS** (`4200`, `8400`, `16800`, `33600`) |
| Stage 10 pads (`unlock_branch_mgr_10`, `unlock_royal_menu`, `unlock_nile_terrace`) | Exact cost deducted once & reward applied | **PASS** (`6050`, `12100`, `24200`) | **PASS** (`6050`, `12100`, `24200`) |
| `pad:s10:stage_10_flagship` | Deducts 48400 once & activates `flagship_crown` | **FAIL** — Deducted `35444 != 48400` | **PASS** — `paid=48400 up(flagship_crown):0->1 price:1690->1969` |

### G. Decor, Branch Map, Prestige & Persistence

| Upgrade | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `decor:lights`, `plants`, `banners`, `lanterns` | Deducts cash+tokens, boosts mult, adds 3D geometry | **PASS** | **PASS** (`mult 1.000->1.110`, `verts 12048->20172`) |
| `branch:switch_stage` | SwitchBtn_2 switches stage to 2 | **PASS** | **PASS** (`stage=2`) |
| `branch:passive_collect` | CollectBtn_7 collects branch 7 passive cash | **PASS** | **PASS** (`passive_before=16 cash_delta=16`) |
| `prestige:reset` & perks (`offline_cap`, `income_boost`, `start_helper`) | Resets stage, awards stars, applies permanent perks | **PASS** | **PASS** (`stars 0->3`, `cap_sec 7200->10800`, `mult 1.35->1.55`, `shop_boy_unlocked=true`) |
| `system:save_reload` | Persists upgrades/helpers/stations/decor & clears stale memory | **FAIL** — `no_stale_leak=false` (`load_game()` did not clear `_helper_levels` / `_station_levels` / `_upgrade_levels`) | **PASS** — `helpers_vis=true stats_match=true no_stale_leak=true` |

### H. Level Gating (`يفتح في لفل N` — All 33 Gated Items)

| Gated Item | Expected Effect | Result Before Fix | Status After Fix |
|---|---|---|---|
| `gate:player:speed` (Lvl 2) | Refuses buy before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:player:collect_radius` (Lvl 2) | Refuses buy before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:player:more_customers` (Lvl 2) | Refuses buy before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *N/A (new)* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:player:tool_power` (Lvl 3) | Refuses buy before Lvl 3; LockIcon + `يفتح في لفل 3`; unlocks at Lvl 3 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 3' unlocked=true bought=true` |
| `gate:specialty:foul_oil` (Lvl 2) | Refuses `buy_upgrade` below Lvl 2; succeeds at Lvl 2 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:shakshuka_menu` (Lvl 7) | Refuses `buy_upgrade` below Lvl 7; succeeds at Lvl 7 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:ghee_foul_menu` (Lvl 8) | Refuses `buy_upgrade` below Lvl 8; succeeds at Lvl 8 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:stuffed_taameya_menu` (Lvl 8) | Refuses `buy_upgrade` below Lvl 8; succeeds at Lvl 8 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:pastrami_menu` (Lvl 9) | Refuses `buy_upgrade` below Lvl 9; succeeds at Lvl 9 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:vip_lounge` (Lvl 9) | Refuses `buy_upgrade` below Lvl 9; succeeds at Lvl 9 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:royal_menu` (Lvl 10) | Refuses `buy_upgrade` below Lvl 10; succeeds at Lvl 10 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:nile_terrace` (Lvl 10) | Refuses `buy_upgrade` below Lvl 10; succeeds at Lvl 10 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:specialty:flagship_crown` (Lvl 10) | Refuses `buy_upgrade` below Lvl 10; succeeds at Lvl 10 | *Ungated* | **PASS** — `blocked=true bought=true` |
| `gate:station:potato` (Lvl 4) | Refuses `buy_station_upgrade` before Lvl 4; LockIcon + `يفتح في لفل 4`; unlocks at Lvl 4 | *Hidden in UI, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 4' unlocked=true bought=true` |
| `gate:station:egg` (Lvl 4) | Refuses `buy_station_upgrade` before Lvl 4; LockIcon + `يفتح في لفل 4`; unlocks at Lvl 4 | *Hidden in UI, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 4' unlocked=true bought=true` |
| `gate:station:pickles` (Lvl 5) | Refuses `buy_station_upgrade` before Lvl 5; LockIcon + `يفتح في لفل 5`; unlocks at Lvl 5 | *Hidden in UI, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 5' unlocked=true bought=true` |
| `gate:station:platter` (Lvl 6) | Refuses `buy_station_upgrade` before Lvl 6; LockIcon + `يفتح في لفل 6`; unlocks at Lvl 6 | *Hidden in UI, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 6' unlocked=true bought=true` |
| `gate:station:delivery` (Lvl 6) | Refuses `buy_station_upgrade` before Lvl 6; LockIcon + `يفتح في لفل 6`; unlocks at Lvl 6 | *Hidden in UI, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 6' unlocked=true bought=true` |
| `gate:helper:shop_boy` (Lvl 2) | Refuses `buy_helper_upgrade` before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:helper:server` (Lvl 2) | Refuses `buy_helper_upgrade` before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:helper:conveyor` (Lvl 3) | Refuses `buy_helper_upgrade` before Lvl 3; LockIcon + `يفتح في لفل 3`; unlocks at Lvl 3 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 3' unlocked=true bought=true` |
| `gate:helper:waiter` (Lvl 4) | Refuses `buy_helper_upgrade` before Lvl 4; LockIcon + `يفتح في لفل 4`; unlocks at Lvl 4 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 4' unlocked=true bought=true` |
| `gate:helper:manager_bakery` (Lvl 5) | Refuses `buy_helper_upgrade` before Lvl 5; LockIcon + `يفتح في لفل 5`; unlocks at Lvl 5 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 5' unlocked=true bought=true` |
| `gate:helper:manager_cart` (Lvl 5) | Refuses `buy_helper_upgrade` before Lvl 5; LockIcon + `يفتح في لفل 5`; unlocks at Lvl 5 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 5' unlocked=true bought=true` |
| `gate:helper:delivery_rider` (Lvl 6) | Refuses `buy_helper_upgrade` before Lvl 6; LockIcon + `يفتح في لفل 6`; unlocks at Lvl 6 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 6' unlocked=true bought=true` |
| `gate:helper:manager_kitchen` (Lvl 6) | Refuses `buy_helper_upgrade` before Lvl 6; LockIcon + `يفتح في لفل 6`; unlocks at Lvl 6 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 6' unlocked=true bought=true` |
| `gate:helper:branch_manager_7` (Lvl 7) | Refuses `buy_helper_upgrade` before Lvl 7; LockIcon + `يفتح في لفل 7`; unlocks at Lvl 7 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 7' unlocked=true bought=true` |
| `gate:helper:branch_manager_8` (Lvl 8) | Refuses `buy_helper_upgrade` before Lvl 8; LockIcon + `يفتح في لفل 8`; unlocks at Lvl 8 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 8' unlocked=true bought=true` |
| `gate:helper:branch_manager_9` (Lvl 9) | Refuses `buy_helper_upgrade` before Lvl 9; LockIcon + `يفتح في لفل 9`; unlocks at Lvl 9 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 9' unlocked=true bought=true` |
| `gate:helper:branch_manager_10` (Lvl 10) | Refuses `buy_helper_upgrade` before Lvl 10; LockIcon + `يفتح في لفل 10`; unlocks at Lvl 10 | *UI-only stage pill, unguarded in Game* | **PASS** — `blocked=true icon=true 'يفتح في لفل 10' unlocked=true bought=true` |
| `gate:decor:plants` (Lvl 2) | Refuses `buy_decor` before Lvl 2; LockIcon + `يفتح في لفل 2`; unlocks at Lvl 2 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 2' unlocked=true bought=true` |
| `gate:decor:banners` (Lvl 3) | Refuses `buy_decor` before Lvl 3; LockIcon + `يفتح في لفل 3`; unlocks at Lvl 3 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 3' unlocked=true bought=true` |
| `gate:decor:lanterns` (Lvl 4) | Refuses `buy_decor` before Lvl 4; LockIcon + `يفتح في لفل 4`; unlocks at Lvl 4 | *Ungated* | **PASS** — `blocked=true icon=true 'يفتح في لفل 4' unlocked=true bought=true` |
