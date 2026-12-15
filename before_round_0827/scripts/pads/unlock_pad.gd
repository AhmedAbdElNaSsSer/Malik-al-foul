extends Area3D

## Floor unlock pad (1.6x1.6, rotated 8 deg).
## Fills gradually while the player stands on it and pays from Game.cash.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")

enum State {
	LOCKED = 0,
	FILLING = 1,
	UNLOCKED = 2,
}

@export var pad_id: String = "upgrade_capacity"
@export var pad_size: float = 1.6
@export var interact_radius: float = 1.55
@export var pay_duration: float = 1.0

@onready var _mesh: MeshInstance3D = $TileMesh
@onready var _chip_layer: CanvasLayer = $ChipLayer
@onready var _chip_root: Control = $ChipLayer/ChipRoot
@onready var _cost_chip: PanelContainer = $ChipLayer/ChipRoot/CostChip
@onready var _coin_icon: CoinIcon = $ChipLayer/ChipRoot/CostChip/Margin/HBox/CoinIcon
@onready var _cost_label: Label = $ChipLayer/ChipRoot/CostChip/Margin/HBox/CostLabel
@onready var _pad_label: Label = $ChipLayer/ChipRoot/PadLabel

var _state: int = State.LOCKED
var _total_cost: int = 40
var _paid: int = 0
var _pay_accum: float = 0.0
var _reconfigure_cooldown: float = 0.0
var _player_inside: bool = false
var _player_ref: Node3D = null
var _shader_mat: ShaderMaterial = null
var _fonts: Dictionary = {}

var _chip_style_affordable: StyleBoxFlat
var _chip_style_poor: StyleBoxFlat


func _ready() -> void:
	if not is_in_group("unlock_pad"):
		add_to_group("unlock_pad")

	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 0xFFFFFFFF

	_fonts = UIStyle.get_fonts()
	_setup_material()
	_setup_chip_ui()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	Game.cash_changed.connect(_on_cash_changed)
	Game.pad_completed.connect(_on_pad_completed)
	Game.upgrade_changed.connect(_on_progression_changed)
	Game.station_upgraded.connect(_on_progression_changed)
	Game.helper_unlocked.connect(_on_progression_changed)

	reconfigure(pad_id)


func reconfigure(new_pad_id: String) -> void:
	pad_id = new_pad_id
	_pay_accum = 0.0
	if not is_node_ready():
		return

	_pay_accum = 0.0
	_reconfigure_cooldown = 0.9
	_total_cost = maxi(1, Game.pad_cost(pad_id))
	if Game.is_pad_completed(pad_id):
		_paid = _total_cost
		_state = State.UNLOCKED
	else:
		_paid = clampi(Game.get_pad_paid(pad_id), 0, _total_cost)
		_state = State.FILLING if _paid > 0 else State.LOCKED

	_refresh_label_text()
	_update_visuals()


func is_unlocked() -> bool:
	return _state == State.UNLOCKED


func get_remaining_cost() -> int:
	return maxi(0, _total_cost - _paid)


func is_affordable() -> bool:
	if _state == State.UNLOCKED or not is_visible_in_tree():
		return false
	if not Game.is_pad_soft_gate_met(pad_id):
		return false
	var remaining: int = get_remaining_cost()
	return Game.cash >= remaining or (_state == State.FILLING and Game.cash > 0)


func _physics_process(delta: float) -> void:
	if _reconfigure_cooldown > 0.0:
		_reconfigure_cooldown = maxf(0.0, _reconfigure_cooldown - delta)
		_pay_accum = 0.0
		return
	if _state == State.UNLOCKED or not is_visible_in_tree():
		return
	if not Game.is_pad_soft_gate_met(pad_id):
		_pay_accum = 0.0
		return

	# Distance fallback ensures reliable pad activation even if Area3D overlap misses
	var p := _get_player()
	var near_pad := _player_inside
	if p != null:
		var dx := p.global_position.x - global_position.x
		var dz := p.global_position.z - global_position.z
		if dx * dx + dz * dz <= interact_radius * interact_radius:
			near_pad = true

	if not near_pad:
		_pay_accum = 0.0
		return

	var remaining: int = maxi(0, _total_cost - _paid)
	if remaining <= 0:
		_complete()
		return
	if Game.cash <= 0:
		_pay_accum = 0.0
		return

	if _state != State.FILLING:
		_state = State.FILLING
		_update_visuals()

	var rate: float = maxf(30.0, float(_total_cost) / maxf(0.2, pay_duration))
	_pay_accum += rate * delta
	var step: int = mini(int(_pay_accum), mini(remaining, Game.cash))
	if step > 0 and Game.try_spend(step):
		_paid += step
		_pay_accum -= float(step)
		Game.set_pad_paid(pad_id, _paid)
		_update_visuals()
		if _paid >= _total_cost:
			_complete()


