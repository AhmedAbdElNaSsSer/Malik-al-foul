# Touch Drops, Pinch-to-Zoom & Smooth Drawer Scrolling Report

## 1. Root Cause Analysis — Touch Drops While Walking

Investigation of `scripts/ui/drag_joystick.gd`, `scripts/ui/hud.gd`, `export_presets.cfg`, and `project.godot` identified five compounding causes behind walking drops on Android:

1. **Transient `NOTIFICATION_WM_WINDOW_FOCUS_OUT` ended the active drag (`scripts/ui/drag_joystick.gd:33-35`)**
   - Previously:
     ```gdscript
     if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
         _end_drag()
     ```
   - With `screen/immersive_mode=true` (`export_presets.cfg:33`), Android system overlays (edge gesture hints, volume toast, notification peek, game booster) can fire `NOTIFICATION_WM_WINDOW_FOCUS_OUT` while the finger remains on the screen, immediately calling `_end_drag()` and stopping the player.
   - **Fix**: Only `NOTIFICATION_APPLICATION_PAUSED` resets touch state.

2. **Anomalous / Android `touch.canceled` handling (`scripts/ui/drag_joystick.gd:67-72`)**
   - Previously:
     ```gdscript
     if touch.pressed and not touch.canceled:
         ...
     else:
         if _active and not _mouse_active and touch.index == _touch_index:
             _end_drag()
     ```
   - Any `InputEventScreenTouch` with `canceled = true` (even with `pressed = true`, or transient Android edge/palm gesture cancels) immediately ended the drag, and subsequent `InputEventScreenDrag` events were ignored until the player lifted and touched again.
   - **Fix**: Pressed events with `canceled = true` are ignored; release/cancel events for unrelated finger indices never affect `_touch_index`; a system cancel on the tracked finger safely clears movement so walking cannot get stuck, while allowing seamless re-attach if `InputEventScreenDrag` for that same index continues arriving within `600 ms`.

3. **Static joystick origin without base-follow (`scripts/ui/drag_joystick.gd:109-123`)**
   - Previously `_origin` stayed fixed at the initial touchdown position while `_knob_pos` clamped at `BASE_RADIUS` (100 px). Dragging across the screen and reversing direction stranded the finger far from `_origin` and caused sudden deadzone stops when pulling back across `_origin`.
   - **Fix**: When `dist > BASE_RADIUS`, `_origin` smoothly follows behind the finger (`_origin = pos - dir * BASE_RADIUS`) while keeping the knob clamped at `BASE_RADIUS` — never ending the drag regardless of screen position or passing over HUD buttons.

4. **Blocked-control hit test transform safety & multi-touch HUD button taps (`scripts/ui/drag_joystick.gd:68, 136-141`)**
   - Previously `_is_over_blocked()` checked `ctrl.get_global_rect().has_point(screen_pos)` directly and `is_input_blocked()` allocated a fresh `get_tree().get_nodes_in_group("ui_modal")` array on every single input event.
   - Also, with Godot's default `emulate_mouse_from_touch = true`, a second finger tapping a HUD button (`UpgradeButton`, zoom `+`/`-`) while finger 0 was actively sending `InputEventScreenDrag` could have its emulated mouse moved back to finger 0 before lifting.
   - **Fix**:
     - Cached modal and blocked-control node arrays (zero per-event allocations at 120 fps).
     - Transform-invariant hit testing via `ctrl.get_global_transform_with_canvas().affine_inverse() * viewport_pos`.
     - Blocked-control checks run only on initial press (never during drag) and store per-index `_blocked_touches`, allowing finger 0 to drag freely across HUD controls while finger 1 taps HUD buttons reliably without stopping or stealing finger 0.

---

## 2. Summary of Changes

