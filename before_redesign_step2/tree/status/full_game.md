# ملك الفول — Full Game Delivery Report

Prepared by Orchestrator (`D:\game`).
Engine: Godot 4.8 (`Mobile` renderer, 120 FPS cap, Android portrait `1080x1920`).
Interface contract: `D:\game\CONTRACT_full.md`. Baseline backup: `D:\game\logs\backup_baseline\`.

---

## 1. Completed Features & Systems

### Task 0 — Radius Fix & Global Closest-Zone Arbitration
- Replaced shrunk per-station radii (`0.64–0.85m`) with generous front/side standing zones (`1.25–1.40m`) backed by a zero-allocation global closest-zone-wins arbitrator in `scripts/loop/loop.gd` (`register_zone`, `unregister_zone`, `get_active_zone_id`, `is_zone_active`, `is_any_zone_active`).
- Stage 1 standing zones (`bakery` `1.40m`, `bread_dropoff` `1.30m`, `cart_assembly` `1.30m`, `output_tray` `1.25m`, `counter_serve` `1.35m`, `taameya_fryer` `1.30m`, `trash_bin` `1.30m`) all react reliably from off-center front/side approaches (`±0.35m` X, `+0.45–0.55m` Z) while guaranteeing adjacent stations never transfer the wrong item (`no_taameya_while_serving` verified).

### Task 1 — Stage System & All 10 Stages
Built in `scripts/world/stage_layouts.gd`, `scripts/world/stage1_world.gd`, `scripts/world/camera_rig.gd`, and `scripts/pads/pad_manager.gd`:
1. **Stage 1 — `عربية الفول`**: Approved popular Cairo alley, ful cart, bakery, taameya fryer, 1 plastic table (3 stools), trash bin, 4-pad ladder ending in Stage 1→2 transformation.
2. **Stage 2 — `الكشك`**: Wooden painted kiosk with red/cream/teal striped awning, lantern posts, Shop Boy & Server helpers, foul oil upgrade.
3. **Stage 3 — `المحل الصغير`**: Tiled indoor-outdoor shopfront, indoor steel counter, animated Conveyor Belt, bread oven tier upgrade.
4. **Stage 4 — `محل الحي`**: Neighbourhood shop + sidewalk dining canopy, 2 dining tables (6 stools), Waiter helper, Potato Fryer & Egg Station.
5. **Stage 5 — `المطعم الشعبي`**: Indoor tiled dining hall, chalkboard menus, pickle-jar shelf backdrop, 2 rotating low-poly ceiling fans, Pickles Station, Bakery & Cart Managers.
6. **Stage 6 — `المطعم الكبير`**: Grand 2-level hall with wooden/brass mezzanine balcony & corner stairs, 3 family tables (9 stools), Family Platter Counter, Delivery Bay & Delivery Rider, Kitchen Manager.
7. **Stage 7 — `فرع وسط البلد`**: Khedivial Downtown Cairo limestone/ochre facades, arched shuttered windows, wrought-iron balconies, classic café awning, Branch Map + Prestige unlocked, Branch Manager, Shakshuka specialty.
8. **Stage 8 — `فرع مصر الجديدة`**: Heliopolis arched sandstone colonnade, wide geometric boulevard tiles, low-poly palm trees, brass streetlamps, Ghee Foul & Stuffed Taameya specialties, Decor sets showcase.
9. **Stage 9 — `فرع المعادي`**: Leafy modern Maadi café with cedar/teal wooden pergola, climbing greenery & planter boxes, VIP Lounge corner, VIP customers (`2.5x` payout), Pastrami Foul premium tier.
10. **Stage 10 — `السلسلة على النيل`**: Nile Corniche flagship HQ with cream stone balustrade parapet, blue Nile River water plane + Felucca sailboats, corniche palms & twin-globe lampposts, golden flagship counter & `"ملك الفول"` crown sign.

- **Stage Transformation**: Completing any stage's 4th pad triggers a smooth golden light sweep (`SweepQuad`), gentle `SunLight` warmth pulse, scale-bounce pop-in (`TRANS_BACK`), smooth camera zoom/bound adjustment, and pad/station/world rebuild — strictly zero camera shake and zero extra real-time lights.
- **Station Visual Tiers**: `assembly` and `taameya` stations visibly upgrade at levels 3+ and 6+ (brass trim, extra copper pot / sesame garnish, gold fascia, steel fryer hood).

### Task 2 — Full 10-Stage Economy Curve
- Extended `data/economy.json` and `scripts/autoload/game.gd` to the full `plan.md` §2.7 / `economy.py` curve:
  - Preserved Stage 1 item values (`bread = 3`, `taameya = 5`, `sandwich = 15`) and Stage 1 bakery speed improvement (`2.20s -> 1.47s`).
  - All 10 stages with exact `1 : 2 : 4 : 8` 4-pad ladders (`40` pads total) and per-stage cost growth `g` (`1.35 -> 1.65`).
  - 6 player/tool tracks (`capacity`, `speed`, `bakery_speed`, `production_speed`, `collect_radius`, `tool_power`) + 9 specialty menu upgrades.
  - 10 stations × 3 upgrade axes (`speed`, `capacity`, `quality`), 12 helpers/managers, 4 decor sets (`lights`, `plants`, `banners`, `lanterns`), 3 prestige perks, daily goals, rush hour, offline earnings, Stage 7–10 branch passive income, and backward-compatible `user://save.json` persistence.

