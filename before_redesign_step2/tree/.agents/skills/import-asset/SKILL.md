---
name: import-asset
description: Imports a 3D GLB/GLTF prop or modular piece into Malik al-foul using the shared 1024x1024 palette atlas, post-import material swap, naming convention, and MultiMesh batching. Use when adding or reimporting 3D props or modular assets.
---

# Import Asset

Read: `docs/import-pipeline.md`.

## Steps

1. **Copy and name the asset** under `assets/models/`:
   - Props: `prp_<category>_<name>[_<variant>].glb` (or `.gltf` + `.bin` + source texture if external).
   - Modular pieces: `mod_<category>_<name>.glb`.
   - Record any new third-party source and license in `assets/CREDITS.txt`.

2. **Generate the `.import` file** by running Godot headless once:
   ```text
   godot --headless --editor --path . --quit
   ```

3. **Configure the `.import` file** (`assets/models/<file>.import`):
   - Set `import_script/path="res://tools/import/palette_post_import.gd"`.
   - Keep `materials/extract=0`, `meshes/generate_lods=true`, `meshes/create_shadow_meshes=true`.
   - Set `meshes/light_baking=1` (Static) for props or `0` (Disabled) for characters.

4. **Reimport headless** so `palette_post_import.gd` swaps materials and remaps UVs:
   - Delete cached `.godot/imported/<file>-*` if needed, then run:
   ```text
   godot --headless --editor --path . --quit
   ```

5. **Batch repeated props** with `PropMultiMesh.build_from_scene()` (`scripts/world/prop_multimesh.gd`) so multiple instances render in one draw call. For dynamically loaded models without `.import` post-processing, call `PaletteSwapper.apply_to_scene(node)`.

6. **Verify headless**:
   ```text
   godot --headless --path . --quit
   godot --headless --path . --script tests/import_pipeline_test.gd
   ```