All modified scripts were backed up prior to editing in `D:\game\logs\backup_before_touch_zoom_scroll\`.

### Issue 1 — Pinch-to-Zoom & Camera Rig (`scripts/world/camera_rig.gd`, `scripts/ui/drag_joystick.gd`, `scripts/ui/hud.gd`)
- **`scripts/world/camera_rig.gd`**:
  - Added rig to group `"camera_rig"` and separated stage `_base_distance` (tweened on `stage_changed`) from zoom factor (`_target_zoom`, `_current_zoom`).
  - Clamped zoom to **`0.65x` – `1.60x`** of each stage's default camera distance with smooth exponential damping (`ZOOM_DAMPING = 12.0`, zero per-frame allocations) and increased `far = 140.0`.
  - Relaxed edge clamp inset smoothly when zoomed in (`_current_zoom < 1.0`) so the player stays framed near alley/kitchen edges.
  - Added public API: `set_zoom_factor()`, `scale_zoom_factor()`, `step_zoom_in()`, `step_zoom_out()`, `reset_zoom()`, `get_zoom_factor()`, `get_target_zoom_factor()`, `get_base_distance()`, `get_min_distance()`, `get_max_distance()`.
- **`scripts/ui/drag_joystick.gd`**:
  - Full per-index multi-touch tracking (`_touches`, `_touch_start_pos`, `_blocked_touches`).
  - Two non-UI fingers pinching zoom `CameraRig` proportionally (`prev_span / new_span`) while suspending joystick output (`get_vector() == Vector2.ZERO`) so the player never moves during a pinch.
  - After lifting one pinch finger while the other remains down, `_pinch_suspended_until_all_up` keeps movement at zero until all fingers lift (requiring a fresh touch to walk again, preventing any sudden jump).
  - Distinguishes a quick second-finger tap while already walking from an intentional pinch (`PINCH_FINGER_MOVE_MIN = 18 px`, `PINCH_SPAN_DELTA_MIN = 24 px`) so incidental taps never stop walking.
  - Added desktop mouse wheel zoom support (`MOUSE_BUTTON_WHEEL_UP` / `MOUSE_BUTTON_WHEEL_DOWN`).
- **`scripts/ui/hud.gd`**:
  - Added compact `+` / `-` zoom buttons (`ZoomControls/ZoomInBtn`, `ZoomControls/ZoomOutBtn`) below `StageTag` on the left edge (Latin Inter symbols, `focus_mode = FOCUS_NONE`, registered as blocked controls in `drag_joystick.gd` so they never interfere with walking elsewhere).
  - Registered all modal drawers and side/zoom buttons into `drag_joystick.gd`'s zero-allocation caches.

### Issue 2 — Touch Drops (`scripts/ui/drag_joystick.gd`)
- Removed `NOTIFICATION_WM_WINDOW_FOCUS_OUT` drag cancellation (kept `NOTIFICATION_APPLICATION_PAUSED`).
- Fixed `touch.canceled` handling so unrelated indices and anomalous pressed+canceled events never stop walking, with transient cancel recovery on continued `ScreenDrag`.
- Implemented floating base-follow when the finger moves outside `BASE_RADIUS`.
- Ensured multi-touch HUD button taps work cleanly while walking without dropping `_touch_index`.

### Issue 3 — Smooth Kinetic Scrolling in Branches, Upgrades & Daily Goals Drawers
- **Root cause of Branch Map scroll jitter**:
  1. `scripts/ui/branch_map_drawer.gd` previously called `_rebuild_branches()` (`_clear_children` + recreating all 10 cards and buttons) every `1.0s` in `_process()` and on every `Game.cash_changed` signal, destroying cards mid-drag and resetting/jittering scroll position.
  2. `ScrollContainer` in `branch_map_drawer.gd`, `upgrades_drawer.gd`, and `daily_goals_drawer.gd` had `scroll_deadzone = 0`, no kinetic inertia, and child `PanelContainer` / `Button` controls defaulted to `MOUSE_FILTER_STOP`, swallowing touch drags.
- **New `scripts/ui/smooth_scroll_container.gd` (`SmoothScrollContainer`)**:
  - Reusable vertical touch-friendly `ScrollContainer` with `DRAG_DEADZONE = 16 px`, smooth kinetic inertia (`DECEL_RATE = 5.5`), desktop mouse-drag & wheel support, emulated mouse de-duplication, and zero per-frame allocations.
  - Cancels pressed child `BaseButton` state without firing `pressed` once vertical drag exceeds deadzone, suppresses trailing emulated mouse-up, and exposes `should_ignore_button_press()` so dragging starting on an item button (`انتقال`, `جمع`, buy/claim buttons) scrolls cleanly while clean taps activate normally.
- **`scripts/ui/branch_map_drawer.gd`**:
  - Switched to `SmoothScrollContainer`, built the 10 stage rows once (`_build_branch_rows_once()`), and updated all badges/labels/buttons in-place (`_update_branch_rows_in_place()`), eliminating per-second and per-coin child destruction/rebuilds.
- **`scripts/ui/upgrades_drawer.gd` & `scripts/ui/daily_goals_drawer.gd`**:
  - Switched both drawers to `SmoothScrollContainer`, applied `MOUSE_FILTER_PASS` / `MOUSE_FILTER_IGNORE` to scroll item hierarchies, guarded all item buttons with `should_ignore_button_press()`, and preserved scroll position across same-tab upgrade refreshes.

---

## 3. Test Results

All tests were run after deleting `%APPDATA%\Godot\app_userdata\ملك الفول\save.json` using `D:\tools\godot\Godot_v4.8-stable_win64_console.exe`.

1. **Headless load**: `Godot --headless --path D:\game --quit`
   - Result: **PASS** (exit code 0, zero script/parse/runtime errors).
2. **Windowed touch / zoom / scroll suite** (`D:\game\logs\touchtest.gd`, `InputEventScreenTouch`/`InputEventScreenDrag` via `Input.parse_input_event` only):
   - Result: **18 / 18 PASS** (exit code 0, zero errors):
     - Continuous 3.4s drag (13.89 m walked, min 0.45s segment 1.89 m, `_active` never broken, tracked index stayed `0`).
     - Second finger press/lift elsewhere during drag: no stop.
     - Second finger tap on `UpgradeButton` during drag: upgrade level incremented `6 -> 7`, no stop.
     - Second finger tap on HUD `ZoomInBtn` during drag: target zoom `1.00 -> 0.85`, no stop.
     - `touch.canceled` events on other indices (`1`, `2`): no stop.
     - `NOTIFICATION_WM_WINDOW_FOCUS_OUT` during drag: no stop.
     - Two-finger pinch IN: clamped cleanly at `0.650x` (`distance = 15.60`, base `24.00`), player drift `0.0000 m`.
     - Two-finger pinch OUT: clamped cleanly at `1.600x` (`distance = 38.40`, base `24.00`), player drift `0.0000 m`.
     - Single finger lift + drag after pinch: drift `0.0000 m` (no jump); fresh touch after full lift resumed walking (`1.69 m`).
     - Branch map drag starting directly on `SwitchBtn_2` (`انتقال`): monotonic scroll to `300`, kinetic inertia coasted to `613`, stage remained `10` (button not activated).
     - Branch map scroll stability across `1.15 s` passive poll + cash tick: `613 -> 613` (zero reset/jitter).
     - Branch map clean tap on `SwitchBtn_6`: switched cleanly `10 -> 6`.
     - Upgrades drawer drag starting on helper buy button: scrolled to `510` with cash unchanged.
3. **Full-game end-to-end flow test** (`D:\game\logs\flowtest.gd`):
   - Result: **27 / 27 PASS** (exit code 0, zero errors) — full gameplay loop and all 10 stages verified intact.
4. **Visual screenshot verification**:
   - `D:\game\logs\touch_zoom_in.png`: player centered and well-framed at `0.65x`, compact `+`/`-` HUD buttons cleanly placed on left below stage tag.
   - `D:\game\logs\touch_zoom_out.png`: wide stage overview at `1.60x` with no clipping or HUD overlap.
   - `D:\game\logs\touch_branches_scrolled.png`: branch list smoothly scrolled to stages 6–10 with Latin digits and intact prestige panel.

---

## 4. Debug APK Export

- Command: `Godot --headless --path D:\game --export-debug Android D:\game\build\malik-el-foul-debug.apk`
- Status: **SUCCESS** (aligned, signed, and verified; not installed).
- Output file: `D:\game\build\malik-el-foul-debug.apk`
- Size: **29,505,561 bytes (28.14 MB)**
