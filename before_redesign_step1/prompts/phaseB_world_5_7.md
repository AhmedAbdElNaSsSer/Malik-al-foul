You are Worker B1 (`world_5_7`) for Phase B of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design\specs.md`, `D:\game\scripts\world\stage_layouts.gd`, and `D:\game\scripts\world\stage1_world.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\world\`
- `D:\game\scenes\world\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. Enrich `D:\game\scripts\world\stage1_world.gd` with bespoke, authentic low-poly flat-shaded Cairo architecture for **Stages 5, 6, and 7** (preserving Stages 1–4 intact!):
   - **Stage 5 (`المطعم الشعبي` — Popular Restaurant)**:
     - Full indoor restaurant hall with warm cream/green/terracotta patterned tile floor, high tiled wainscot walls, warm timber ceiling beams, glowing-look painted restaurant tin sign (`"المطعم الشعبي"` / `"فول وطعمية ومخلل"`), decorative menu boards, pickle-shelf backdrop, and 2 animated low-poly **ceiling fans** (simple separate child `MeshInstance3D` nodes rotated smoothly in `_process(delta)` with ZERO per-frame allocations, sharing `_mat_metal`!).
   - **Stage 6 (`المطعم الكبير` — Big Restaurant, 2 Floors)**:
     - Spacious flagship indoor restaurant hall matching the feel of `design/specs.md` §1 (`03-gameplay-restaurant.png` description): warm patterned floor tiles, **2nd-floor mezzanine balcony** along the back wall with low-poly wooden/brass balustrade railing, staircase hints on the far left/right corners, hanging vintage pendant lamps (matte warm spheres, NO real-time lights!), 3 family dining tables with colorful stools from `StageLayouts`, painted delivery parking bay lines near the right-front delivery point, and grand sign `"المطعم الكبير"`.
   - **Stage 7 (`فرع وسط البلد` — Downtown Cairo Branch)**:
     - Classic Khedivial Downtown Cairo street architecture: tall warm ochre & cream stone-cornice facades, arched tall shuttered windows, wrought-iron balcony railings, vintage streetlamps, classic teal-and-cream café storefront awning, tiled terrace floor, and sign `"فرع وسط البلد"`.

2. Add **Visible Station Visual Tier Upgrades** (per `plan.md` §2.2: every 3rd level changes station look visually):
   - In `stage1_world.gd`, query `Game.get_station_visual_tier("assembly")` (0, 1, 2+) and `Game.get_station_visual_tier("taameya")` when building the stage:
     - Tier 0: standard cart / pan stand.
     - Tier 1 (Lv 3+): adds brass corner trim, extra copper pot / sesame bowl garnish, and decorative canopy fringe.
     - Tier 2+ (Lv 6+): adds ornate gold-trim counter fascia, double copper pots / upgraded steel fryer hood!
   - Remember `Game.station_upgraded` is already connected in `_ready()` so visual tiers refresh cleanly when upgraded (avoid rebuilding on every level unless tier actually changed!).

3. Performance & Art Rules:
   - Keep static stage geometry batched into strictly 3 `ArrayMesh`es (`WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`) + animated ceiling fans (only active in Stages 5-6) + procedural textures + `Label3D` signs.
   - Strictly ONE `DirectionalLight3D` (`SunLight`), ZERO extra real-time lights or shadows per stage, NO bloom/glow, NO camera shake.
   - Keep all colliders cleanly matching `StageLayouts` with zero overlap on any station standing spot, counter slot, stool, or pad.

4. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

5. Write concise status report to `D:\game\status\B1_world_5_7.md`.
