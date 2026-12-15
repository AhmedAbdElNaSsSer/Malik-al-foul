# 008 — Next Plan After the Step 2 Review

## Review outcome

- The Stage 1 visual direction delivered in redesign step 2 (`2ea1cb8`, documented in [007-redesign-step2-stage1-world.md](007-redesign-step2-stage1-world.md)) was **rejected**: it does not match the intended design.
- The next round is a **full redesign of the whole game**, matching the reference screenshots in `design_ref/` (including `design_ref/redesign_boards/`) and the redesign spec `design_ref/redesign_spec.md`.
- Target look: a warm, dense, cozy cartoon-3D restaurant; one plot that visibly evolves by tier; no bare floor anywhere.

## Planned changes

### Change 1: Ground upgrade pads limited to core upgrades
- Keep only 2-3 core upgrades as ground upgrade pads.
- Move all other upgrades into the Upgrades panel.
- The Upgrades panel shows what is required to pass / unlock the next stage.
- Affected areas: `scripts/pads/pad_manager.gd`, `scripts/pads/unlock_pad.gd`, the upgrades UI, `docs/stations-pads-and-gating.md`, and the suites that check pad and upgrade purchases.

### Change 2: Auto-pause when the app loses focus or goes to the background
- When the app loses focus or goes to the background (incoming phone call, Home button, notification shade), pause the game and save.
- Resume cleanly when the app returns.
- Implementation uses Godot's `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_APPLICATION_FOCUS_OUT` (and the matching resume / focus-in notifications), pausing the scene tree (`get_tree().paused`) while keeping the pause handling node processing, and calling the existing save path.
- Affected areas: the main scene script, `docs/save-system.md`, `docs/ui.md`.

### Change 3: Full redesign of the whole game
- Replace the step 2 Stage 1 look with the full redesign described above, across the world, stages and UI, following the reference screenshots and the redesign spec.

## Status

- Development is paused.
- Work resumes from `main` on GitHub.
