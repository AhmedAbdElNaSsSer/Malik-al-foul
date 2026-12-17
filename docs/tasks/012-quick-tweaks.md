# 012 — Quick Tweaks on the Base Game

Small tweaks Ahmed asks for on the base game (`main` after [011](011-rollback-to-base-a8f6066.md)). Each tweak is appended here. Code by Gemini (`gemini-4-neon-high` via `agy`), reviewed by the coordinator, headless load check, then shown in a visible game window on Ahmed's PC.

## Tweak 1 — Pad name inside the price pill (17 Dec 2026)

- Request: the price pill on ground pads was wider than the tile and the name sat on the tile's bottom edge. The name and the price must sit together inside the one grey pill, fully inside the tile.
- Change (`scenes/pads/unlock_pad.tscn`, `scripts/pads/unlock_pad.gd`):
  - `ChipRoot` is a `VBoxContainer`; `CostChip` (the pill whose style switches affordable / poor) holds a `VBox` with the price row (coin + price, Inter 22) on top and `PadLabel` (Cairo 18, centered, max 2 lines, ellipsis) under it.
  - Smaller pill (radius 20, border 3, coin 28 px).
  - Each frame the tile's four edge midpoints are projected to the screen and `ChipRoot` is scaled uniformly (0.35-1.0) so the pill fits within 80% of the projected tile, centered on it.
  - Name colour follows the price colour (ink / grey ink).
- Check: `godot --headless --path . --quit` exit 0.
