---
name: add-upgrades-panel-tab
description: Adds or edits a tab in the Upgrades drawer (scripts/ui/upgrades_drawer.gd) for non-ground upgrade clusters in Malik al-foul. Use when adding a new non-ground upgrade cluster or changing how entries are grouped, sorted, or rendered in the Upgrades panel.
---

# Add or Edit an Upgrades Panel Tab

Read: `docs/ui.md`, `docs/stations-pads-and-gating.md`.

Files:
- `scripts/ui/upgrades_drawer.gd` (`TAB_DEFS`, `_collect_sorted_entries_for_tab`, `_create_row`, `_refresh_row_states`)
- `scripts/core/upgrade_entry.gd` (shared per-entry logic used by both ground pads and the Upgrades panel)
- `data/economy.json` (`ground_pad_clusters`, `upgrade_pads`)

## Steps

1. Ensure the cluster id is NOT in `ground_pad_clusters` in `data/economy.json`; `upgrades_drawer.gd` filters out any cluster returned by `Game.get_ground_pad_clusters()`.
2. Add or update the entry in `TAB_DEFS` in `scripts/ui/upgrades_drawer.gd` with `id`, Egyptian-Arabic `label`, and `clusters` array.
3. Keep row building lazy per active tab, sort available/affordable first and locked/maxed last, hide `is_minor` entries above `Game.get_player_level()`, and preserve the `ROW_CAP_STEP` (60) + «عرض المزيد» cap.
4. Format all numbers with `Game.format_number()` (Latin digits only) and reuse `UpgradeEntry` (`scripts/core/upgrade_entry.gd`) for gating, cost, display info, and purchase execution.
5. Verify headless with `godot --headless --path . --quit`, `upgrade_audit.gd`, `feature_audit.gd`, `flowtest.gd`, and `touchtest.gd`.
