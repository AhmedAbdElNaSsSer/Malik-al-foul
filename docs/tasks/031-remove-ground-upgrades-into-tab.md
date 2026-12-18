# Task 031 — Remove ground upgrade pads across all stages and move them into the Upgrades tab

## What was done
- Disabled all interactive ground upgrade and stage-transform pads (`UnlockPad`) across all 10 stages in `scripts/pads/pad_manager.gd` and `scripts/pads/unlock_pad.gd` (`visible = false`, `monitoring = false`, `monitorable = false`, `ChipLayer` / `ChipRoot` hidden, processing stopped).
- Removed the three Stage 1 sidewalk diamond pad inlays in `scripts/world/hara_corner.gd` and the Stage 2–10 floor pad markers (`_build_locked_room_marker` floor padlock/price plaques and the Tier 4 `صالة VIP · 3.2M` floor preview plaque) in `scripts/world/env_tiers.gd` so nothing purchasable stays drawn on the ground.
- Added purchase helpers in `scripts/autoload/game.gd` (`get_pad_remaining_cost`, `get_stage_transform_pad_id`, `get_station_unlock_pad_id`, `get_station_unlock_cost`, `buy_station_unlock`, `can_buy_stage_transform`, `buy_stage_transform`, and `_sync_upgrade_unlock_pads`) preserving exact pad costs, unlock rules, effects, and partial `pad_paid` credit from earlier saves.
- Updated `scripts/ui/upgrades_drawer.gd` so every removed ground upgrade is buyable inside the existing «ترقيات» drawer without duplicating existing items:
  - Added a top `NextStageCard` (`المرحلة الجاية: <name>`) above the tabs for `stage_1_transform` through `stage_9_transform` (exact pad cost, hidden at Stage 10 or when revisiting earlier branches).
  - Replaced the `"افتحها من الأرض"` (`PadUnlockPill`) placeholder in the `المحطات` tab with live buy buttons for extra station unlocks (`potato` 435, `egg` 1,740, `pickles` 815, `platter` 1,320, `delivery` 2,640).
  - Added a fifth sub-tab `المنيو` (`TAB_MENU`) for all 9 specialty/menu upgrades (`foul_oil`, `shakshuka_menu`, `ghee_foul_menu`, `stuffed_taameya_menu`, `pastrami_menu`, `vip_lounge`, `royal_menu`, `nile_terrace`, `flagship_crown`) with their exact prices, unlock levels, level badges, and price-bonus effects.
  - Connected `Game.pad_completed` and guarded deferred scroll restoration with `_scroll_restore_token` so switching tabs always resets scroll cleanly.
- Updated `tests/stage1_hara.gd` and added `tests/upgrades_tab_test.gd` to verify disabled ground pads in stages 1–10, drawer purchases, gating, effects, no duplicates, and legacy save compatibility.

## Files touched
- `scripts/autoload/game.gd`
- `scripts/pads/pad_manager.gd`
- `scripts/pads/unlock_pad.gd`
- `scripts/world/hara_corner.gd`
- `scripts/world/env_tiers.gd`
- `scripts/ui/upgrades_drawer.gd`
- `tests/stage1_hara.gd`
- `tests/upgrades_tab_test.gd`
- `docs/tasks/031-remove-ground-upgrades-into-tab.md`
- `docs/tasks/README.md`

## Problems and fixes
- **Camera lerp timing in `tests/stage1_hara.gd`**: After replacing the 135-frame pad-walk wait with an instant `NextStageButton` press in the Upgrades drawer, `cam.size` was still lerping toward Stage 2's ortho size at 5 frames; waiting 60 frames let the camera settle cleanly.
- **Deferred scroll restore clobbering tab switches**: When `stage_changed` triggered a deferred scroll restore on the same frame `open_drawer("menu")` requested a scroll reset, the deferred call overwrote `reset_scroll()`. Guarding the deferred restore with `_scroll_restore_token` fixed the race.

## How to test (headless)
Use a fresh `APPDATA` directory:

```text
Godot_v4.8-stable_win64_console.exe --headless --path . --quit
Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script tests/stage1_hara.gd
Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script tests/upgrades_tab_test.gd
```

## Results
- Load check: exited 0, no script or parse errors.
- `tests/stage1_hara.gd`: `HARA_SUMMARY passed=79 failed=0 total=79`.
- `tests/upgrades_tab_test.gd`: `UPGRADES_TAB_SUMMARY passed=102 failed=0 total=102`.
- Real-renderer captures (`540x960`, Vulkan Forward Mobile):
  - `logs/captures/t031_stage_01.png` (`tools/capture_world.gd`, `CAPTURE_STAGES=1 CAPTURE_PREFIX=t031 CAPTURE_FRAMES=280`): Stage 1 sidewalk has no upgrade diamonds or floating plaques; cart, queue, bakery, fryer, camera, and portrait framing are intact.
  - `logs/captures/t031_later_stage.png`: Stage 4 shows no ground upgrade pads and no floor price plaques in locked rooms.
  - `logs/captures/t031_upgrades_tab.png`, `logs/captures/t031_stations_tab.png`, and `logs/captures/t031_menu_tab.png`: «ترقيات» drawer displays `المرحلة الجاية`, station unlock buy buttons (`435`, `1,740`), and `المنيو` upgrades with unmirrored RTL Arabic and Latin digits.
