You are Worker A1 (`world`) for Phase A of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design\specs.md`, `D:\game\scripts\world\stage1_world.gd`, `D:\game\scripts\world\lowpoly_builder.gd`, `D:\game\scripts\world\camera_rig.gd`, and `D:\game\scenes\world\stage1_world.tscn` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\world\`
- `D:\game\scenes\world\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Create `D:\game\scripts\world\stage_layouts.gd` (`class_name StageLayouts`, extends `RefCounted`) with static `get_layout(stage_num: int) -> Dictionary` returning exact, collision-free coordinates for ALL 10 stages (`1..10`).
   Every stage layout dict MUST include:
   - `"stage": int`
   - `"camera_distance": float` (24.0 for 1, 24.5 for 2, 25.5 for 3, 26.5 for 4, 27.5 for 5, 28.5 for 6-7, 29.0 for 8-9, 29.5 for 10)
   - `"bounds_min_xz": Vector2` and `"bounds_max_xz": Vector2` (walkable bounds inside walls; Stage 1: `(-6.5, -7.2)` to `(6.6, 6.2)`, expanding slightly in stages 3-10 e.g. up to `(-8.5, -7.8)` to `(8.8, 7.2)`)
   - `"player_spawn": Vector3` (Stage 1: `Vector3(-0.3, 0.0, -1.6)`)
   - `"bakery_pos": Vector3` (Stage 1: `Vector3(-5.2, 0.12, -5.5)`)
   - `"cart_pos": Vector3` (Stage 1: `Vector3(-1.6, 0.12, -5.6)`)
   - `"taameya_pos": Vector3` (Stage 1: `Vector3(1.85, 0.12, -5.2)` — shifted +0.25m right from old 1.60 so counter serve has generous separation!)
   - `"trash_pos": Vector3` (Stage 1: `Vector3(-5.4, 0.0, -1.0)`)
   - `"counter_slots": Array[Vector3]` (Stage 1: `[Vector3(0.40, 0.0, -4.25), Vector3(0.60, 0.0, -2.95), Vector3(0.80, 0.0, -1.75)]`)
   - `"counter_serve_spot": Vector3` (Stage 1: `Vector3(0.45, 0.0, -3.55)`)
   - `"tables": Array` of Dictionaries `{ "center": Vector3, "color": Color, "stools": Array[Vector3], "stool_colors": Array[Color], "cash_spots": Array[Vector3] }`:
     - Stage 1-3: 1 table at `(4.4, 0.0, -4.2)` with 3 stools `[(3.8, 0, -3.7), (5.1, 0, -3.8), (4.5, 0, -5.0)]`, cash spots `[(4.18, 0.78, -3.96), (4.58, 0.78, -4.02), (4.35, 0.78, -4.42)]`.
     - Stage 4-5: 2 tables (6 stools total), e.g. `(4.6, 0, -4.4)` and `(5.2, 0, -0.8)` with 3 stools each, plenty of walking room between them!
     - Stage 6-10: 3 tables (9 stools total), spaced cleanly on the right/front-right dining zone.
   - `"extra_stations": Dictionary` mapping `"potato"`, `"egg"`, `"pickles"`, `"platter"`, `"delivery"` -> `{ "pos": Vector3, "standing": Vector3 }` placed in clean open lanes (`>= 2.2m` apart from every other station and never blocking pads or tables! e.g. `potato` at `(-6.2, 0.12, -2.8)` standing `(-4.8, 0, -2.8)`, `egg` at `(-6.2, 0.12, 1.4)` standing `(-4.8, 0, 1.4)`, `pickles` at `(3.6, 0.12, -5.6)` standing `(3.6, 0, -4.3)` in stage 5+ where table 1 shifts to `(5.8, 0, -4.4)`, `platter` at `(-6.2, 0.12, 3.8)` standing `(-4.8, 0, 3.8)`, `delivery` at `(6.6, 0.0, 2.2)` standing `(5.6, 0, 2.2)`). Verify NO collider overlaps any standing spot!
   - `"pad_positions": Array[Vector3]` — 4 well-separated positions in open walkable floor (`z` around `1.2..3.6`, never colliding with tables or stations). For Stage 1: `[Vector3(-3.3, 0, 1.2), Vector3(-0.4, 0, 2.2), Vector3(2.5, 0, 1.2), Vector3(-0.4, 0, 4.2)]` (keeps exact first 3 pad positions from `flowtest.gd` + 4th final transform pad cleanly below!).
   - `"street_entry": Vector3` and `"street_exit": Vector3`
   - `"sign_cart": String`, `"sign_street": String`, `"sign_sub": String` (Arabic titles matching each stage).

