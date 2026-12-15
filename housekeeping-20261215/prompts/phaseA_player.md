You are Worker A3 (`player`) for Phase A of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\scripts\player\player.gd`, and `D:\game\scenes\player\player.tscn` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\player\`
- `D:\game\scenes\player\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Extend `D:\game\scripts\player\player.gd` (and `player.tscn` if needed, or create extra `MultiMeshInstance3D` nodes procedurally under `StackAnchor` so `player.tscn` stays clean!) to support ALL 7 item kinds in the mixed back stack:
   - `"bread"` (existing baladi bread loaf)
   - `"taameya"` (existing golden-green patties)
   - `"sandwich"` (existing ful/taameya sandwich)
   - `"potato"` (low-poly flat-shaded golden fries paper cone / crispy potato portion, height `0.16`)
   - `"egg"` (low-poly flat-shaded small tin plate with sunny-side egg / omelette, height `0.13`)
   - `"pickles"` (low-poly flat-shaded green/red Egyptian torshi pickle cup, height `0.14`)
   - `"platter"` (low-poly flat-shaded wide copper/wood family platter with ful bowl + taameya + bread, height `0.21`)
   All new item meshes MUST use the exact same flat-shaded vertex-colored `_append_mesh_flat` + `_shared_material` pipeline, each in its own pooled `MultiMeshInstance3D` (initial pool 24, auto-grows cleanly if needed), zero per-frame allocations in `_physics_process`, and animated by the existing damped-spring sway!
   Use a `Dictionary` (`_kind_counts`) or indexed counters so `get_stack_count(kind)` / `add_to_stack(kind, n)` / `remove_from_stack(kind, n)` / `clear_stack()` / `get_carry_kind()` work cleanly for all 7 kinds while keeping Stage 1 (`bread`, `taameya`, `sandwich`) 100% identical!

2. Add visible Player Tool Tier prop (from `plan.md` §2.3):
   - Attach a lightweight baked flat-shaded tool mesh node to `_arm_r` (or hip/hand socket) sharing `_shared_material`.
   - Reads `Game.upgrade_level("tool_power")` (or `tool_power` stat) and updates visual tier on `_ready()` and `_on_upgrade_changed`:
     - Level 1-3: subtle wooden scoop/ladle
     - Level 4-6: brass ladle/serving spoon
     - Level 7-9: wide copper tray
     - Level 10+: gilded master tray
   - Keep it small and unobtrusive so the player silhouette matches `04-characters.png`!

3. Add `reset_for_stage(spawn_pos: Vector3, clear_items: bool = false) -> void`:
   - Smoothly places player at `spawn_pos` (`y = 0`), zeroes `velocity`, resets `_sway_rot` / `_sway_vel`, and if `clear_items` is true calls `clear_stack()`.
   - Also connect to `Game.stage_changed` (if signal exists) to clamp/keep player inside the new stage or place safely at `StageLayouts.get_layout(stage_num)["player_spawn"]` if `StageLayouts` is loaded and player is outside new bounds.

4. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\A3_player.md`.
