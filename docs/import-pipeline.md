# 3D Asset Import Pipeline

All imported 3D props and modular pieces share a single 1024x1024 palette atlas and a small set of shared `StandardMaterial3D` resources so draw calls and material count stay within the mobile budget.

## 1. Shared Palette Atlas

- **Texture**: `assets/textures/tex_atlas_palette_1024.png` (1024x1024, 8x8 grid of 128x128 swatches with a subtle vertical gradient and 4 px border padding to prevent bilinear bleeding).
- **Layout data**: `data/palette_atlas.json` defines the 48 named swatches (core ink/cream/teal/red/gold/copper/steel, lighting, city accents, wood/earth, and food/foliage).
- **Generator**: `tools/generate_palette_atlas.gd` (run headless via `godot --headless --path . --script tools/generate_palette_atlas.gd`).
- **Lookup helper**: `scripts/world/palette_atlas.gd` (`PaletteAtlas`) provides `get_swatch_uv(name)`, `get_swatch_color(name)`, `find_nearest_swatch_name(color)`, and `get_uv_for_color(color)`.

## 2. Shared Atlas Materials

Seven shared `StandardMaterial3D` resources live under `assets/materials/` (budget <= 8), all referencing `tex_atlas_palette_1024.png` with `vertex_color_use_as_albedo = true`:

| Material | Category | Roughness | Metallic | Notes |
| --- | --- | --- | --- | --- |
| `mat_atlas_opaque.tres` | Plaster, walls, general opaque | 0.80 | 0.0 | Default fallback |
| `mat_atlas_wood.tres` | Wood, crates, benches | 0.70 | 0.0 | Matched by material name (`wood`, `crate`, `plank`, `bark`, `timber`) |
| `mat_atlas_enamel.tres` | Painted tin and enamel signs | 0.45 | 0.10 | Matched by name (`enamel`, `tin`, `sign`, `paint`) or low roughness + slight metallic |
| `mat_atlas_metal.tres` | Copper, steel, iron, brass | 0.42 | 0.55 | Matched by name (`metal`, `copper`, `steel`, `iron`, `brass`) or `metallic >= 0.35` |
| `mat_atlas_foliage.tres` | Leaves, plants, fabric awnings | 0.90 | 0.0 | `cull_mode = CULL_DISABLED` (two-sided) |
| `mat_atlas_emissive.tres` | Bulbs, lantern glass, glow | 0.30 | 0.0 | Emission `#FFB347`, energy `1.8` |
| `mat_atlas_decal.tres` | Ground decals | 0.90 | 0.0 | `transparency = ALPHA` |

## 3. Post-Import Material Swap & Runtime Helper

- **Core swapper**: `scripts/world/palette_swapper.gd` (`PaletteSwapper`, `@tool`).
  - `PaletteSwapper.apply_to_scene(root)` walks every `MeshInstance3D` and replaces every surface material with the matching shared atlas material.
  - **Textured source meshes** (e.g. KayKit gradient atlases): samples each triangle's 3 vertices' average color from the original `albedo_texture` * `albedo_color`, snaps to the nearest palette swatch UV, and writes uniform per-triangle UVs (de-indexing when `ARRAY_INDEX` is present) so no face interpolates across swatch borders.
  - **Untextured source meshes** (e.g. solid-color GLBs): maps `albedo_color` to the nearest swatch UV across the surface.
  - Clears `material_override` and surface overrides so every instance shares the same `.tres` resource.
- **Post-import script**: `tools/import/palette_post_import.gd` (`@tool`, extends `EditorScenePostImport`) calls `PaletteSwapper.apply_to_scene(scene)`. Set `import_script/path="res://tools/import/palette_post_import.gd"` in each prop's `.import` file (with `materials/extract=0`, `meshes/generate_lods=true`, `meshes/create_shadow_meshes=true`, `meshes/light_baking=1` for static props).
- **Runtime helper**: call `PaletteSwapper.apply_to_scene(node)` on any dynamically instantiated model that was not processed by the post-import script.

## 4. MultiMesh Batching Helper

- `scripts/world/prop_multimesh.gd` (`PropMultiMesh`, `@tool`):
  - `PropMultiMesh.build_from_scene(prop_scene, transforms, material_override = null, apply_palette_swap = true)` extracts and bakes all `MeshInstance3D` nodes in the scene (with relative node transforms applied), optionally ensures palette swap, and returns a `MultiMeshInstance3D` populated with `transforms` so repeated props render in a single draw call.
  - `PropMultiMesh.bake_scene_mesh(root)` bakes multi-mesh or scaled/rotated sub-nodes into a single `ArrayMesh` grouped by active material.
  - `PropMultiMesh.build_from_mesh(mesh, transforms, material_override = null)` builds directly from an existing `Mesh`.

## 5. Naming and Storage

- **Models**: `assets/models/prp_<category>_<name>[_<variant>].glb` (or `.gltf` + `.bin`), scale 1 unit = 1 m, pivot at bottom center. Modular architecture pieces use `mod_<category>_<name>.glb`.
- **Textures**: `assets/textures/tex_atlas_palette_1024.png`, `tex_sign_<name>.png`, `tex_decal_<name>.png`.
- **Credits**: record all third-party asset sources and licenses in `assets/CREDITS.txt`.
- **Verification**: `scenes/world/import_pipeline_test.tscn` and `tests/import_pipeline_test.gd`.
