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

`StageLayouts.tier_for_stage(s)` maps stages 1–16 to 5 visual tiers: stage 1 → Tier 1 (`عربية الفول`), stages 2–3 → Tier 2 (`محل شعبي`), stages 4–5 → Tier 3 (`مطعم متوسط`), stages 6–7 → Tier 4 (`مطعم كبير`), stages 8–16 → Tier 5 (`مطعم فاخر`).

`StageLayouts.get_layout(stage_num)` clamps to `1..16` and returns: `stage`, `tier`, `camera_distance`, `camera_bias_xz`, `bounds_min_xz`, `bounds_max_xz`, `player_spawn`, `bakery_pos`, `cart_pos`, `cook_spot`, `taameya_pos`, `trash_pos`, `counter_slots`, `waiting_area_center`, `counter_serve_spot`, `tables`, `extra_stations` (`potato`, `egg`, `pickles`, `platter`, `delivery`, each with `pos`, `standing`, and `rot_y`), `pad_positions` (4), `street_entry`, `street_exit`, `sign_cart`, `sign_street`, `sign_sub`, `city`.

Consumers: `stage1_world.gd`, `env_tiers.gd`, `loop.gd` (`_apply_stage_layout`), `pad_manager.gd`, `helper_manager.gd`, `conveyor_belt.gd`, `customer_manager.gd`, `player.gd`, `camera_rig.gd`.

## World builder: `scripts/world/stage1_world.gd` and `scripts/world/env_tiers.gd`

- `build_stage(stage_num, animate_transform)` removes the old `GeneratedArt` node, creates three `LowPolyBuilder`s (`matte`, `metal`, `glass`), builds Stage 1 with `_build_stage_1` + `StageDressing.dress`, and dispatches stages `>= 2` (Tiers 2–5) to `EnvTiers.build(...)`.
- **`EnvTiers` (`scripts/world/env_tiers.gd`)**: parametric shop builder shared by Tiers 2–5 (`z_back = -5.0`, kitchen at `-Z`, dining hall at `+Z`, front sidewalk and street). Features a wide central kitchen corridor with 6 open/locked rooms driven by `Game.is_station_unlocked()`, the `تسليم أكل` handoff counter + `1.5+ m` open walk-through at the corridor mouth, dining tables/VIP marble tables/mashrabiya/planters/lanterns+halos batched via `MultiMeshInstance3D`, wide horizontal rug, `3.0 m` front door gap, and rear stone facade.
- `stage1_world.gd` rebuilds on `stage_changed`, `decor_unlocked`, `station_upgraded`, and `pad_completed` (for `>= 2` so unlocked rooms update live), and `_rebuild_tier_shop_collision()` leaves the walk-through, front door, and room doorways open.

## Camera

`camera_rig.gd`: fixed 3/4 view, follows the player with damping, zoom factor 0.65-1.60 via pinch, mouse wheel or HUD zoom buttons, `pan_briefly_to()` for short focus moves. Base distance and `target_bias_xz` per stage/tier come from `StageLayouts.get_layout()` (`24.0` at Tier 1; `50.5`, `55.5`, `64.0`, `68.5` at Tiers 2–5 so the whole shop fits the portrait screen at default zoom).
