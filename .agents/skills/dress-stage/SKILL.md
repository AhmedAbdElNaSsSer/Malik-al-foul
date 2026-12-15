---
name: dress-stage
description: Dresses a stage in Malik al-foul with imported CC0 props from the shared-atlas pipeline, MultiMesh batching, ground density decals, and additive glow sprites while keeping gameplay coordinates clear.
---

# Dress a Stage with Imported Props

Read: `docs/stages-and-world.md`, `docs/import-pipeline.md`, `docs/performance.md`.

## Steps

1. **Import CC0 models** using the `import-asset` skill (`assets/models/prp_<category>_<name>[_<variant>].glb/.gltf`, post-import `palette_post_import.gd`).
2. **Verify baked AABBs** headless before placing props: some packs (for example Poly Pizza) store scale/rotation on child nodes, so inspect `PropMultiMesh.bake_scene_mesh(inst).get_aabb()` to get true meter dimensions and bottom-center offset.
3. **Preserve `StageLayouts.get_layout(stage_num)` keepouts**: never place props on `bakery_pos`, `cart_pos`, `cook_spot`, `taameya_pos`, `counter_slots`, `waiting_area_center`, `tables`, `trash_pos`, `pad_positions`, `upgrade_pad_slots`, `street_entry`, or `street_exit`.
4. **Batch repeated props** with `PropMultiMesh.build_from_scene(scene, transforms, null, false)` (one `MultiMeshInstance3D` per prop type). Keep single-instance hero props minimal.
5. **Add ground density details** (tile aprons, asphalt cracks/patches, storm drains, curb paint) into the static `LowPolyBuilder`s at `y <= 0.004` so floor rings (`y = 0.028`) remain clearly above them.
6. **Add warm glow sprites** by collecting bulb/lantern world positions (<= 40) and batching unshaded additive billboard `QuadMesh`es in a single `MultiMeshInstance3D` (`depth_draw_mode = DEPTH_DRAW_DISABLED`, shadows off), keeping `glow_enabled = false`.
7. **Verify headless** with the `run-tests` skill (`godot --headless --path . --quit`, `import_pipeline_test.gd`, `feature_audit.gd`, `upgrade_audit.gd`, `flowtest.gd`, `touchtest.gd`, `menu_test.gd`, `profile_upgraded.gd`).
