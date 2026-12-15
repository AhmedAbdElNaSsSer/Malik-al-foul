# Stages and World Building

## The 16 stages

Defined in `data/economy.json` -> `stages[]`. Each entry has `number`, `name`, `city`, `target_minutes`, `income_rate_k`, `growth_g`, `cost_scale`, `cost_growth_r`, `price_mult`, `milestones`, `player_levels`, `station_levels`, `unlocks[]` (display labels) and `pads[]` (4 pad objects).

| # | Name | City field | Pads (in order) |
| --- | --- | --- | --- |
| 1 | عربية الفول | الحارة | upgrade_bakery_speed, upgrade_capacity, upgrade_production_speed, stage_1_transform |
| 2 | الكشك | الحارة | unlock_shop_boy, unlock_foul_oil, unlock_server, stage_2_transform |
| 3 | المحل الصغير | الحي | unlock_conveyor, upgrade_bakery_s3, upgrade_counter_s3, stage_3_transform |
| 4 | محل الحي | الحي | unlock_potato, unlock_waiter, unlock_egg, stage_4_transform |
| 5 | المطعم الشعبي | الحي | unlock_pickles, unlock_manager_bakery, unlock_manager_cart, stage_5_transform |
| 6 | المطعم الكبير | القاهرة | unlock_platter, unlock_delivery, unlock_manager_kitchen, stage_6_transform |
| 7 | فرع وسط البلد | القاهرة | unlock_branch_mgr_7, unlock_shakshuka, upgrade_branch_7, stage_7_transform |
| 8 | فرع مصر الجديدة | القاهرة | unlock_branch_mgr_8, unlock_ghee_foul, unlock_stuffed_taameya, stage_8_transform |
| 9 | فرع المعادي | القاهرة | unlock_branch_mgr_9, unlock_pastrami_foul, unlock_vip_lounge, stage_9_transform |
| 10 | السلسلة على النيل | القاهرة | unlock_branch_mgr_10, unlock_royal_menu, unlock_nile_terrace, stage_10_flagship |
| 11 | فرع المنيا - الكورنيش | المنيا | unlock_branch_mgr_11, upgrade_platter_s11, upgrade_delivery_s11, stage_11_transform |
| 12 | مطعم المنيا الكبير | المنيا | unlock_branch_mgr_12, upgrade_bakery_s12, upgrade_tables_s12, stage_12_transform |
| 13 | فرع الزمالك - القاهرة | القاهرة | unlock_branch_mgr_13, upgrade_assembly_s13, upgrade_counter_s13, stage_13_transform |
| 14 | قصر الفول - القاهرة الجديدة | القاهرة | unlock_branch_mgr_14, upgrade_taameya_s14, upgrade_delivery_s14, stage_14_transform |
| 15 | فرع محطة الرمل - الإسكندرية | الإسكندرية | unlock_branch_mgr_15, upgrade_egg_s15, upgrade_potato_s15, stage_15_transform |
| 16 | إمبراطورية البحر - الإسكندرية | الإسكندرية | unlock_branch_mgr_16, upgrade_platter_s16, upgrade_pickles_s16, stage_16_empire (final, no transform) |

`Game.get_max_stage_count()` returns `max(10, stages.size())`. `advance_stage()` moves to the next stage and raises `max_stage_unlocked`; `switch_stage(n)` travels to any unlocked stage (used by the branch map drawer).

## Generations

`prestige_generations` has 6 titles; the active generation is `prestige_count + 1`. The stage data has no generation field. The visual grouping used by the redesign (stage 1; 2-3; 4-5; 6-7; 8-10; 11-16) is a design concept, not a code structure.

## Layouts: `scripts/world/stage_layouts.gd`

`StageLayouts.get_layout(stage_num)` returns: `stage`, `camera_distance`, `bounds_min_xz`, `bounds_max_xz`, `player_spawn`, `bakery_pos`, `cart_pos`, `cook_spot` (behind the cart), `taameya_pos`, `trash_pos`, `counter_slots`, `waiting_area_center`, `counter_serve_spot`, `tables`, `extra_stations` (`potato`, `egg`, `pickles`, `platter`, `delivery`, each with `pos` and `standing`), `pad_positions` (4), `street_entry`, `street_exit`, `sign_cart`, `sign_street`, `sign_sub`, `city`. `sign_cart` is the stage `name` and `city` is the stage `city` from `data/economy.json`, read through `Game.get_stage_config(stage_num)` in `_stage_config_from_economy`; `sign_street` follows the stage name when it repeats the cart sign, otherwise it keeps its own slogan. The texts in `_signs_for` are fallbacks used when `Game` is unavailable or the field is empty.

Consumers: `stage1_world.gd`, `loop.gd` (`_apply_stage_layout`), `pad_manager.gd`, `helper_manager.gd`, `conveyor_belt.gd`, `customer_manager.gd`, `player.gd`, `camera_rig.gd`.

## World builder: `scripts/world/stage1_world.gd`

- `build_stage(stage_num, animate_transform)` removes the old `GeneratedArt` node, creates three `LowPolyBuilder`s (matte, metal, glass), and dispatches to `_build_stage_1` ... `_build_stage_10`, or `_build_stage_11_to_16` for stages 11-16 (Minya 11-12, Cairo 13-14, Alexandria 15-16).
- **Stage 1 (`_build_stage_1`)**: uses sourced CC0 props from `assets/models/prp_*` imported through the shared-atlas pipeline, batched per prop type with `PropMultiMesh.build_from_scene()` (crates, copper pots, stools, planters, trashcans, benches, lanterns), hero props (neighboring stalls, street lamp post, bread cart, parked taxi, round table), ground density decals (checkerboard tile apron, asphalt cracks/patches, storm drains, painted curb), additive unshaded glow sprites (`Stage1GlowSprites` `MultiMeshInstance3D`) on string lights and lanterns, and golden-hour lighting (`#FFC98A` sun at energy `1.20`, `#FFD9A6` ambient, `#7A5446` ground bounce, soft shadows).
- It then adds `_build_waiting_area` and `_add_dense_street_dressing`, commits the three builders into `WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`, adds toggleable decor overlays (`_build_decor_overlays`) and station tier overlays (`_build_station_tier_overlays`), applies lighting (`_apply_stage_lighting`) and rebuilds collision (`_rebuild_world_collision`).
- `stage_changed` with `is_transformation = true` rebuilds with the transformation effect (`_play_transformation_effect`).
- Materials come from `assets/materials/mat_matte.tres`, `mat_metal.tres`, `mat_glass.tres` (`_load_or_make_mat`).

## Camera

`camera_rig.gd`: fixed 3/4 view, follows the player with damping, zoom factor 0.65-1.60 via pinch, mouse wheel or HUD zoom buttons, `pan_briefly_to()` for short focus moves. Base distance per stage comes from `camera_distance` in the layout (24.0 at stage 1 to 30.5 at stages 15-16).
