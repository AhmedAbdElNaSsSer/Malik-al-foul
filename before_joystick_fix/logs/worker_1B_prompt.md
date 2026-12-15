You are Worker 1B for the Godot 4.8 Android idle game "ملك الفول" in D:\game.

STRICT FILE OWNERSHIP — ONLY MODIFY THESE FILES:
- D:\game\scripts\pads\unlock_pad.gd
- D:\game\scripts\pads\pad_manager.gd
- D:\game\scripts\world\stage_layouts.gd
- D:\game\scripts\world\stage1_world.gd
- D:\game\scenes\world\stage1_world.tscn
- D:\game\assets\materials\mat_matte.tres
- D:\game\assets\materials\mat_metal.tres
- D:\game\assets\materials\mat_glass.tres

DO NOT modify any other files! Do NOT run adb, npm, or git commit/push.

RULES:
- Latin (English) digits ONLY in all UI/Label3D text, even Arabic text. Never use "جنيه".
- Match and enrich the warm Egyptian low-poly flat-shaded art style (avoid generic/AI look).
- Target 120 fps, never below 60: strictly ONE DirectionalLight3D, batch static world geometry into 3 ArrayMeshes (WorldMatteMesh, WorldMetalMesh, WorldGlassMesh) plus toggleable Decor/Tier overlay meshes, zero per-frame allocations in _process/_physics_process.
- Keep ALL existing walk paths, station standing spots, pads, customer entry/exit lanes, AND a NEW clear walkable lane BEHIND the cart (`cart_pos + Vector3(0, 0, -1.20)`) completely unobstructed!

SHARED INTERFACE CONTRACT (being implemented in parallel by Worker 1A):
- `Game` has `BigNumber` support: `Game.cash_bn`, `Game.pad_cost_bn(id)`, `Game.get_pad_paid_bn(id)`, `Game.set_pad_paid(id, paid)`, `Game.try_spend(amount)` (accepts int or BigNumber), `Game.format_number(val)` (accepts int/float/BigNumber), `Game.is_pad_soft_gate_met(id)`, `Game.get_pad_requirement_text(id)`, `Game.get_max_stage_count()` (16). Use `has_method` checks as safe fallbacks if needed, e.g., `if Game.has_method("pad_cost_bn")`.

DETAILED TASKS:

1. D:\game\scripts\pads\unlock_pad.gd (CTO Performance + BigNumber + Pad Requires):
   - **Batched payment every 0.1 s**: Do NOT call `Game.try_spend()` every physics frame! Add `const PAY_BATCH_INTERVAL := 0.10` and `var _pay_batch_timer := 0.0`. Accumulate `_pay_batch_timer += delta` while the player is standing on an affordable unlocked-gate pad; only spend a batch when `_pay_batch_timer >= PAY_BATCH_INTERVAL` (or immediately on first entry after `_pay_batch_timer` reaches `0.10`s), spending `ceil(total_cost * (batch_dt / pay_duration))` clamped to remaining & cash! Also add `var _spend_call_count: int = 0` and `func get_spend_call_count() -> int` for audit testing.
   - **Throttled UI refresh on `cash_changed`**: Do NOT run `_update_visuals()` synchronously on every single `cash_changed` emission! Instead mark `_visuals_dirty = true` and flush at most every `0.12` s (~8 Hz) in `_process(delta)` (still update immediately on `reconfigure`, `_complete`, `_on_pad_completed`, `_on_progression_changed`, and after a batch payment).
   - **BigNumber compatibility**: Support both `BigNumber` (via `Game.pad_cost_bn`, `Game.get_pad_paid_bn`, `Game.cash_bn`, `Game.try_spend_bn`) and fallback `int` so pads costing millions/trillions work without overflow!
   - **Pad `requires` display**: Expose `func is_soft_gate_met() -> bool: return Game.is_pad_soft_gate_met(pad_id)`. When gate is not met, show poor/grey chip style and clearly show `Game.get_pad_requirement_text(pad_id)` on `_pad_label`, and block payment.

2. D:\game\scripts\pads\pad_manager.gd:
   - Support stages 1..16 cleanly via `StageLayouts.get_layout(stage_num)` and `Game.get_stage_pads(stage_num)`.

