# Input and Joystick

## Joystick (`scripts/ui/drag_joystick.gd`)

Floating virtual joystick: base radius 100 px, knob radius 44 px, deadzone 0.08. It is the `Joystick` node in `hud.tscn` (group `joystick`). `player.gd` reads `get_vector()` in `_read_move_input()` and converts it to a camera-relative direction; keyboard WASD/arrows are a fallback.

Touch handling contract implemented in `_handle_screen_touch` / `_handle_screen_drag`:

- One touch index (`_touch_index`) is tracked from press until that same finger lifts. The tracked finger keeps controlling movement anywhere on screen, including outside the base radius (the base follows).
- Other fingers are ignored while walking. Releases or cancels of other indices never stop movement.
- Touches that start on a registered blocked control (`register_blocked_control`, e.g. HUD buttons) are stored in `_blocked_touches` and never start the joystick; while walking, a second finger can press such buttons (multi-touch `button_down` / `pressed` forwarding).
- Pinch zoom starts only with two non-joystick fingers, or when the joystick finger is still inside the deadzone. A walking finger is never turned into a pinch. After a pinch ends, a remaining finger resumes walking from its current position.
- If the OS sends a canceled release (`canceled = true`) for the tracked finger, the joystick keeps the last vector for `CANCEL_GRACE_MSEC` (1500 ms) and resumes if touches/drags return; otherwise it stops.
- Only `NOTIFICATION_APPLICATION_PAUSED` resets touch state (not focus-out).
- When a registered modal (`register_modal`: main menu, pause sheet, credits) is visible, or `set_input_blocked(true)` was called, all touch state is reset.
- Real mouse events never interrupt an active touch drag; emulated mouse events are ignored.
- A fixed 40-entry debug ring (`dump_debug_ring()`) records touch transitions.

## Zoom

Pinch in the joystick script scales the camera rig zoom (`scale_zoom_factor`); mouse wheel and HUD zoom buttons call `step_zoom_in` / `step_zoom_out`.

## Scrolling

`smooth_scroll_container.gd` provides kinetic scrolling with a drag deadzone (16 px) and blocks accidental button clicks after drags.