2. Upgrade `D:\game\scripts\world\stage1_world.gd` into a full multi-stage builder while keeping Stage 1 visually matching `design/02-gameplay-stage1.png`!
   - Connect to `Game.stage_changed`, `Game.decor_unlocked`, and `Game.station_upgraded` in `_ready()` (using safe `get_node_or_null("/root/Game")` and `has_signal` checks so `@tool` editor mode never crashes).
   - Implement `build_stage(stage_num: int, animate_transform: bool = false) -> void`:
     - Rebuilds `GeneratedArt` using `LowPolyBuilder` batched into ONLY 3 meshes (`WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`) sharing `mat_matte`, `mat_metal`, `mat_glass` + procedural textures + `Label3D` signs.
     - Dynamically updates `WorldCollision` static colliders to match `StageLayouts.get_layout(stage_num)` (outer walls, cart collider, bakery collider, pan stand collider at `taameya_pos`, and table colliders for all tables in the stage). Never leave stale colliders from a previous stage!
     - Build rich, distinct, authentic low-poly Cairo architecture for **Stages 1, 2, 3, and 4** (and clean themed base layouts for Stages 5-10 that Phase B/C will enrich further):
       - Stage 1 (`عربية الفول`): Keep exact alley, buildings, ful cart, pan stand (at `taameya_pos`), plastic table + 3 stools, plant, string lights.
       - Stage 2 (`الكشك`): Wooden painted kiosk booth behind the cart with pitched corrugated/striped awning, warm teal & wood paneling, lantern posts, hanging garlic/pepper garlands, updated kiosk sign `"الكشك"`.
       - Stage 3 (`المحل الصغير`): Indoor-outdoor tiled shopfront (checkerboard cream/green/red floor tiles in the shop zone, tiled back & side walls with glass display window, steel indoor counter, illuminated-look warm painted sign `"المحل الصغير"`).
       - Stage 4 (`محل الحي`): Full neighbourhood shopfront with extended red/cream storefront canopy, sidewalk dining terrace with 2 tables (6 colorful stools), potted plants, street lamp posts, neighbourhood sign `"محل الحي"`.
       - Stages 5-10: Distinct floor tile patterns, wall palette & roof lines, all tables/stools from `StageLayouts`, stage-specific signage (Phase B & C will add bespoke upper mezzanine, ceiling fans, arches, palms, and Nile waterfront).
     - Render unlocked Decor props for the current stage if `Game.is_decor_unlocked(stage_num, decor_id)` (e.g., `"lights"`, `"plants"`, `"banners"`, `"lanterns"`).
     - **Smooth Transformation Effect** (`animate_transform == true`):
       - Spawn/reuse a translucent golden vertical light-sweep quad (`SweepQuad`, unshaded warm gold alpha `0.38`) that smoothly tweens across `x = -10 -> +10` in `0.85s` and hides.
       - Gently pulse `SunLight.light_energy` `1.45 -> 1.85 -> 1.45` over `0.85s`.
       - Scale-bounce `GeneratedArt` from `Vector3(1.0, 0.08, 1.0)` -> `Vector3.ONE` over `0.55s` with `TRANS_BACK` + `EASE_OUT`.
       - Strictly NO camera shake, NO extra lights, NO bloom!

3. Update `D:\game\scripts\world\camera_rig.gd`:
   - Connect to `Game.stage_changed` and smoothly tween `distance`, `clamp_min_xz`, `clamp_max_xz` to match `StageLayouts.get_layout(stage_num)` over `0.8s`.
   - Add `pan_briefly_to(world_pos: Vector3, hold_sec: float = 0.7)` that smoothly shifts focus toward a newly unlocked pad/transform and returns smoothly to player (zero camera shake).

4. Keep `D:\game\scenes\world\stage1_world.tscn` valid with strictly ONE `DirectionalLight3D` (`SunLight`). Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\A1_world.md`.