3. D:\game\scripts\world\stage_layouts.gd:
   - Extend `get_layout(stage_num: int)` to support ALL **16 stages** (`clampi(stage_num, 1, 16)`):
     - Stages 1..10: preserve ALL approved coordinates (`bakery_pos`, `cart_pos`, `taameya_pos`, `tables`, `extra_stations`, `pad_positions`, `player_spawn`, `trash_pos`).
     - Stages 11..16 (derived from rich spacious layouts with distinct signs & city metadata):
       - Stage 11: `"فرع المنيا - الكورنيش"` (sub: `"أصالة الصعيد على النيل"`)
       - Stage 12: `"مطعم المنيا الكبير"` (sub: `"فول صعيدي وطعمية سخنة"`)
       - Stage 13: `"فرع الزمالك - القاهرة"` (sub: `"فطار القاهرة الفاخر"`)
       - Stage 14: `"قصر الفول - القاهرة الجديدة"` (sub: `"القائمة الذهبية"`)
       - Stage 15: `"فرع محطة الرمل - الإسكندرية"` (sub: `"نسيم البحر وفول إسكندراني"`)
       - Stage 16: `"إمبراطورية البحر - الإسكندرية"` (sub: `"إمبراطورية ملك الفول"`)
   - Add `"cook_spot": cart_pos + Vector3(0.0, -0.12, -1.20)` (i.e. `Vector3(-1.6, 0.0, -6.80)`) to EVERY stage layout dictionary! Make sure `bounds_min_xz.y <= -7.6` on ALL stages (1..16) so the player and Cook helper can walk behind the cart smoothly without colliding with the back wall!
   - Add `"waiting_area_center": Vector3(0.70, 0.0, -2.65)` and expand `counter_slots` to 4 clean waiting slots (`(0.40, 0, -4.25)`, `(0.58, 0, -3.10)`, `(0.76, 0, -1.95)`, `(0.94, 0, -0.80)`) so waiting customers visibly queue inside the Customer Waiting Area!
   - Push `street_exit` slightly further out along the street (`Vector3(9.8, 0.0, 3.8)` for stages 1-3, `Vector3(11.0, 0.0, 4.4)` for stages 4-5, `Vector3(12.2, 0.0, 5.2)` for stages 6-16) so exiting customers and delivery riders walk smoothly off-screen before despawning!

