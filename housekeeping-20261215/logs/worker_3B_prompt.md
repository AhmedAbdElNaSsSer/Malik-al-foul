You are Worker 3B (Audit Test Author & Runner) for "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY CREATE OR MODIFY THESE FILES:
- D:\game\logs\upgrade_audit.gd
- D:\game\logs\feature_audit.gd

DO NOT modify any game source files under scripts/, scenes/, data/, or project.godot! If a test reveals a real bug in game code, log it clearly in your report so the orchestrator can fix it.

Read the current `scripts/autoload/game.gd`, `data/economy.json`, `scripts/core/big_number.gd`, `scripts/world/stage1_world.gd`, `scripts/pads/unlock_pad.gd`, `scripts/loop/cooking_station.gd`, `scripts/loop/customer.gd`, `scripts/loop/customer_manager.gd`, `scripts/loop/guide_arrow.gd`, `scripts/helpers/conveyor_belt.gd`, `scripts/helpers/helper_worker.gd`, `scripts/ui/hud.gd`, `scripts/ui/upgrades_drawer.gd`, and `scripts/ui/character_drawer.gd` first so every method/property name is 100% accurate.

TASK 1: Create D:\game\logs\upgrade_audit.gd:
- Runs headless or windowed (`Godot --headless --path D:\game --script D:\game\logs\upgrade_audit.gd` or windowed `--resolution 540x960` — make it work cleanly in windowed mode too!).
- Tests through REAL purchase paths (`Game.buy_upgrade`, `Game.buy_sub_upgrade`, `Game.buy_station_upgrade`, `Game.buy_helper_upgrade`, `Game.buy_decor`, and floor `UnlockPad` completion):
  1. Every player track upgrade (`capacity`, `bakery_speed`, `production_speed`, `speed`, `collect_radius`, `more_customers` including 1:2:4:8 ladder, `tool_power` after completing its sub-upgrades): exact BigNumber cash deduction + real observable gameplay stat/effect!
  2. Every core & extra station (`bakery`, `taameya`, `assembly`, `counter`, `tables`, `potato`, `egg`, `pickles`, `platter`, `delivery`) × 3 axes (`speed`, `capacity`, `quality`): exact deduction + real observable effect!
  3. Every helper (all original 12 + ALL 5 new helpers `cook`, `cleaner`, `tea_boy`, `fryer_chef`, `cashier`, plus stage 11-16 branch managers): exact deduction + visible/active spawn + real gameplay effect!
  4. Every specialty menu upgrade (`foul_oil`..`flagship_crown`, completing required sub-upgrades first): exact deduction + price increase!
  5. Every decor set (`lights`, `plants`, `banners`, `lanterns`): exact cash+token deduction + bonus mult increase + `Decor_<id>` visibility toggle!
  6. Floor unlock pads across stages (testing Stage 1..10 pads including requirements): exact deduction & reward!
  7. Level gating (`يفتح في لفل N`): verify gated upgrades, stations, helpers, and decor are REFUSED (0 cash spent) below `unlock_level`, show `LockIcon` + `"يفتح في لفل N"` in `UpgradesDrawer`, and become buyable at `unlock_level`!
  8. Save & reload persistence (`Game.save_game()` -> `Game.load_game()`): levels, stats, helpers, sub-upgrades, decor persist with zero stale memory leak!
- Print `PASS` / `FAIL` per check and `UPGRADE_AUDIT_SUMMARY passed=X failed=Y total=Z`.