### Task 3 — Helpers & Automation
Built in `scripts/helpers/helper_worker.gd`, `scripts/helpers/conveyor_belt.gd`, `scripts/helpers/helper_manager.gd`, `scenes/helpers/helpers.tscn`:
- **Shop Boy (`صبي المحل`)**: Stocks Bakery bread & Taameya into the Cart buffers (balances lowest buffer).
- **Server (`عامل التقديم`)**: Delivers finished sandwiches or unlocked extra items from Output Tray / Extra Stations to the front waiting customer.
- **Conveyor Belt (`سير متحرك`)**: Pooled `MultiMeshInstance3D` animated belt (Lane 1: Bakery → Bread Drop-off; Lane 2 at Lv 2+: Taameya → Assembly).
- **Waiter (`جرسون`)**: Patrols all dining tables (1–3 tables) and collects table cash drops with HUD floating `+N`.
- **Station Managers (`معلم الفرن` / `معلم القدرة` / `معلم المطبخ`)**: Stand beside stations, inspect/nod, and periodically boost buffers & offline production.
- **Delivery Rider (`دليفري`)**: Low-poly scooter & helmeted rider at the Delivery Bay; picks up orders, rides out & returns with high-value delivery cash.
- **Branch Managers (`مدير فرع`, Stages 7–10)**: Welcome guests near entrance and generate passive branch cash while the player visits other branches.

### Task 4 — Customers
Built in `scripts/loop/customer.gd`, `scripts/loop/customer_manager.gd`, `scripts/loop/loop_meshes.gd`:
- 7 distinct flat-shaded low-poly customer variants sharing the matte material: `effendi` (office worker), `schoolkid` (0.76× with red backpack), `grandmother` (`الحاجة`, 0.92× purple shawl & tarha), `tuktuk_driver` (teal/mustard polo), `elderly_man` (galabeya, brown vest, newspaper), `delivery_guest` (helmet & takeout backpack, Stage 6+), and `vip` (dark suit, gold crown-band, golden floor ring & golden order bubble, `2.5x` payout, Stages 9–10).
- All dine-in customers follow the approved counter → multi-table stool seating → eat → cash on table → stand → free stool → exit → re-enter flow with Rush Hour pacing (`1.3×` walk, `0.75×` eat time, zero punishment/fail states).

### Task 5 — New Stations & Menu
- Added `scripts/loop/extra_station.gd` (`potato` Potato Fryer, `egg` Egg Station, `pickles` Pickles Barrel, `platter` Family Platter Counter) and `scripts/loop/delivery_station.gd` (Stage 6+ Delivery Point).
- Extended `scripts/player/player.gd` mixed back stack to all 7 item kinds (`bread`, `taameya`, `sandwich`, `potato`, `egg`, `pickles`, `platter`) using pooled `MultiMeshInstance3D`s with damped-spring sway, plus visible Player Tool Tier props upgrading every 3 `tool_power` levels.
- Order bubbles dynamically display the matching item icon + Latin quantity badge (`x1..x4`); Stage 1 strictly preserves `"sandwich"` orders.

### Task 6 — Progression Systems
- **Offline Earnings**: Timestamped in `save.json`, capped 2h–4h (expandable via Prestige perk), displayed via `scripts/ui/offline_modal.gd` (`استلام` or `مضاعفة x2`).
- **Daily Goals**: 3 scaled goals tracked live with forgiving daily streak and `decor_tokens` rewards (`scripts/ui/daily_goals_drawer.gd`).
- **Rush Hour (`زحمة الفطار`)**: 25s `x2` cash + faster customer flow with HUD countdown banner and manual/periodic trigger.
- **Decor Sets**: 4 sets (`lights`, `plants`, `banners`, `lanterns`) purchasable with cash + `decor_tokens`, visibly rendered in all 10 stages (batched with 0 extra draw calls) and granting cumulative tip/income bonuses.
- **Branch Map & Prestige**: Full 10-stage switcher (`scripts/ui/branch_map_drawer.gd`), Stage 7–10 passive branch cash collection, and Prestige reset (`x1.35` permanent multiplier per generation + Prestige Stars & 3 permanent perks).

### Task 7 & 8 — UI & Performance
- Designer tin-plaque HUD (`scripts/ui/hud.gd`, `upgrades_drawer.gd`, `daily_goals_drawer.gd`, `branch_map_drawer.gd`, `offline_modal.gd`) matching `05-hud.png`.
- **100% Latin digits (`Inter`)**, **RTL Arabic (`Lalezar` / `Cairo`)**, `CoinIcon` next to all prices, **0 occurrences of `"جنيه"`** verified across `scripts/`, `scenes/`, and `data/`.
- `DragJoystick` automatically yields while any `ui_modal` drawer is visible.
- Performance: `Mobile` renderer, `run/max_fps = 120`, strictly **1 `DirectionalLight3D`** across all 10 stages (0 extra lights/shadows, no bloom), 3 batched static `ArrayMesh`es per stage, `MultiMeshInstance3D` pools for stacks/cash/conveyor, pooled customers/helpers/FX, and zero per-frame allocations in hot loops.

