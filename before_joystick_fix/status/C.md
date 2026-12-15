# Status — Worker C (Loop)

## Files Created
- `scenes/loop/loop.tscn` — Root `Node3D` named `Loop`, in group `loop`, instancing `RawSource`, `CookingStation`, `Customer`, and `CashManager`.
- `scenes/loop/raw_source.tscn` — Dried ful sacks + MultiMesh ful beans pile near the left of the cart `(-3.6, 0.12, -4.7)`.
- `scenes/loop/cooking_station.tscn` — Copper `Qidra` cooking station + pooled output sandwich tray on the cart `(-1.6, 0.12, -5.6)`.
- `scenes/loop/customer.tscn` — Low-poly flat-shaded `Effendi` (`الأفندي`) customer at serve point `(1.15, 0.0, -0.75)`.
- `scripts/loop/loop.gd` — Coordinator connecting `Customer.order_completed` to `CashManager.spawn_cash` and forwarding `cash_collected(amount: int, world_pos: Vector3)`.
- `scripts/loop/loop_meshes.gd` — Shared flat-shaded low-poly `SurfaceTool` mesh builders and 2 shared vertex-color `StandardMaterial3D`s (matte `roughness=0.90`, copper `roughness=0.50, metallic=0.32`).
- `scripts/loop/raw_source.gd` — Distance-checked raw ful pickup (`pickup_radius = 1.3`, `pickup_interval = 0.14`) using `player.add_to_stack("raw", 1)`.
- `scripts/loop/cooking_station.gd` — Raw deposit (`deposit_radius = 1.35`), ~1 s cook cycle with subtle lid simmer + 3 pooled steam puffs, and 12 pooled sandwich meshes on the output tray (`pickup_radius = 1.35`).
- `scripts/loop/customer.gd` — Low-poly Effendi character + cached cream/ink/red-badge order bubble (`Sprite3D`, `x1`–`x3`, no patience ring/timer), serves 1 sandwich per `0.15` s when player is within `1.5` units, drops cash (`Game.sandwich_price * quantity`), walks away, and walks back in with a new order.
- `scripts/loop/cash_manager.gd` — Pooled `MultiMeshInstance3D` cash note stack manager (`MAX_DROPS = 32`, zero physics bodies, zero per-frame allocations), collects within `Game.collect_radius` and calls `Game.add_cash(amount)`.

## Public API Implemented
- Group `"loop"` on root `Loop` (`scenes/loop/loop.tscn`):
  - Signal `cash_collected(amount: int, world_pos: Vector3)` emitted whenever a cash stack is collected.
- `RawSource`:
  - Exports `pickup_radius: float = 1.3`, `pickup_interval: float = 0.14`.
  - Calls `player.get_carry_kind()` (if present) and `player.add_to_stack("raw", 1)`.
- `CookingStation`:
  - Exports `cook_time: float = 1.0`, `max_raw_buffer: int = 12`, `deposit_radius: float = 1.35`, `pickup_radius: float = 1.35`, `transfer_interval: float = 0.12`.
  - Calls `player.remove_from_stack("raw", 1)` near qidra and `player.add_to_stack("sandwich", 1)` near output tray.
- `EffendiCustomer`:
  - Exports `serve_point`, `entry_point`, `exit_point`, `walk_speed`, `serve_radius = 1.5`, `serve_interval = 0.15`.
  - Signals `order_completed(amount: int, drop_pos: Vector3)` and `order_updated(remaining: int)`.
  - Reads `Game.sandwich_price` (fallback `10`) and emits `Game.order_changed` if `Game` exists with that signal.
- `CashManager`:
  - `spawn_cash(amount: int, world_pos: Vector3) -> void`
  - `get_active_count() -> int`
  - Signal `cash_collected(amount: int, world_pos: Vector3)`
  - Reads `Game.collect_radius` (fallback `1.2`) and calls `Game.add_cash(amount)`.

## Missing / Not Run
- Godot 4 is not installed in this environment, so `.tscn` and `.gd` files have not been parsed/executed inside the Godot engine.

## Deviations from Contract
- None. All `Game` and `player` accesses are guarded via `get_node_or_null("/root/Game")`, `get_tree().get_first_node_in_group("player")`, and `has_method(...)` / `has_signal(...)` checks so the Loop scene loads cleanly even if other modules are absent.
- `CookingStation` renders the interactive `Qidra` slightly scaled (`1.02`) at the design cart coordinate `(-0.7, 1.35, -0.15)` relative to the cart center `(-1.6, 0.12, -5.6)` and places its `OutputTray` at `(0.95, 1.36, 0.25)` so it aligns with Worker A's `World` cart without z-fighting.
