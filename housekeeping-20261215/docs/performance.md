# Performance Rules

Target: 120 fps cap (`run/max_fps=120`, `Engine.max_fps = 120`), never below 60 fps on mid-range Android phones.

## Project settings (`project.godot`)

- Renderer `mobile`.
- MSAA 3D: 1 (disabled).
- Directional shadow map size 1024 (also mobile); positional shadow atlas 1024.
- ETC2/ASTC texture compression enabled.

## Techniques in the code

- **Batching**: `stage1_world.gd` merges all static world geometry into 3 ArrayMeshes (`WorldMatteMesh`, `WorldMetalMesh`, `WorldGlassMesh`) built by `LowPolyBuilder`. Glass does not cast shadows.
- **Overlays instead of rebuilds**: decor and station tier visuals are prebuilt toggleable overlays.
- **Pooling**: customers (`MAX_CUSTOMER_POOL = 14`), helper workers, pads (4), cash drops (`MAX_DROPS = 32`), conveyor items (`POOL_SIZE = 8`), floating cash labels (6). Player stack and cash use MultiMesh.
- **Throttled updates**: helper AI ~15 Hz (`AI_TICK_INTERVAL = 0.066`), pad payments batched every 0.10 s, pad/HUD UI refresh every 0.12 s, guide arrow every 0.2 s, branch income once per second, saves batched every 6 s.
- **Allocations**: avoid per-frame allocations in `_process` / `_physics_process`; reuse arrays and meshes (patience bar meshes are static shared meshes).
- **Customer caps**: 10 visible customers, 8 on weak devices.
- **No physics for pickups**: interaction uses distance checks and `Loop` zone arbitration instead of many physics bodies.

## Rules for changes

1. Add static props to the existing batched builders, not as separate MeshInstance3D nodes.
2. Pool repeated objects; never instantiate/free them per spawn.
3. Throttle UI and AI updates; do not recompute labels every frame.
4. Keep shadows limited to major geometry.
5. Measure with the profiler script in the tests folder (see [Testing](testing.md)).