4. D:\game\scripts\world\stage1_world.gd:
   - **CTO PERFORMANCE FIX — NO FULL REBUILD ON DECOR OR VISUAL-TIER CHANGES**:
     - Add `var _build_stage_count: int = 0` and `func get_build_stage_count() -> int: return _build_stage_count`. Increment `_build_stage_count += 1` inside `build_stage()`.
     - Build ALL 4 decor sets (`lights`, `plants`, `banners`, `lanterns`) during `build_stage()` into 4 separate lightweight child `Node3D`s under `GeneratedArt`: `Decor_lights`, `Decor_plants`, `Decor_banners`, `Decor_lanterns` (each with its own batched matte/metal MeshInstance3D). Set each node's `.visible = Game.is_decor_unlocked(s, decor_id)`!
     - In `_on_decor_unlocked(stage_num, decor_id)`: DO NOT call `build_stage()`! Simply call `_refresh_decor_visibility()` which toggles `.visible` on `Decor_<id>`!
     - Similarly, for station visual tiers (`assembly` and `taameya`), build tier-specific upgrade accent overlays into toggleable child nodes (`CartTier_1`, `CartTier_2`, `PanTier_1`, `PanTier_2`) under `GeneratedArt` (while base tier 0 stays in the main static mesh), and in `_on_station_upgraded(...)` DO NOT call `build_stage()`! Simply call `_refresh_station_tier_visibility()` to toggle the tier nodes!
   - **FEATURE #3 SUPPORT — CLEAR BEHIND-CART COOK LANE**:
     - Ensure `BackWallCollider` is at `z <= -8.1` (front face `z <= -7.6`) on ALL stages so `cook_spot` at `z = -6.80` has full clearance behind `CartCollider` (back edge `z = -6.28`).
     - In Stage 2 (`_build_stage_2`), push `kiosk_center.z` back to `-7.15` (back wall at `z = -7.65`) and leave open side gaps at `x = -4.0` and `x = +0.5` so the player and Cook helper can walk behind the cart without passing through any solid wall!
   - **FEATURE #2 SUPPORT — CUSTOMER WAITING AREA VISUALS**:
     - In every stage, build a warm, clean **Customer Waiting Area** around `layout["waiting_area_center"]` (counter queue area): a subtle flat woven/tiled floor runner mat (`y = 0.007`, never covering floor rings), two slim brass/teal rope stanchion posts on the outer right edge of the queue (keeping player's left-side `counter_serve_spot` at `(0.45, 0, -3.55)` and table walk path 100% open!), and a small tasteful overhead/post sign `"منطقة الانتظار"`!
   - **FEATURE #4 — REDESIGN SCENE SO THERE ARE NO EMPTY SPACES**:
     - Add rich, authentic warm Egyptian low-poly environmental dressing across ALL stages (batched into `WorldMatteMesh` / `WorldMetalMesh` / `WorldGlassMesh` so ZERO extra draw calls!):
       - Add a helper `_add_dense_street_dressing(root, matte, metal, glass, layout, s)` called for every stage:
         - Stacked wooden produce crates (red tomatoes, golden lemons, onions, herbs) & burlap fava-bean sacks (`شوال فول`) neatly placed against outer walls and corners.
         - Traditional Egyptian clay water jars (`زير` / `قلة`) on wooden stands, copper tea samovar/kettle corner, stacked vintage crate racks, painted Egyptian curb stripes, warm street benches along outer foreground/right edges (`z > bmax.y + 0.55` and `x > bmax.x + 0.75`), neighborhood market side stalls & colorful striped umbrellas outside the playable boundary so even zoomed out at `1.6x` there are NO empty grey asphalt voids!
         - Extra potted palms, olive tubs, bougainvillea planters in non-walkable wall corners and foreground flanks.
         - Richer upper building details: wooden mashrabiya bay windows, clotheslines/awnings, rooftop water tanks/parapets, brass wall lanterns, painted street corner bollards.
       - DOUBLE-CHECK every prop position so ZERO props overlap:
         - `bakery_pos` (-5.2, -5.5) & standing spot (-5.15, -3.85)
         - `cart_pos` (-1.6, -5.6), front spots (z = -3.85), AND behind-cart `cook_spot` (-1.6, -6.80) + approach aisles at x=-3.6 and x=+0.4
         - `taameya_pos` (1.85, -5.2) & standing spot (2.0, -3.85)
         - `trash_pos` (-5.4, -1.0 / -0.7)
         - `counter_slots` & `counter_serve_spot` (0.45, -3.55)
         - `tables` & `stools`
         - `extra_stations` (potato x=-6.2 z=-2.8, egg x=-6.2 z=1.4, pickles x=3.6 z=-5.6, platter x=-6.2 z=3.8, delivery x=6.6 z=2.2) + their standing spots
         - `pad_positions`
         - `street_entry` / `street_exit` lanes
   - **STAGES 11–16 WORLD BUILDERS**:
     - Add `_build_stage_11_to_16(root, matte, metal, glass, layout, s)`:
       - Stages 11–12 (Minya): Upper Egypt warm sandstone colonnade, palm grove & Nile riverfront embankment, traditional Nubian/Saidi geometric terracotta & ochre dado, Minya corniche lampposts.
       - Stages 13–14 (Cairo — Zamalek / New Cairo): Grand Cairo limestone & emerald pavilion, golden mashrabiya screens, fountain court backdrop, lush royal palms & brass arches.
       - Stages 15–16 (Alexandria): Crisp Mediterranean white-and-cobalt coastal facade, sea corniche balustrade overlooking deep Mediterranean blue sea (`#1F5B8C`) with white lighthouse silhouette in distance & coastal sailboats!
   - **FEATURE #11 — BETTER LIGHTING & GRAPHICS**:
     - In `stage1_world.tscn` and `stage1_world.gd`:
       - Enhance `Environment_stage1`: enable gentle filmic/linear polish with `adjustment_enabled = true`, `adjustment_contrast = 1.05`, `adjustment_saturation = 1.08`, subtle warm distant fog (`fog_enabled = true`, `fog_light_color = Color("#E8D6BC")`, `fog_density = 0.0045`) so distant edges fade warmly.
       - Refine `SunLight` in `stage1_world.tscn`: warm golden Cairo sunlight `Color(1.0, 0.94, 0.82)`, `light_energy = 1.48`, `shadow_bias = 0.025`, `shadow_normal_bias = 0.85`, `shadow_blur = 1.2`, `directional_shadow_max_distance = 42.0`. Still strictly ONE DirectionalLight3D!
       - Add per-stage subtle sun/sky tinting in `stage1_world.gd` (`_apply_stage_lighting(s)`) so each city/stage feels richer and distinct (warm golden alley -> sunlit boulevard -> Nile sunset -> breezy blue Alexandria).
     - Enhance `assets/materials/mat_matte.tres` (roughness 0.86, subtle specular 0.25), `mat_metal.tres` (roughness 0.36, metallic 0.45 for warm gleaming copper/brass), `mat_glass.tres` (crisp subtle reflective tint).

After editing, run:
`D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path D:\game --quit`
to verify zero parse/load errors! Summarize all changes concisely at the end.
