# «ملك الفول» · Final environment, all 5 stages · Godot 4.8 implementation guide

Approved layout: v3 (Ahmed: «هو ده»). This folder is the final design for stages 1 to 5.
Preview renders were made in three.js r170 with headless Chrome. They are design references, not engine code. Units are metres, Y is up, and +Z points toward the camera (the street).

## Deliverables
| File | Size | Content |
|---|---|---|
| stage1.png … stage5.png | 540×960 | Each stage with HUD |
| stage1@2x.png … stage5@2x.png | 1080×1920 | Same frames at 2× pixel ratio |
| progression_board_1-to-5.png | 2260×1180 | Stages 1→5 left to right, with footprint, tables, rooms and camera size |
| src/final.js, src/final.html, src/board5.html | — | Scene builder, HUD overlay and board source (`final.html?stage=N&hud=1&dpr=2`) |

## 1. Layout shared by stages 2–5 (v3 concept)
- **Kitchen at the back** (z from −5 to zd): a 1.85 m wide vertical corridor runs down the centre. There are 3 rooms on each side, each `rd` deep, and each opens onto the corridor through a doorway. Partition walls between rooms are 0.45 m high so the camera sees into every room. The outer walls are 1.0 m low tiled walls.
- **Corridor mouth** (z = zd): the full-size «تسليم أكل» counter is 1.75 m wide, sits at x = −0.95 and carries a 1.72×0.56 m red sign on its front. On the right (x = +0.95) is a 1.5 m wide open walk-through with a marble threshold and nothing in the way. The player's idle and spawn point is just right of the threshold, so the sign is never covered.
- **Dining hall in front**: tables stand in columns on both sides of the central walkway. A **wide horizontal rug** is centred on the hall at rugZ = zd + 5.0. It is wider left-to-right than front-to-back, with a border and medallion pattern.
- **Front**: a low wall with a 3.0 m door gap and a marble threshold, then a 1.9 m sidewalk and the street.
- **Order bubbles (x1/x2/x3)** are UI, not 3D. Anchor them to the world point `(-2.15, 0, zd + 1.2)`, which is clear floor in front of the left rooms, with screen offsets of −56/0/+56 px. Unproject that point every frame. At every stage this keeps them off signs, tables, counters and characters (checked on all renders).

## 2. Per-stage dimensions
| Stage | Name | Building W × D (m) | Kitchen depth | Dining depth | Rooms open | Tables | Rug (W × D) |
|---|---|---|---|---|---|---|---|
| 1 | عربية الفول | Cart zone 7.2 × 6.4 (sidewalk) | — | — | — | 2 round | — |
| 2 | محل شعبي | 9.3 × 14.85 | 6.6 (rd 2.2) | 8.25 | 3 / 6 (فول, عيش, طعمية) | 4 | ≈ 6.6 × 1.7 |
| 3 | مطعم متوسط | 10.9 × 14.85 | 6.6 (rd 2.2) | 8.25 | 5 / 6 (pickles locked · 96,000) | 8 | ≈ 8.2 × 1.7 |
| 4 | مطعم كبير | 13.2 × 16.05 | 7.8 (rd 2.6) | 8.25 | 6 / 6, upgraded | 12 | ≈ 10.4 × 1.7 |
| 5 | مطعم فاخر | 13.2 × 18.4 | 7.8 (rd 2.6) | 10.6 (adds VIP row) | 6 / 6, maxed (gold) | 16 (12 round + 4 VIP marble) | ≈ 10.4 × 1.8, red and gold |

Locked rooms in stage 2: «غرفة شاي وعصير · 6,500», «غرفة بطاطس · 14,000» (pad pulled 0.38 m back from the front wall, so its digits are no longer clipped) and «غرفة مخلل وسلطة · 24,000». Stage 4 has a front pad «صالة VIP · 3.2M» that unlocks the stage-5 VIP row.
Column x positions for tables, mirrored on both sides: stage 2 [2.6], stage 3 [1.75, 3.95], stages 4–5 [1.75, 3.7, 5.65]. Rows: r1 = zd + 3.3, r2 = zd + 6.75, r3 = zd + 9.1 (stage 5 only). VIP tables in stage 5 sit at x = ±1.95 and ±4.85.