TASK 2: Create D:\game\logs\feature_audit.gd:
- Must contain at least ONE thorough automated check for EVERY item 1–11 AND EVERY CTO fix:
  1. **Feature 1 (Conveyors behind every machine, linked to cart)**: Check `ConveyorBelt.get_machine_conveyors()` & `is_machine_linked(id)` for `bakery`, `taameya`, `potato`, `egg`, `pickles`, `platter`; verify geometry/waypoints exist behind each machine and terminate at the cart, and items flow along belts!
  2. **Feature 2 (Waiting area + patience timer + angry leave comment)**: Verify waiting customers have visible patience bar that counts down (`get_patience_ratio()` decreases); set low patience (`set_patience_remaining(0.15)`), advance physics, assert customer enters `LEAVING_ANGRY`, emits `customer_left_angry`, shows an Egyptian Arabic comment (`is_angry_comment_visible() == true`, non-empty Arabic string), and after ~1.6s comment fades out (`is_angry_comment_visible() == false`)!
  3. **Feature 3 (More helpers + Cook behind cart + Player must stand behind cart to cook)**:
     - With bread+taameya in cart buffers and NO cook helper: place player in front of cart -> advance 2.0s -> assert `output_count == 0` (does NOT cook!).
     - Move player BEHIND cart (`cooking_station.get_cook_spot()`, verify `z < cart.z - 0.5`) -> advance 1.5s -> assert `output_count >= 1` (COOKS!).
     - Move player away, hire `cook` helper (`طباخ`) -> advance -> assert cook helper stands behind cart (`cook_worker.global_position.z < cart.z - 0.5`), `cooking_station.is_cook_helper_present() == true`, and cooks automatically!
     - Verify new helper roles (`cleaner`, `tea_boy`, `fryer_chef`, `cashier`) all unlock, spawn visible, and have real effects (e.g. `tea_boy` restores customer patience, `cleaner` boosts eat speed/tips, `cashier` boosts serve speed/price, `fryer_chef` feeds taameya).
  4. **Feature 4 & 11 (Scene props & lighting baseline check)**: Verify `stage1_world.gd` builds cleanly across stages 1, 5, 10, 11, 13, 15, 16 with waiting area marker and single `DirectionalLight3D`.
  5. **Feature 5 & CTO Perf (Shadow 1024, Dirty Save, No Rebuild on Decor/Tier, Batched Pad Payment, Throttled HUD, Throttled Guide Arrow, 15Hz Helper AI, Customer Cap 8-10)**:
     - `project.godot` / `ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size") == 1024`
     - Dirty save: buying an upgrade marks `Game.is_save_dirty() == true` and does NOT immediately increment `get_save_write_count()`; flushing writes once!
     - No full rebuild on decor unlock or station tier upgrade: record `world.get_build_stage_count()`, unlock decor & upgrade `assembly` tier -> assert `world.get_build_stage_count()` is UNCHANGED while `Decor_*` / tier node `.visible` flips `true`!
     - Batched pad payment: stand player on a pad with enough cash for ~0.55s -> assert `pad.get_spend_call_count()` is batched (<= 8 calls in 0.55s, NOT 33 per-frame calls)!
     - Throttled HUD: emit 20 rapid `cash_changed` signals in 1 frame -> assert `hud.get_hud_refresh_count()` increases by at most 1–2 over 0.15s, not 20!
     - Throttled guide arrow: run 60 frames (~1.0s) -> assert `guide_arrow.get_target_eval_count()` delta is ~5 (<= 8), NOT 60!
     - Helper AI 10–20 Hz: run active helper for ~1.0s (60 physics frames) -> assert `helper.get_ai_tick_count()` is between 10 and 20!
     - Customer cap: set `customer_manager.set_weak_device_mode(true)` -> assert `get_visible_customer_cap() == 8`; desktop `<= 10`!
  6. **Feature 6 (Delivery riders and customers walk away & despawn)**:
     - Customer finishes eating or leaves angry -> reaches exit -> becomes `visible == false` and removed from active customers!
     - Delivery rider drives out to exit -> enters `OFF_STREET` -> `visible == false` (`is_despawned_off_street() == true`)!
  7. **Feature 7 (Hold-to-upgrade repeats)**:
     - Open `UpgradesDrawer` or hold HUD `UpgradeButton` via `button_down` for ~0.9s with plenty of cash -> assert level increases by >= 3 levels automatically -> emit `button_up` -> advance 0.4s -> assert level stops increasing! Also verify stops when cash runs out or maxed!
  8. **Feature 8 (Prestige wipes ALL cash & cooked food, keeps stars/perks)**:
     - Populate cash, player stack, bakery bread, cooking bread/taameya/output tray, extra station items, table cash, conveyor items, lifetime earnings >= `20e6` -> run `Game.do_prestige()` -> assert `Game.cash_bn.is_zero()`, player stack == 0, bakery bread == 0, cooking bread/taameya/output == 0, extra station items == 0, table cash == 0, conveyor in-flight == 0, AND stars/perks/multiplier preserved & increased per exact star formula!
  9. **Feature 9 (Sub-upgrades required before main upgrade)**:
     - Reach Level 3 with plenty of cash -> assert `Game.is_upgrade_requirements_met("tool_power") == false`, `Game.buy_upgrade("tool_power") == false`, `Game.get_upgrade_missing_text("tool_power")` is non-empty Arabic -> buy `sub_copper_ladle` & `sub_sharp_spatula` -> assert `Game.is_upgrade_requirements_met("tool_power") == true` and `Game.buy_upgrade("tool_power") == true`!
  10. **Feature 10 (Character skins, outfits, character change, name save & UI)**:
      - Open `CharacterDrawer`, change name to `"المعلم أحمد"`, character to `"usta"`, skin to `"deep"`, outfit to `"royal_gold"` -> assert Player 3D getters match, HUD `PlayerNamePlaque` displays `"المعلم أحمد"`, save & reload `Game.load_game()` -> assert all 4 persist!
  11. **CTO Bug Fixes (`maxi->mini` cap, highest-stage cost scaling, pad `requires`)**:
      - `maxi -> mini`: at Stage 1 (`max_stage_unlocked = 1`), assert station max cap is `mini(st_max, stage_cap)` (not `maxi`!) and `buy_station_upgrade` stops at the smaller cap!
      - Highest-stage cost scaling: advance to Stage 5, record `upgrade_cost_bn("capacity")` and `station_upgrade_cost_bn("bakery", "speed")`, call `Game.switch_stage(1)` -> assert costs remain IDENTICAL to Stage 5 (do NOT drop back to Stage 1's cheaper growth)!
      - Pad `requires`: at Stage 1, assert `stage_1_transform` pad is locked (`is_pad_soft_gate_met("stage_1_transform") == false`), cannot be paid until its requirements (including 60% station upgrades gate) are met, and unlocks once met!
  12. **CTO BigNumber & Save Version 2 Migration**:
      - Arithmetic (`add`, `sub`, `mul`, `div`, `pow_float`, `sqrt_bn`, `round5`, `cmp`) with huge values (`1e30`, `2.5e45`).
      - Formatting suffixes: verify `K`, `M`, `B`, `T`, `aa`, `ab` with Latin digits only!
      - Save/load round-trip with huge value (`BigNumber.from_string("4.25e36")`) -> `save_game()` -> `load_game()` -> assert `cash_bn` and `lifetime_earnings_bn` match accurately!
      - Save v1 -> v2 migration: write a synthetic v1 `save.json` (integer `"cash": 12345`, no `"save_version"` key) -> call `Game.load_game()` -> assert `cash_bn.to_int() == 12345`, `lifetime_earnings_bn.to_int() >= 12345`, and re-saved JSON contains `"save_version": 2` and string `"cash"`!
- Print `PASS` / `FAIL` per check and `FEATURE_AUDIT_SUMMARY passed=X failed=Y total=Z`.

Run BOTH `upgrade_audit.gd` and `feature_audit.gd` (deleting save.json before each run) and report exact counts and any real bugs discovered!
