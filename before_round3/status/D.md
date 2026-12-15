# Worker D Status — Economy, Unlock Pads, HUD & Drag Joystick

## Files Created
- `data/economy.json` — Stage 1 economy config (`starting_cash: 0`, `sandwich_price: 10`, `base_carry_capacity: 10`, `base_player_speed: 4.0`, `base_collect_radius: 1.2`, stage label `1 عربية الفول`, upgrades `capacity`/`speed`/`radius` with `~1.35x` cost growth, pads `upgrade_capacity` and `upgrade_speed`).
- `scripts/autoload/game.gd` — `Game` autoload implementing all contract signals, economy API, upgrade scaling, pad completion, number formatting (`format_number`), and lightweight `user://save.json` persistence.
- `scripts/ui/ui_style.gd` — Shared palette constants (`design/specs.md` section 4), font loader (`Lalezar`, `Cairo`, `Inter` from `res://assets/fonts` with `ThemeDB.fallback_font` fallback), plaque `StyleBoxFlat` helper, and RTL/LTR label styler.
- `scripts/ui/coin_icon.gd` — Procedural gold coin icon with rim and ink outline (`_draw()`), supporting affordable/grey states.
- `scripts/ui/stack_icon.gd` — Procedural stacked-sandwiches icon (`_draw()`).
- `scripts/ui/arrow_up_icon.gd` — Procedural upward arrow icon (`_draw()`).
- `scripts/ui/drag_joystick.gd` — Virtual drag joystick (`Control` in group `"joystick"`), 200 px base / 88 px knob, hidden until touch/drag, supports Android multi-touch (first finger only via `InputEventScreenTouch`/`InputEventScreenDrag`) and desktop mouse drag (ignoring emulated touch mouse events).
- `scripts/ui/hud.gd` & `scenes/ui/hud.tscn` — `CanvasLayer` (`UI`) with top-left stage tag (`عربية الفول [1]`), top-right wallet plaque (coin + Latin digits with thousands separator, no currency word), top-center stack badge (`0 / 10`), bottom-right upgrade button (`ترقية` + `Lv` badge + price pill, affordable/grey states), pooled `+N` floating cash labels, and the drag joystick.
- `scripts/pads/unlock_pad.gdshader` — Lit spatial shader for the 1.6x1.6 painted floor tile (cream fill, teal border, red inner pinstripe, corner studs, bottom-to-top gold progress fill, and unlocked teal circle + checkmark).
- `scripts/pads/unlock_pad.gd` & `scenes/pads/unlock_pad.tscn` — `Area3D` pad rotated 8 deg (`pad_id`, `pad_size`, `pay_duration`), detects `"player"` group, drains `Game.cash` gradually while standing on it, updates shader + world-projected cost chip (`CanvasLayer` layer 0) and Arabic label, calls `Game.complete_pad(pad_id)` on completion.
- `scenes/pads/pads.tscn` — `Pads` (`Node3D`) instancing `UpgradeCapacityPad` (`upgrade_capacity` at `(-1.9, 0, 1.3)`) and `UpgradeSpeedPad` (`upgrade_speed` at `(1.3, 0, 3.3)`), rotated 8 deg.

## Public API Implemented
### `Game` (`res://scripts/autoload/game.gd`)
- Signals:
  - `cash_changed(total: int)`
  - `stack_changed(kind: String, count: int, capacity: int)`
  - `order_changed(remaining: int)`
  - `upgrade_changed(id: String, level: int)`
  - `pad_completed(id: String)`
- Properties & Methods:
  - `cash: int`, `carry_capacity: int`, `player_speed: float`, `collect_radius: float`, `sandwich_price: int`
  - `add_cash(amount: int) -> void`
  - `try_spend(amount: int) -> bool`
  - `upgrade_level(id: String) -> int`
  - `upgrade_cost(id: String) -> int`
  - `is_upgrade_maxed(id: String) -> bool`
  - `buy_upgrade(id: String) -> bool`
  - `pad_cost(id: String) -> int`
  - `complete_pad(id: String) -> void`
  - Helpers: `is_pad_completed`, `get_pad_label`, `get_pad_paid`, `set_pad_paid`, `get_stage_number`, `get_stage_name`, `notify_stack`, `notify_order`, `save_game`, `load_game`, `reset_save`, `format_number`

### Joystick (`group "joystick"`, `scripts/ui/drag_joystick.gd`)
- `get_vector() -> Vector2` (length `<= 1.0`, deadzone `0.08`)

### UnlockPad (`scripts/pads/unlock_pad.gd`)
- `@export var pad_id: String` (`"upgrade_capacity"`, `"upgrade_speed"`)
- `@export var pad_size: float = 1.6`
- `@export var pay_duration: float = 1.2`

## Missing / Not Run
- Godot runtime verification was not executed because Godot is not installed on this machine (per contract).
- `data/economy.json` syntax and all `res://` path references in owned files were verified via Python.

## Deviations from Contract
- None. Minor additive note: `hud.gd` also listens to `"loop"` group `cash_collected(amount, world_pos)` in addition to `Game.cash_changed` (deduplicated via deferred delta flush) so floating `+N` popups appear at the 3D pickup location when available and fall back cleanly otherwise.