---

## 2. Per-Phase Test Results

| Phase | Headless Parse Check | Windowed Touch-Only Flow Test (`logs/flowtest.gd`) | Result |
|---|---|---|---|
| **Phase A** (Radius fix, 10-stage economy, Player 7-item stack, Stages 1–4) | `Godot --headless --path D:\game --quit` → exit `0`, 0 errors | **19/19 PASS** (`22.6s`, clean save deleted): off-center approach on every Stage 1 station, `no_taameya_while_serving`, full Stage 1 cycle, Stage 1→2 touch transformation, Stage 4 6 stools + potato/egg stations | **PASS** |
| **Phase B** (Stages 5–7, Helpers & Conveyor, Delivery & VIP, HUD & Drawers) | `Godot --headless --path D:\game --quit` → exit `0`, 0 errors | **25/25 PASS** (`28.3s`, clean save deleted): full Stage 1 cycle, Stage 2 HUD tag + Shop Boy unlocked via touch & actively stocking bread, Stage 3 Conveyor active, Stage 5 pickles & managers, Stage 6 9 stools & Delivery Point & Rush Hour, Stage 7 Downtown | **PASS** (visual check caught indoor floor height & drawer visibility refresh → fixed in Phase C) |
| **Phase C / Final** (Stages 8–10, Floor/Ring elevation fixes, Branch Map/Prestige/Offline UI, VIP & zero-alloc polish) | `Godot --headless --path D:\game --quit` → exit `0`, 0 errors | **27/27 PASS** (`29.0s`, clean save deleted): all Stage 1 off-center + cycle checks, Stage 1→2 transformation, Shop Boy, Stage 4/6/8/10 systems & decor, populated Upgrades Drawer, Branch Map & Prestige UI, Offline Earnings modal & claim | **PASS** |

---

## 3. Android Debug APK Export

- Command: `D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --export-debug Android D:\game\build\malik-el-foul-debug.apk`
- Result: Exit code `0` (aligned, signed, verified). Not installed; `adb` not used.
- File: `D:\game\build\malik-el-foul-debug.apk`
- Size: **29,484,894 bytes** (`28.12 MiB` / `29.48 MB`)

---

## 4. Final Screenshots Captured & Visually Verified

- `D:\game\logs\final_stage_01.png` — Stage 1 (`1 عربية الفول`) alley, ful cart, bakery, taameya, 4 pads, clean HUD.
- `D:\game\logs\final_stage_04.png` — Stage 4 (`4 محل الحي`) tiled shop, conveyor belt, Shop Boy & Server helpers, Grandmother & Tuk-Tuk driver, pad checkmarks.
- `D:\game\logs\final_stage_06.png` — Stage 6 (`6 المطعم الكبير`) 2nd-floor mezzanine balcony, corner stairs, ceiling fans, Managers, Delivery guest.
- `D:\game\logs\final_stage_08.png` — Stage 8 (`8 فرع مصر الجديدة`) Heliopolis arched colonnade, striped awning, geometric tiles, decor unlocked.
- `D:\game\logs\final_stage_10.png` — Stage 10 (`10 السلسلة على النيل`) Nile Corniche balustrade, palms, flagship counter, VIP customers with gold rings & bubbles, Rush Hour banner.
- `D:\game\logs\final_ui_upgrades.png` — Populated `الترقيات` drawer (Player/Stations/Helpers/Decor tabs).
- `D:\game\logs\final_ui_branches.png` — Populated `خريطة الفروع` Branch Map & Prestige modal.

---

## 5. Known Gaps / Deferred Items

1. **Audio & Haptics**: Procedural/commissioned Egyptian music loops, street ambience, SFX (sizzle, bell, cash flutter, Cairo voice lines), and Android haptic pulses from `plan.md` §3/§6.2 are not included (no audio assets present in workspace).
2. **Real Monetization SDKs**: AdMob rewarded-ad plugin and Google Play Billing IAP (`plan.md` §4) are not wired; the Offline Earnings `مضاعفة x2` button works locally without an ad network SDK.
3. **Interactive Raw-Bean Sweeping / Giant Sack Pushing**: Per the owner-approved Stage 1 cycle (`status/fix2.md`), gameplay uses the Bakery + Taameya Fryer + Cart Assembly + Extra Stations loop rather than loose ground bean-pile sweeping; `tool_power` instead upgrades visible player tool tiers and station interaction efficiency.
4. **On-Device FPS Benchmark**: Not installed/run on the Galaxy S23 Ultra (no `adb` permitted); performance architecture is designed for 120 FPS mobile rendering and ready for device testing.