func _process(_delta: float) -> void:
	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_root.visible = false
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_chip_root.visible = false
		return

	var world_pos := global_position + Vector3(0.0, 0.25, 0.0)
	if cam.is_position_behind(world_pos):
		_chip_root.visible = false
		return

	_chip_root.visible = true
	_chip_root.position = cam.unproject_position(world_pos)


func _setup_material() -> void:
	if _mesh.mesh is PlaneMesh:
		var plane := (_mesh.mesh as PlaneMesh).duplicate() as PlaneMesh
		plane.size = Vector2(pad_size, pad_size)
		_mesh.mesh = plane
	if _mesh.material_override is ShaderMaterial:
		_shader_mat = (_mesh.material_override as ShaderMaterial).duplicate()
		_mesh.material_override = _shader_mat


func _setup_chip_ui() -> void:
	_chip_layer.layer = 0
	_chip_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var cairo: Font = _fonts.get("cairo")
	var inter: Font = _fonts.get("inter")

	_chip_style_affordable = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 42, 4, 2, 4)
	_chip_style_poor = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 42, 4, 2, 4)

	UIStyle.style_label(_cost_label, inter, 36, UIStyle.INK, false)
	UIStyle.style_label(_pad_label, cairo, 26, UIStyle.CREAM, true)
	_pad_label.add_theme_color_override("font_outline_color", UIStyle.INK)
	_pad_label.add_theme_constant_override("outline_size", 7)
	_refresh_label_text()


func _refresh_label_text() -> void:
	var label_text: String = Game.get_pad_label(pad_id)
	var req_text: String = Game.get_pad_requirement_text(pad_id)
	if not req_text.is_empty():
		label_text = "%s (%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	_pad_label.text = label_text
	_pad_label.visible = not label_text.is_empty()


func _update_visuals() -> void:
	var progress: float = clampf(float(_paid) / float(maxi(1, _total_cost)), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", _state)
		_shader_mat.set_shader_parameter("progress", progress)

	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_root.visible = false
		return

	_refresh_label_text()
	var remaining: int = maxi(0, _total_cost - _paid)
	var gate_met: bool = Game.is_pad_soft_gate_met(pad_id)
	var affordable: bool = gate_met and ((Game.cash >= remaining) or (_state == State.FILLING and Game.cash > 0))

	_cost_label.text = Game.format_number(remaining)
	_coin_icon.affordable = affordable
	_cost_chip.add_theme_stylebox_override(
		"panel",
		_chip_style_affordable if affordable else _chip_style_poor
	)
	_cost_label.add_theme_color_override(
		"font_color",
		UIStyle.INK if affordable else UIStyle.GREY_INK
	)


func _complete() -> void:
	if _state == State.UNLOCKED:
		return
	_paid = _total_cost
	_state = State.UNLOCKED
	_update_visuals()
	Game.complete_pad(pad_id)


func _on_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group("player"):
		_player_inside = true
		_player_ref = body


func _on_body_exited(body: Node3D) -> void:
	if body == _player_ref or (body != null and body.is_in_group("player")):
		_player_inside = false
		_pay_accum = 0.0


func _on_cash_changed(_total: int) -> void:
	_update_visuals()


func _on_pad_completed(id: String) -> void:
	if id == pad_id and _state != State.UNLOCKED:
		_paid = _total_cost
		_state = State.UNLOCKED
		_update_visuals()


func _on_progression_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_update_visuals()


func _get_player() -> Node3D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("player")
	if node is Node3D:
		_player_ref = node as Node3D
	return _player_ref
