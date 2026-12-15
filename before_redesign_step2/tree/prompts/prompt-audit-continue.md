You are the ORCHESTRATOR (Pro) for the Godot 4.8 Android game "ملك الفول" in D:\game. CONTINUE an interrupted task. Do NOT start over, do NOT redo the before-fix audit (its results are saved in D:\game\logs\upgrade_audit_before.json and audit_before_run.txt: 87 PASSED / 21 FAILED of 108).

Rules: Do NOT use adb, do not install, do not run npm, do not delete user files, do not git push. Backups go in D:\game\logs (backup already at D:\game\logs\backup_before_upgrade_audit). Godot: D:\tools\godot\Godot_v4.8-stable_win64_console.exe. Keep the approved gameplay cycle, 10 stages, pinch zoom, touch fixes and smooth scrolling working. Latin digits only in UI. Target 120 fps. Orchestrate up to 3 parallel workers (gemini-4-hydrogen-high) on separate files if helpful; pass prompts via stdin, not -p. If you hit a quota error, stop cleanly and write what remains to D:\game\status\audit_continue_notes.md.

STATE SO FAR: a previous session began fixing the 21 failures and modified scripts/autoload/game.gd, scripts/helpers/helper_manager.gd, scripts/helpers/helper_worker.gd, scripts/loop/bakery_station.gd, cooking_station.gd, taameya_station.gd, extra_station.gd, delivery_station.gd, customer.gd, customer_manager.gd and logs/upgrade_audit.gd between 15:34 and 15:35, then died on quota. Inspect those changes (diff against the backup) and keep what is good.

The 21 failures before the fix were:
- player:tool_power: stat changes but no station rate/transfer/price/visual change at Lv 2
- station:bakery:capacity: clamped at MAX_VISUAL_BREAD=12
- station:bakery:quality: sandwich price unchanged
- station:taameya:capacity: station_level never read
- station:taameya:quality: sandwich price unchanged
- station:assembly:capacity: clamped to MAX_BREAD_BUFFER=12
- station:counter:speed: serve_interval never read in customer.gd
- station:counter:capacity: active_pool_count never read
- station:tables:speed / capacity / quality: never read
- helper:manager_bakery: visible but bakery.boost_from_manager() missing
- helper:manager_cart: visible but cooking.boost_from_manager() missing
- helper:delivery_rider: drawer purchase leaves is_station_unlocked('delivery')=false
- helper:manager_kitchen: never boosts extra stations
- station:delivery:speed/capacity/quality: never read
- pad:s4:unlock_egg: deducted 1668 != cost 1740
- pad:s10:stage_10_flagship: deducted 35444 != cost 48400
- system:save_reload: no_stale_leak=false

TASK 1: Finish fixing every one of these so the audit passes (a real observable effect, cash deducted exactly once, persistence after save/load). Also check Ahmed's report: in the upgrades drawer, buying a new worker/helper shows no visible effect. Make sure a helper bought from the drawer spawns visibly near its station in the current stage (camera/visibility, stage gating, unlock flags), and explain the cause in the report.

TASK 2 (NEW): add upgrade «زباين أكتر» (more customers) to the upgrades drawer with levels. Each level raises customer spawn rate and max concurrent customers (capped by seats/queue capacity). Price on the existing 1:2:4:8 ladder / growth curve in data\economy.json. Persist across save/load. Cash deducted exactly once.

TASK 3 (NEW): gate upgrades by level. Helpers and every upgrade stay locked until the player reaches the required level/stage. A locked card shows a lock icon and «يفتح في لفل N» (Latin digits). Buying impossible while locked (no cash deducted, and the purchase function itself must refuse, not only the UI). The card unlocks automatically with small unlock feedback (pop/glow, no shaking) when the level is reached. Put unlock levels in data\economy.json on a sensible curve: early helpers (shop boy, server) in the first stages, waiter/conveyor mid, managers and branches later. Define what "level" means (stage number shown as لفل) and use it consistently. Make sure the existing flow test is not broken by gating (adjust tests only if they buy something now legitimately locked, and say so).

TASK 4 TESTS: extend D:\game\logs\upgrade_audit.gd: «زباين أكتر» asserts more customers actually spawn over simulated time and concurrent count rises within capacity, ladder pricing, persistence. Gating: for each gated upgrade/helper, locked before its level (buy fails, cash unchanged, card shows lock + «يفتح في لفل N») and buyable after reaching the level, unlocking automatically.

TASK 5: table upgrade | expected effect | result before fix (works/broken + why) | status after fix, including rows for «زباين أكتر» and for level gating of each gated item. Save to D:\game\status\upgrades_audit.md (English).

TASK 6: headless load with no errors; rerun upgrade audit, the 27-check D:\game\logs\flowtest.gd and D:\game\logs\touchtest.gd (delete %APPDATA%\Godot\app_userdata\ملك الفول\save.json before clean runs). Save screenshots D:\game\logs\audit_helper_shopboy.png, audit_helper_server.png, audit_helper_waiter.png, audit_locked_cards.png and look at them to confirm workers and locked cards are visible. Re-export debug APK headless to D:\game\build\malik-el-foul-debug.apk (do not install). Write a short final summary to D:\game\status\audit_continue_notes.md with test counts.
