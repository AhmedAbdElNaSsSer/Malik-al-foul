You are Worker C1 (`world_8_10`) for Phase C of the Godot 4.8 Android game "ملك الفول" in `D:\game`.
Read `D:\game\CONTRACT_full.md`, `D:\game\design\specs.md`, `D:\game\scripts\world\stage_layouts.gd`, and `D:\game\scripts\world\stage1_world.gd` first.

STRICT OWNERSHIP: You may ONLY edit/create files under:
- `D:\game\scripts\world\`
- `D:\game\scenes\world\`
Do NOT edit any other files. Do NOT run adb, npm, git push, or delete user files.

TASKS:
1. **CRITICAL VISUAL FIX — Indoor Floor Elevation (`y = 0.005`)**:
   - In `scripts/world/stage1_world.gd`, inspect EVERY indoor / terrace floor quad or box across Stages 3–10 (e.g. `_add_floor_overlay` or tiled hall floor meshes).
   - Ensure ALL floor tiles sit at `y = 0.005` (and NEVER above `y = 0.01`) so `UnlockPad` (`y = 0.045`) and station floor rings (`y = 0.028`) ALWAYS render cleanly on top without clipping in Stages 3–10!

2. **Bespoke Low-Poly Cairo Architecture for Stages 8, 9, and 10** (preserving Stages 1–7 intact!):
   - **Stage 8 (`فرع مصر الجديدة` — Heliopolis Branch)**:
     - Iconic Heliopolis architecture: cream/sandstone **arched colonnade portico** along the back facade (low-poly columns, pointed/rounded arch spandrels, decorative sandstone cornice), wide clean cream-and-terracotta geometric boulevard sidewalk tiles, 3 low-poly **palm trees** (`_add_palm_tree` with segmented curved trunk + radiating flat-shaded palm fronds), ornate warm brass streetlamps, red/cream/gold striped terrace awning, 3 dining tables with colorful stools, delivery bay markings, and sign `"فرع مصر الجديدة"`.
   - **Stage 9 (`فرع المعادي` — Maadi Branch)**:
     - Modern leafy Maadi café vibe: warm cedar & teal **wooden pergola** beams stretching over the front/dining terrace with climbing green foliage clusters, lush clay/wood planter boxes lining the terrace border, warm sand/sage geometric café floor tiles, modern wood-and-teal service counter fascia, a distinct **VIP Lounge corner** (warm gold trim arch / velvet-red stool accents near Table 1), potted palms & shrubs, delivery bay markings, and sign `"فرع المعادي"`.
   - **Stage 10 (`السلسلة على النيل` — Chain HQ on the Nile Corniche)**:
     - Grand Nile Corniche flagship!
     - Along the back backdrop (`z <= -7.8`), build a classic Cairo **Nile Corniche cream stone balustrade parapet wall** (`_add_corniche_balustrade`) overlooking a wide, calm low-poly **Nile River water plane** (rich Nile blue `#2E668A` with subtle sunlit shimmer strips `#4F8EB2`, extending behind the parapet) plus 2 iconic low-poly **Felucca sailboats** (`_add_felucca` with wooden hull + tall white triangular lateen sail) gliding gently on the Nile!
     - Tall Nile Corniche palm trees, twin-globe Cairo Corniche lampposts (matte warm bulbs, NO real-time lights), grand brass-and-teal flagship counter with golden crown accent, luxury tiled corniche promenade floor, 3 dining tables, delivery bay markings, and flagship sign `"السلسلة على النيل"` / `"ملك الفول"`.

3. **Decor Sets Visual Polish Across All 10 Stages**:
   - Ensure all 4 decor sets (`lights`, `plants`, `banners`, `lanterns`) visibly enhance every stage `1..10` when `Game.is_decor_unlocked(stage_num, decor_id)` is true (using the existing batched `matte`/`metal` builders so ZERO extra draw calls!).

4. **Performance & Art Compliance**:
   - Static geometry remains batched into strictly 3 `ArrayMesh` nodes (`WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`) + animated ceiling fans (Stages 5–6 only) + procedural textures + `Label3D` signs.
   - Strictly ONE `DirectionalLight3D` (`SunLight`), ZERO extra real-time lights/shadows, NO bloom, NO camera shake.
   - Verify all 10 stages build with zero collider overlap and zero parse/runtime errors.

5. Verify zero parse errors with:
   `& "D:\tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path D:\game --quit`

6. Write concise status report to `D:\game\status\C1_world_8_10.md`.