## 3. Camera (orthographic, identical angle at every stage)
Pitch −54°, yaw −10°, `projection = PROJECTION_ORTHOGONAL`, `keep_aspect = KEEP_HEIGHT`. Fit the whole footprint inside the HUD-safe box (x 14–526, y 110–868 at 540×960).
| Stage | Camera3D.size (m) | Look-at target (x, 0, z) |
|---|---|---|
| 1 | 15.7 | cart zone centre |
| 2 | 21.5 | (0.26, 0, 1.91) |
| 3 | 24.5 | (0.26, 0, 1.88) |
| 4 | 29.1 | (0.27, 0, 2.43) |
| 5 | 29.9 | (0.27, 0, 3.59) |
On an unlock, tween `size` and the target over 0.8 s (Tween, TRANS_SINE, EASE_IN_OUT). The fitter works like this: project the 8 footprint corners plus a 2.2 m wall height, then pick the smallest size whose bounding box fits the safe box.

## 4. Palette (hex)
Shared by all tiers: stone #D3C1A0 / #DECDAE / #B8A482 · shutter green #4D6B57 · awning #466E5A / #E4D9C2 · iron #2F2C2A · wood #5A3E2C / #7A563A / #9C754F · copper #A8673C / #7E4A2A · brass #B89452 / #8C6E3A · tile cream #E2D5BA · tile teal #4E7A70 · tile ochre #B48E58 · tile red #8C4A3C · grout #B2A58C · marble #E2DCD0 vein #B9B2A6 · stools #4E6C86 / #9A4C3C · sign green #2F4F45 on cream #EADFC6 · handoff red sign #9A2E24 with text #FFF1D2.
Rug: red #8A3D32, ochre #C09A5C, cream #E0D2B4, teal #3F5F58.
| Tier | What it adds |
|---|---|
| 1 | Green-and-white striped umbrella (awning green #466E5A / cream #E4D9C2), cart wood, copper qidra |
| 2–3 | Base palette, kitchen floors by station (teal cement tiles for ful, brick red for bread, ochre for taameya) |
| 4 | Brass frame on the sign (#B89452), wall lanterns with emissive #F6CF86, awning fringe #C9A24A, terracotta planters |
| 5 | Gold #C9A24A / #9C7A34, crimson upholstery #8E2F2A, teal #2F6A64, cream-and-vein marble floor with brass inlay lines and a teal/gold border, mashrabiya in dark wood #5A3E2C |

## 5. Meshes and materials
- One `StandardMaterial3D` per atlas: **env_atlas** (walls, floor tiles, rug, signs as baked text, 2048²), **props_atlas** (stations, furniture, 1024²), **char_atlas** (shared by all characters, 512²). Set roughness from 0.8 to 1, metallic 0 except brass (metallic 0.6, roughness 0.35), unshaded off, and per-vertex colour for tinting stool colour.
- Arabic signs are **baked into the atlas** as textures, never as runtime Label3D. Shape the text with HarfBuzz at bake time, use Latin digits, and check that nothing is mirrored (UVs not flipped).
- Emissive lanterns: put emission on the glass sub-mesh only, plus one `Sprite3D` additive halo per lantern that shares a single halo material. No OmniLights except 1 warm DirectionalLight and the stage 4–5 warm ambient boost (stage 4 #FFB46A at +0.25, stage 5 #FFC27A at +0.35 on top of the base ambient).
- Mashrabiya: one quad with an alpha-scissor lattice texture (threshold 0.5). It is not modelled geometry.
- Pad text ("14,000", "3.2M" and so on) uses a **Label3D with MSDF font** in the HUD layer, billboard off, laid flat on the pad, with Cairo Bold and Latin digits.

## 6. MultiMesh plan (keeps draw calls flat as the shop grows)
| MultiMeshInstance3D | Stage 2 | 3 | 4 | 5 |
|---|---|---|---|---|
| Round table + 4 stools (1 merged mesh) | 4 | 8 | 12 | 12 |
| VIP marble table + 6 chairs | — | — | — | 4 |
| Floor tiles | 1 merged plane per zone (not instanced) | | | |
| Wall segments (low tiled wall unit 1 m) | ~30 | ~34 | ~40 | ~44 |
| Plates / bread / cups props | ~40 | ~70 | ~110 | ~140 |
| Lanterns (body) + halo sprites | 4 | 4 | 10 | 14 |
| Planters | 2 | 2 | 6 | 8 |
Characters (helpers, customers, player) use one shared skinned mesh with `char_atlas` and 3 LODs: 1.2k tris at LOD0, 500 at LOD1 and 200 at LOD2. Crowd customers seated at tables use LOD1.

## 7. Unlock transitions and navmesh
- Each kitchen room is a `Node3D` "Room_<name>" with two children: `Locked` (dark floor, grey pad, price Label3D) and `Open` (station, helper, props). An unlock spends the coins, plays a 0.35 s pad-shrink tween, fades `Open` in with a scale from 0.9 to 1 at TRANS_BACK, swaps the floor material, and spawns the helper at the doorway, who then walks to the station.
- A stage change (2→3, 3→4, 4→5) swaps in the next **pre-built stage scene** (PackedScene, preloaded on a background thread with ResourceLoader.load_threaded_request) behind a 0.4 s white-cream flash while the camera size tweens. Wall pieces between the old and new footprint drop with a short dust puff.
- Navigation: one `NavigationRegion3D` per stage, baked offline. Locked rooms are carved out with `NavigationObstacle3D` (affect_navigation_mesh = true) on the doorway. To unlock, disable the obstacle and call `bake_navigation_mesh(true)` on a thread. Alternatively, keep per-room `NavigationRegion3D`s with `enabled = false` and set them to true (cheaper, so this is recommended). The handoff walk-through (1.5 m) and the front door gap (3.0 m) must stay as navmesh edges at least 0.6 m wide for an agent radius of 0.3.

## 8. Android 60 fps budget (target: mid-range Adreno 6xx / Mali-G57, Mobile renderer)
| Stage | Est. draw calls | Est. tris (Godot, with LODs) | three.js preview (no instancing, no LOD) |
|---|---|---|---|
| 1 | ~45 | ~18k | 19.5k tris |
| 2 | ~70 | ~30k | 37.1k tris, 2,011 meshes |
| 3 | ~85 | ~37k | 44.4k tris, 2,279 meshes |
| 4 | ~110 | ~47k | 58.3k tris, 2,673 meshes |
| 5 | **~130** | **~54k** | 63.4k tris, 2,968 meshes |
Draw-call estimate for stage 5: env_atlas static geometry merged per zone (12) + MultiMesh sets (14) + stations, 6 rooms × ~4 materials (24) + 30 characters through ~6 MultiMesh/skinned batches with LOD (~40) + halos and sprites (3) + shadows (1 directional, 2 cascades, shadow casters limited to characters, tables and stations: ~30) + HUD (~8) ≈ 130 ≤ 150.
Triangles: the preview is 63.4k because every chair and character is a full-detail separate mesh. Character LOD1 for seated customers saves about 7k, which brings it to about 54k, under 60k.
Other rules: MSAA 2×, no SSAO/SSR/glow on mobile (fake the lantern glow with halo sprites), shadow atlas 2048, `rendering/limits/time/time_rollover` default, and a 30 fps fallback toggle in settings.

## 9. QA done on these renders
- x1/x2/x3 bubbles touch no table, sign, counter label or character at any stage (checked on the 1× images and on 2× crops).
- The «تسليم أكل» sign is fully readable at stages 2–5, and the player stands right of the walk-through.
- All room labels, pad prices (6,500 / 14,000 / 24,000 / 96,000 / 3.2M) and HUD text are correctly shaped Arabic, not mirrored, not clipped, with Latin digits. No forbidden word anywhere.
- No edge cropping: every footprint, lantern and planter sits inside the safe box between the HUD and the upgrade card.
- Board: images run left to right, the 4 arrows point right, and the header `1 → 2 → 3 → 4 → 5` sits in a `dir="ltr"` block (DOM-checked: x positions of 1 < 2 < 3 < 4 < 5).
