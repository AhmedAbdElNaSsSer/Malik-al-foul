---
name: add-ui-screen
description: Adds a new UI screen, drawer, modal, or HUD element to Malik al-foul using the existing UIStyle, modal registration and joystick blocking. Use when asked to add or change a screen, menu, popup, drawer, or HUD widget.
---

# Add a UI Screen

Read: `docs/ui.md`, `docs/input-and-joystick.md`.

Files:
- `scripts/ui/hud.gd` (creates side buttons, drawers and overlays in code), `scenes/ui/hud.tscn`
- `scripts/ui/ui_style.gd` (`UIStyle` palette and StyleBox helpers)
- Existing examples: `pause_sheet.gd` (overlay on `MenuOverlayLayer`), `credits_overlay.gd`, `offline_modal.gd`, `daily_goals_drawer.gd` (drawer), `smooth_scroll_container.gd`

## Steps

1. Create `scripts/ui/<name>.gd` extending `Control`, following the closest existing example. Build nodes in code with `UIStyle` helpers, as the existing drawers do.
2. Overlays that must work while the tree is paused: `process_mode = Node.PROCESS_MODE_ALWAYS`, added to the HUD `MenuOverlayLayer`.
3. Drawers: add to the HUD `ModalsLayer` and call `register_modal_drawer()`; add a side button with `add_side_menu_button(id, label_ar, callback, bg, fg)` if it needs one.
4. If the screen covers gameplay, register it with the joystick (`register_modal`) or block input while open, so movement stops.
5. Refresh on `Game` signals rather than every frame; throttle periodic refresh to about 0.12 s.
6. Text: Egyptian Arabic labels exactly as specified; numbers via `Game.format_number()` (Latin digits only).
7. Handle Android back (`NOTIFICATION_WM_GO_BACK_REQUEST`) consistently with existing overlays.
8. Run `menu_test`, `touchtest`, `flowtest`; capture a screenshot and check it (see `run-tests`).
