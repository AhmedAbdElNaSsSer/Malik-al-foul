# Worker B Status — Player + Drag Joystick Movement + Carry Stack

## Files Created
- `scenes/player/player.tscn`
- `scripts/player/player.gd`
- `status/B.md`

## Public API Implemented
Root node: `CharacterBody3D` named `"Player"`, in group `"player"`.
- **Signals**:
  - `signal stack_changed(kind: String, count: int, capacity: int)` (also emits `Game.stack_changed` on `/root/Game` if present; listens to `Game.upgrade_changed` for `"capacity"`).
- **Methods**:
  - `get_stack_count(kind: String = "") -> int` (returns count for `kind`, or total carried count if `kind == ""`; returns `0` if carrying a different kind).
  - `add_to_stack(kind: String, n: int) -> int` (accepts `"raw"` or `"sandwich"` when stack is empty or matches current carry kind; respects `Game.carry_capacity` defaulting to `10`; returns number added).
  - `remove_from_stack(kind: String, n: int) -> int` (removes up to `n` items matching `kind`, or current kind if `kind == ""`; returns number removed; resets carry kind to `""` when empty).
  - `get_carry_kind() -> String` (`""`, `"raw"`, or `"sandwich"`).
  - Additional helper getters: `get_carry_capacity() -> int`, `get_stack_top_global_position() -> Vector3`.
- **Nodes**:
  - `StackAnchor` (`Marker3D`) at `(0.0, 1.02, -0.36)` behind the seller's shoulders.

## Implementation Summary
- **Seller Character (`scenes/player/player.tscn`)**: Low-poly primitive seller (`بيّاع الفول`) matching `04-characters.png` / `lib.js` proportions (~1.72m tall): cream galabeya (`#EFE8D8`), navy apron with pocket (`#2C4A6E` / `#203754`), striped taqiyah (`#F4EFE2` + `#241C18`), skin/mustache/nose/eyes, brown sandals (`#6B4A2E`). At `_ready()`, static meshes are baked into flat-shaded vertex-colored `ArrayMesh`es sharing one matte `StandardMaterial3D` (`roughness = 0.9`, `metallic = 0.0`).
- **Movement (`scripts/player/player.gd`)**: Reads `get_vector() -> Vector2` from first node in group `"joystick"` with WASD/Arrow key fallback (`Input.is_key_pressed`), camera-relative direction using active `Camera3D` (falling back to fixed 22 deg azimuth), speed from `Game.player_speed` (default `4.0`), exponential smoothing for acceleration/deceleration and facing rotation, procedural walk bob/leg/arm swing, and `move_and_slide()` with `y >= 0` safety clamp.
- **Carry Stack**: Two `MultiMeshInstance3D` pools (`StackRawMultiMesh` for burlap ful bean sacks, `StackSandwichMultiMesh` for baladi bread ful sandwiches at `0.19` per layer) plus wooden tray on `StackAnchor`, driven by a zero-allocation 2-axis damped spring leaning opposite to acceleration and settling smoothly.

## Anything Missing / Untested
- Godot 4 is not installed in this environment, so `player.tscn` and `player.gd` have not been opened or run in the Godot runtime yet; resource references (`load_steps=32`, all `SubResource`/`ExtResource` IDs) were verified via script.
- Relies on Worker D for `/root/Game` autoload and the `"joystick"` UI node (`get_vector() -> Vector2`), and Worker A for `project.godot` and world/camera in `scenes/main.tscn`. Safe fallbacks (`DEFAULT_SPEED = 4.0`, `DEFAULT_CAPACITY = 10`, keyboard WASD/arrows, 22 deg azimuth fallback, `y >= 0` floor clamp) are in place if tested standalone.

## Deviations from Contract
- None.
