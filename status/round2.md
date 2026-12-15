# ملك الفول — Round 2 Delivery Report

**Repository:** `D:\game` (branch `main`, base commit `a8f6066`)  
**Engine:** Godot 4.8 (`Forward Mobile`, 120 FPS cap, Android portrait `1080x1920`)  
**Scope Note (`design_ref/STOP_REDESIGN.md`):** Per the owner's 15 Dec 2026 08:53 instruction, visual/art restyling (items 4 and 11) was halted immediately after Milestone 1 (`e7f9278`) so the team's UI/UX designer can author the final art direction. All gameplay, helpers, conveyors, waiting area, economy tuning, performance, CTO fixes, BigNumber, wardrobe system, verification suites, and APK export were completed in full.

---

## 1. Ahmed's Feature List (Items 1–11)

| # | Feature | Status | Notes |
|---|---|---|---|
| 1 | Conveyor belt behind EVERY machine linked to cooking spot | **done** | [conveyor_belt.gd](file:///D:/game/scripts/helpers/conveyor_belt.gd) builds rear conveyor belts behind all 6 machines (`bakery`, `taameya`, `potato`, `egg`, `pickles`, `platter`) routed along rear trunk (`z = -7.35`) and left-wall trunk (`x = -6.92`) into the cart's left/right rear intakes without obstructing the behind-cart cook lane. Always visible behind active/unlocked machines with pooled `MultiMeshInstance3D` item flow and speed scaling via `conveyor` helper levels. |
| 2 | Customer waiting area + visible patience timer + angry leave with Egyptian Arabic comment | **done** | Dedicated `"منطقة الانتظار"` waiting area with runner mat, outer-right stanchion posts, and 4 counter queue slots ([stage1_world.gd](file:///D:/game/scripts/world/stage1_world.gd), [stage_layouts.gd](file:///D:/game/scripts/world/stage_layouts.gd)). Each waiting customer has a pooled zero-allocation green→yellow→red patience bar above their head ([customer.gd](file:///D:/game/scripts/loop/customer.gd)). When patience reaches 0, the customer enters `LEAVING_ANGRY`, floats a varied Egyptian Arabic comment (`أنا ماشي!`, `استنيت كتير!`, `فين الأكل؟`, `إيه التأخير ده!`, `الأكل فين يا عم!`, `مفيش وقت!`) for ~1s before fading out, and walks off-street to despawn. |
| 3 | More helpers + NEW cook helper (`طباخ`) behind cart; player must stand behind cart to cook at start | **done** | Added 5 new helpers (`cook` طباخ, `cleaner` عامل نظافة, `tea_boy` قهوجي, `fryer_chef` معلم الطعمية, `cashier` كاشير) plus `branch_manager_11..16` across [economy.json](file:///D:/game/data/economy.json), [helper_manager.gd](file:///D:/game/scripts/helpers/helper_manager.gd), and [helper_worker.gd](file:///D:/game/scripts/helpers/helper_worker.gd). [cooking_station.gd](file:///D:/game/scripts/loop/cooking_station.gd) strictly enforces `can_cook_now()` — cooking only runs when the player stands behind the cart (`cart_cook` zone, `z < cart.z - 0.45`) or the hired `cook` helper stands at `get_cook_spot()` behind the cart; standing elsewhere does not cook. [guide_arrow.gd](file:///D:/game/scripts/loop/guide_arrow.gd) guides players to `cart_cook` when ready. |
| 4 | Redesign scene to fill empty spaces | **partial** | Baseline dense Egyptian street dressing (crates, fava-bean sacks, clay water jars, stalls, benches, plants, umbrellas, waiting area) was batched into static meshes in Milestone 1 (`e7f9278`) without blocking walk paths or interaction zones. Halted further visual redesign per [STOP_REDESIGN.md](file:///D:/game/design_ref/STOP_REDESIGN.md) pending the UI/UX designer's specs. |
| 5 | Profile & fix frame drops when everything is upgraded | **done** | Profiled baseline (`a8f6066`) vs post-fix on Stage 10 with all upgrades, stations, helpers, decor, and Rush Hour active. Implemented all CTO performance fixes + reduced bubble texture bake size (`192x224` → `128x148`). Worst frame hitch dropped from **79.82 ms → 22.57–30.52 ms**, draw calls dropped from **352 → 276–280**, and average frame time improved to **8.34–8.38 ms** (~120 FPS). |
| 6 | Delivery riders and customers walk away and disappear (despawn/return to pool) after an order | **done** | Customers walk to extended off-street `street_exit`, smoothly shrink/vanish over the final `1.2m`, hide (`visible = false`), disable physics, and return cleanly to the pool ([customer.gd](file:///D:/game/scripts/loop/customer.gd), [customer_manager.gd](file:///D:/game/scripts/loop/customer_manager.gd)). Delivery riders ride to off-street `street_exit`, shrink smoothly, hide (`visible = false`, `is_despawned_off_street() == true`) during `OFF_STREET`, and reappear on the next cycle ([helper_worker.gd](file:///D:/game/scripts/helpers/helper_worker.gd)). |
| 7 | Hold-to-upgrade repeats fast while held | **done** | Implemented hold-repeat on the main HUD `UpgradeButton` ([hud.gd](file:///D:/game/scripts/ui/hud.gd)) and all buy buttons in Player, Stations, and Helpers tabs of [upgrades_drawer.gd](file:///D:/game/scripts/ui/upgrades_drawer.gd) (`0.30–0.32s` initial delay, `0.075–0.08s` repeat). Stops immediately on release, scroll drag, cash depletion, max level, or lock; drawer updates cards in-place so buttons are never destroyed mid-hold. |
| 8 | Prestige (`جيل جديد`) wipes ALL money and ALL cooked food, keeping stars/perks | **done** | `Game.do_prestige()` wipes `cash_bn`, pending offline cash, branch passive cash, pads, stations, helpers, upgrades, and sub-upgrades while preserving stars, perks, `lifetime_earnings_bn`, and character customization. `prestige_completed` clears `Player` carried stack, `CookingStation` bread/taameya/output tray, `BakeryStation`, `ExtraStation`s, `DeliveryStation` boxes, `CashManager` table cash, `ConveyorBelt` in-flight items, `HelperWorker` carries, and active customers. |
| 9 | Sub-upgrades must be completed before main upgrade can be bought | **done** | Data-driven `sub_upgrades` and `requires[]` in [economy.json](file:///D:/game/data/economy.json) enforced by `Game.buy_upgrade()` and `Game.get_cheapest_upgrade_id()` ([game.gd](file:///D:/game/scripts/autoload/game.gd)). Locked main upgrades in [upgrades_drawer.gd](file:///D:/game/scripts/ui/upgrades_drawer.gd) show Arabic missing-requirement text (`مقفل — أكمل: ...`) and inline sub-upgrade buy buttons. |
| 10 | Character skins, outfits, character change, and character name (saved & shown in UI) | **done** | Full customization system with 4 character archetypes (`moallem`, `ostaz`, `shatra`, `chef`), 4 skin tones (`warm`, `light`, `bronze`, `deep`), 4+ outfits (`classic`, `emerald`, `royal`, `crimson`), and editable Arabic/Latin player name persisted in Save v2 ([game.gd](file:///D:/game/scripts/autoload/game.gd)). Procedural 3D character mesh rebuild in [player.gd](file:///D:/game/scripts/player/player.gd), live HUD name plaque (`PlayerNamePlaque`) and `"شخصيتي"` button in [hud.gd](file:///D:/game/scripts/ui/hud.gd), and Wardrobe modal in [character_drawer.gd](file:///D:/game/scripts/ui/character_drawer.gd) (using placeholder low-poly assets per `STOP_REDESIGN.md`). |
| 11 | Better graphics overall (lighting, materials, details, UI polish) | **partial** | Initial lighting/environment/material tuning (single `SunLight`, warm distant fog, subtle contrast/saturation, polished matte/metal/glass PBR values) landed in Milestone 1 (`e7f9278`). Further UI/art restyling was stopped per [STOP_REDESIGN.md](file:///D:/game/design_ref/STOP_REDESIGN.md) pending the UI/UX designer's specs. |

---

## 2. CTO Code Review Findings

| Category | Finding | Status | Notes |
|---|---|---|---|
| Bug | `maxi` → `mini` in `is_station_upgrade_maxed` | **done** | Fixed in [game.gd](file:///D:/game/scripts/autoload/game.gd): uses `mini(int(st_cfg.get("max_level", 13)), stage_cap)` capped against `max_stage_unlocked`. |
| Bug | `switch_stage` cheaper cost exploit | **done** | All cost curves (`upgrade_cost_bn`, `station_upgrade_cost_bn`, `helper_upgrade_cost_bn`, `sub_upgrade_cost_bn`, `decor_cash_cost_bn`) scale strictly by `max_stage_unlocked` (highest stage reached), never `current_stage`. |
| Bug | Data-driven `requires[]` for pads and upgrades | **done** | Implemented `are_requirements_met()`, `get_missing_requirements()`, `is_upgrade_requirements_met()`, and `is_pad_soft_gate_met()` supporting `pad`, `sub_upgrade`, `upgrade`, `station`, `helper`, `stage`, and `station_upgrades_share` (`0.60` final-pad gate). |
| Perf | Batched pad payment (0.1 s) & throttled UI (4–10 Hz) | **done** | [unlock_pad.gd](file:///D:/game/scripts/pads/unlock_pad.gd) batches `try_spend` every `0.10 s` and throttles `cash_changed` visuals to `0.12 s` (~8.3 Hz). [hud.gd](file:///D:/game/scripts/ui/hud.gd), [upgrades_drawer.gd](file:///D:/game/scripts/ui/upgrades_drawer.gd), and [branch_map_drawer.gd](file:///D:/game/scripts/ui/branch_map_drawer.gd) throttle `cash_changed` UI refreshes to `0.12–0.15 s`. |
| Perf | Dirty save every 5–10 s + pause/exit | **done** | [game.gd](file:///D:/game/scripts/autoload/game.gd) marks dirty via `mark_dirty()` on purchases and flushes every `6.0 s` (`SAVE_FLUSH_INTERVAL_SEC`) and immediately on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST`, `NOTIFICATION_PREDELETE`, and `do_prestige()`. |
| Perf | No full world rebuild on decor or visual-tier changes | **done** | [stage1_world.gd](file:///D:/game/scripts/world/stage1_world.gd) pre-builds toggleable `Decor_*` and `CartTier_*` / `PanTier_*` nodes inside `GeneratedArt`; `_on_decor_unlocked` and `_on_station_upgraded` toggle `.visible` without calling `build_stage()` (`_build_stage_count` unchanged). |
| Perf | Cap visible customers at 8–10 + helper AI at 10–20 Hz | **done** | [customer_manager.gd](file:///D:/game/scripts/loop/customer_manager.gd) caps active visible customers at `10` (desktop) and `8` (weak devices). [helper_worker.gd](file:///D:/game/scripts/helpers/helper_worker.gd) runs AI state decisions at ~15 Hz (`AI_TICK_INTERVAL = 0.066 s`) while interpolating movement smoothly every frame. |
| Perf | Guide arrow throttled to 0.2 s | **done** | [guide_arrow.gd](file:///D:/game/scripts/loop/guide_arrow.gd) evaluates `_update_target()` every `0.20 s` (`TARGET_UPDATE_INTERVAL`) while bobbing/spinning stays smooth every frame. |
| Perf | Directional shadow map size 1024 | **done** | Updated `lights_and_shadows/directional_shadow/size=1024` and `size.mobile=1024` in [project.godot](file:///D:/game/project.godot). |
| Big numbers | `BigNumber` + suffixes `K/M/B/T/aa/ab/...` + Save v2 migration + `lifetime_earnings` | **done** | Implemented [big_number.gd](file:///D:/game/scripts/core/big_number.gd) (`mantissa` + `exponent`, full arithmetic, Latin-only `K/M/B/T/aa..zz` formatting, scientific save strings). Integrated into `Game`, `UnlockPad`, `CashManager`, `Customer`, `DeliveryStation`, and all UI drawers. Save v2 stores strings and migrates legacy v1 integer saves automatically. |

---

## 3. Economy Tuning & Simulation (`design_ref/economy_numbers_r2.md`)

- **Schema documented in:** [docs/economy_schema.md](file:///D:/game/docs/economy_schema.md)
- **Data-driven config:** [data/economy.json](file:///D:/game/data/economy.json) — 16 playable stages (Stages 11–16 in المنيا, القاهرة, الإسكندرية with derived layouts), 6 prestige generations, exact `cost_growth_r` (`1.45..1.75`), exact Stage 1–10 `stage_cost_scale` (`0.5, 5.2, 38, 20.4, 174, 81, 1775, 5061, 1547, 29364`) + geometric Stages 11–16 scaling, `income_slope_a = 0.08`, `x2` milestones at levels `10 / 25 / 50`, station cap `13`, `final_pad_station_gate_share = 0.60`, and exact formulas (`round5(base * stage_cost_scale[s] * r^(n-1))`, `base * price_mult^0.5 * (1 + a*(lvl-1))`, `floor(3 * sqrt(lifetime_earnings / 5e6)) - stars_earned`, `1 + 0.10` per star).
- **Headless Simulation Results** ([logs/economy_sim.gd](file:///D:/game/logs/economy_sim.gd)):
  - **Time to first helper (Stage 1):** `1.55 min` (target `< 5.0 min` — **PASS**)
  - **Longest gap between affordable purchases:** `18.24 min` (Gen 2 Stage 10 waiting for `stage_10_flagship`, target `<= 20.0 min` — **PASS**)
  - **Total active play time:** `53.03 hours` across **6 prestige generations / 16 stages** (Gen targets: `8, 10, 12, 14, 15, 16`; target `>= 50.0 hours` — **PASS**)
  - **Per-stage cumulative active minutes (across 6 generations):** Stage 1: `4.64m`, Stage 2: `7.84m`, Stage 3: `19.02m`, Stage 4: `46.94m`, Stage 5: `59.08m`, Stage 6: `141.69m`, Stage 7: `99.79m`, Stage 8: `91.69m`, Stage 9: `438.98m`, Stage 10: `156.64m`, Stage 11: `274.72m`, Stage 12: `353.02m`, Stage 13: `309.49m`, Stage 14: `456.07m`, Stage 15: `418.54m`, Stage 16: `303.43m`.

---

## 4. Test Results (Clean Save Runs, Zero Script/Runtime Errors)

| Suite | Mode | Passed | Failed | Total | Log |
|---|---|---|---|---|---|
| Headless Load (`--headless --quit`) | Headless | 1 | 0 | 1 | exit `0`, 0 errors |
| `logs/economy_sim.gd` | Headless | All targets | 0 | 3 targets | [economy_sim.gd](file:///D:/game/logs/economy_sim.gd) |
| `logs/feature_audit.gd` | Headless | **37** | **0** | **37** | [final_feature_audit.txt](file:///D:/game/logs/final_feature_audit.txt) |
| `logs/upgrade_audit.gd` | Headless | **132** | **0** | **132** | [final_upgrade_audit.txt](file:///D:/game/logs/final_upgrade_audit.txt) |
| `logs/touchtest.gd` | Windowed `540x960` | **18** | **0** | **18** | [final_touchtest.txt](file:///D:/game/logs/final_touchtest.txt) |
| `logs/flowtest.gd` | Windowed `540x960` | **27** | **0** | **27** | [final_flowtest.txt](file:///D:/game/logs/final_flowtest.txt) |
| **Combined Automated Checks** | — | **214** | **0** | **214** | **0 script/runtime errors** |

---

## 5. Frame-Time Profiling (Everything Upgraded, Stage 10 + Rush Hour, Windowed `540x960`)

| Measurement | Baseline (`a8f6066`) | Post-Fix (Wave 2) | Final Verified (`7c88b47`) |
|---|---|---|---|
| Average frame time | `8.61 ms` | `8.34 ms` | **`8.38 ms`** (~119.3 FPS) |
| 95th percentile (`p95`) | `9.32 ms` | `9.57 ms` | **`9.54 ms`** |
| Worst frame spike | `79.82 ms` | `22.57 ms` | **`30.52 ms`** (178/180 frames < 16.67 ms) |
| Draw calls / frame | `352` | `276` | **`280`** (-72 draw calls with 5 new helpers + 6 conveyors) |
| Primitives / frame | `83,921` | `77,779` | **`79,447`** |

---

## 6. Verified Screenshots (`D:\game\logs\`)

All 10 screenshots were captured at `540x960` and visually inspected; 3 UI/visibility defects found on first pass (future-stage filler sub-upgrades showing early in `UpgradesDrawer`, wide single-line locked final-pad text, and waiting customer patience bar z-order/height) were fixed and re-verified:

1. `D:\game\logs\r2_stage_01.png` — Stage 1 (`عربية الفول`), player name plaque (`المعلم`), waiting area (`منطقة الانتظار`), patience bar, rear conveyors, concise locked final pad.
2. `D:\game\logs\r2_stage_05.png` — Stage 5 (`المطعم الشعبي`), multiple helpers, waiting area, 750K BigNumber HUD.
3. `D:\game\logs\r2_stage_10.png` — Stage 10 (`السلسلة على النيل`), VIP customer, BigNumber (`11.8M`, `304M` flagship pad), conveyors, helpers.
4. `D:\game\logs\r2_conveyors.png` — Stage 6 showing conveyor network behind all 6 machines linked to the cart.
5. `D:\game\logs\r2_waiting_area.png` — Waiting area with queued customers, visible yellow/green patience bar, and Tea Boy (`قهوجي`) serving tea.
6. `D:\game\logs\r2_angry_comment.png` — Impatient customer leaving angry with floating Egyptian Arabic comment (`فين الأكل؟`).
7. `D:\game\logs\r2_cook_behind_cart.png` — Cook helper (`طباخ`, white chef toque) standing behind the counter actively cooking with simmering qidra.
8. `D:\game\logs\r2_upgrades_drawer.png` — `الترقيات` drawer showing `قوة الأدوات` locked (`مقفل — أكمل: يتطلب: مغرفة نحاس، مقصوصة حامية`) with inline sub-upgrade buy buttons and `زباين أكتر`.
9. `D:\game\logs\r2_character_screen.png` — `تخصيص الشخصية` Wardrobe modal with name input (`المعلم أحمد`), 4 characters, 4 skin tones, and outfits.
10. `D:\game\logs\r2_prestige.png` — `خريطة الفروع` with 16-stage branch list and Prestige panel (`الجيل 1 / 6`, `50M` lifetime earnings, `+9` stars, `بدء جيل جديد`, wipe notice).

---

## 7. Git Commits Pushed (`origin/main`)

1. `e7f9278` — `Round 2 milestone 1: BigNumber, CTO fixes, 16-stage economy, dense world, behind-cart cooking & patience`
2. `2fcb128` — `Round 2 milestone 2: all-machine conveyors, 5 new helpers, hold-to-upgrade, sub-upgrades, wardrobe, 50h+ economy`
3. `7c88b47` — `Round 2 milestone 3: test-driven fixes (scroll tap, BigNumber signals, presets, Stage 11-12, UI polish)`
4. *(Final report commit follows)* — `Round 2 final status report`

---

## 8. Debug APK Export

- **Path:** `D:\game\build\malik-el-foul-debug.apk`
- **Size:** `32,909,064 bytes` (`31.38 MB`)
- **Status:** Exported headless (`EXIT=0`), aligned, signed, and verified. Not installed on any device (`adb` not used).

---

## 9. Remaining / Hand-off Items

- **Items 4 & 11 (Final Visual Redesign & Art Polish):** Intentionally paused per `design_ref/STOP_REDESIGN.md` for the team's UI/UX designer to deliver final scene dressing, lighting/material direction, UI restyle, and character/outfit art assets.
- **Stage 11–16 Custom World Art:** Currently use distinct Minya / Cairo / Alexandria derived playable layouts ready for designer art passes.
- **Audio & Real Monetization SDKs:** Out of scope for Round 2 (same as baseline).


---

## Main menu

Added the placeholder Main Menu, Reset Confirm dialog, in-game `☰` Menu Button + Pause Sheet, Settings persistence, and Credits screen using the existing `UIStyle` helpers (no visual redesign per `design_ref/STOP_REDESIGN.md`).

### What Was Done
- **Main Menu at Launch (`scripts/ui/main_menu_overlay.gd`):**
  - Shown automatically at boot over the paused 3D world using the current `"ملك الفول"` tin-plaque title (no new logo).
  - **Save detection (`scripts/autoload/game.gd`):** `inspect_save_file()` / `has_valid_save()` validates `user://save.json`. Missing, empty, or corrupt saves are treated as no save; corrupt saves are backed up to `user://save.bak.json` with zero error popups.
  - **«كمل» (Continue):** Shown **only** when a valid save exists; loads saved progress and enters gameplay. When no valid save exists, «كمل» is hidden and «لعبة جديدة» is promoted to the primary gold button.
  - **Offline-earnings timing (`scripts/ui/offline_modal.gd`, `scripts/autoload/game.gd`):** Offline earnings are deferred while on the Main Menu and appear only after pressing «كمل».
  - **«لعبة جديدة» (New Game) & Confirm Dialog:** Starts fresh directly when no save exists. When a valid save exists, opens a confirmation dialog containing «متأكد؟ هتبدأ من الأول» with current-save summary, destructive confirm, and safe cancel (cancel button, tap outside, or Back keeps the save). Confirming wipes save + all runtime state (cash, stages, upgrades, sub-upgrades, helpers, conveyors, cooked food, player stack/position, customers, pads, decor, character customization) while preserving sound/music settings, starts at Stage 1, and writes a fresh save immediately.
- **In-Game `☰` Menu Button & Pause Sheet (`scripts/ui/hud.gd`, `scripts/ui/menu_icon.gd`, `scripts/ui/pause_sheet.gd`):**
  - Added a procedural `☰` `MenuButton` in the top-right HUD under the wallet (replacing any HUD settings gear).
  - Pressing `☰` opens the `«إيقاف مؤقت»` pause sheet and freezes gameplay via `SceneTree.paused` (customers, helpers, conveyors, stations, pads, and timers freeze while overlays remain interactive via `PROCESS_MODE_ALWAYS`).
  - Contains «كمّل اللعب» (resume), Settings toggles («الصوت» and «الموسيقى», persisted in `user://settings.json` and also accessible from Main Menu «الإعدادات»), «الحقوق» (Credits), and «القائمة الرئيسية» (autosaves atomically via temp file + backup first, with inline retry/leave fallback on error, then returns to Main Menu where «كمل» is shown).
- **Credits Screen (`scripts/ui/credits_overlay.gd`):**
  - Reachable from both the Main Menu and the Pause Sheet; displays `res://assets/CREDITS.txt` when present or a clean Arabic placeholder list («ملك الفول», «الحقوق هتتضاف هنا», fonts list) with a «رجوع» back button.
- **Automated Test Support & Suite:**
  - Added menu-skip hooks (`--skip-menu` / `--skip-main-menu`, `MALIK_SKIP_MENU=1`, `Game.set_skip_main_menu(true)`) and updated `logs/flowtest.gd`, `logs/touchtest.gd`, `logs/upgrade_audit.gd`, `logs/feature_audit.gd`, and `logs/capture_r2_screenshots.gd` without weakening any checks.
  - Added `logs/menu_test.gd` (16 simulated-touch checks covering launch state, no-save/empty/corrupt-backup handling, Credits open/close, New Game direct start, HUD `☰` replacing gear, Pause Sheet freezing timers/entities, Sound/Music toggles, Resume, Return to Main Menu autosave, Continue state restore + deferred offline popup, Reset Confirm text/cancel/tap-outside/full reset, and Latin-only digits).
  - Pre-edit backup created at `D:\game_backups\before_main_menu`.

### Test Counts (Clean Save Runs, Zero Script/Runtime Errors)
| Suite | Mode | Passed | Failed | Total |
|---|---|---|---|---|
| Headless Load (`--headless --quit`) | Headless | 1 | 0 | 1 |
| `logs/menu_test.gd` | Windowed `540x960` | **16** | **0** | **16** |
| `logs/flowtest.gd` | Windowed `540x960` | **27** | **0** | **27** |
| `logs/touchtest.gd` | Windowed `540x960` | **18** | **0** | **18** |
| `logs/upgrade_audit.gd` | Headless | **132** | **0** | **132** |
| `logs/feature_audit.gd` | Headless | **37** | **0** | **37** |
| `logs/economy_sim.gd` | Headless | **PASS** | **0** | All 3 targets |
| **Combined Automated Checks** | — | **230** | **0** | **230** |

### Verified Screenshots (`D:\game\logs\`, `540x960`)
1. `D:\game\logs\r2_main_menu_save.png` — Main menu with valid save («كمل» gold primary + «لعبة جديدة» secondary + save summary line, current «ملك الفول» title plaque, top «الإعدادات» / «الحقوق»).
2. `D:\game\logs\r2_main_menu_nosave.png` — Main menu with no save («كمل» hidden; «لعبة جديدة» as sole gold primary button).
3. `D:\game\logs\r2_main_menu_confirm.png` — Reset confirm dialog showing «متأكد؟ هتبدأ من الأول», current save card, «امسح وابدأ من جديد», and «إلغاء».
4. `D:\game\logs\r2_pause_sheet.png` — Pause sheet («إيقاف مؤقت») with «كمّل اللعب», «الصوت»/«الموسيقى» toggles, «الحقوق», and «القائمة الرئيسية».
5. `D:\game\logs\r2_credits.png` — Credits screen («الحقوق») with «ملك الفول», placeholder attribution text, and «رجوع» back button.
6. `D:\game\logs\r2_hud_menu_button.png` — In-game HUD showing the top-right `☰` menu button under the wallet (no settings gear in HUD).

### Git Commit & Debug APK
- **Implementation Commit:** `dc5984a` (`Add main menu, pause sheet, reset confirm, credits, and HUD menu button`) pushed to `origin/main` (followed by this report update commit).
- **Debug APK Path:** `D:\game\build\malik-el-foul-debug.apk`
- **Debug APK Size:** `34,152,420 bytes` (`32.57 MB`) — exported headless (`EXIT=0`), aligned, signed, and verified (not installed on any device).
