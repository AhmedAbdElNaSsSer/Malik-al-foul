extends Area3D

## Floor unlock pad (1.6x1.6, rotated 8 deg).
## Fills gradually while the player stands on it and pays from Game.cash.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")

const CHIP_TILE_FILL_RATIO: float = 0.88
const CHIP_SCALE_MIN: float = 0.35
const CHIP_SCALE_MAX: float = 1.0
const PAD_LABEL_MAX_WIDTH: float = 190.0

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
@onready var _chip_margin: MarginContainer = $ChipLayer/ChipRoot/CostChip/Margin
@onready var _coin_icon: CoinIcon = $ChipLayer/ChipRoot/CostChip/Margin/VBox/HBox/CoinIcon
@onready var _cost_label: Label = $ChipLayer/ChipRoot/CostChip/Margin/VBox/HBox/CostLabel
@onready var _pad_label: Label = $ChipLayer/ChipRoot/CostChip/Margin/VBox/PadLabel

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
var _chip_style_ground: StyleBoxEmpty
var _chip_fill: float = CHIP_TILE_FILL_RATIO
var _bold_fonts: Dictionary = {}
var _fitted_px: int = -1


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

	if not visible:
		_chip_layer.visible = false
		_chip_root.visible = false
		monitoring = false
		set_physics_process(false)
		set_process(false)
		return
	reconfigure(pad_id)


func reconfigure(new_pad_id: String) -> void:
	pad_id = new_pad_id
	_pay_accum = 0.0
	if not is_node_ready():
		return

	_pay_accum = 0.0
	_fitted_px = -1
	_reconfigure_cooldown = 0.9
	_total_cost = maxi(1, Game.pad_cost(pad_id))
	if Game.is_pad_completed(pad_id):
		_paid = _total_cost
		_state = State.UNLOCKED
	else:
		_paid = clampi(Game.get_pad_paid(pad_id), 0, _total_cost)
		_state = State.FILLING if _paid > 0 else State.LOCKED

	_apply_label_metrics()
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
		_chip_layer.visible = false
		_chip_root.visible = false
		return
	_chip_layer.visible = true

	# Stage 1 sidewalk names are drawn on the diamond, with no plaque.
	# The font fills the cream; scale only shrinks the block if it would leave the tile.
	if _is_stage1_sidewalk_pad():
		_present_on_diamond()
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_chip_root.visible = false
		return

	var xform := _mesh.global_transform
	var world_center := xform.origin
	if cam.is_position_behind(world_center):
		_chip_root.visible = false
		return

	_chip_root.visible = true

	var min_size := _chip_root.get_combined_minimum_size()
	if not _chip_root.size.is_equal_approx(min_size):
		_chip_root.size = min_size

	var block_size := _chip_root.size
	var half_block := block_size * 0.5
	var screen_center := cam.unproject_position(world_center)

	var half_pad := pad_size * 0.5
	var half_x := xform.basis.x * half_pad
	var half_z := xform.basis.z * half_pad
	var world_left := world_center - half_x
	var world_right := world_center + half_x
	var world_top := world_center - half_z
	var world_bottom := world_center + half_z

	var fit_scale := CHIP_SCALE_MAX
	if (
		not cam.is_position_behind(world_left)
		and not cam.is_position_behind(world_right)
		and not cam.is_position_behind(world_top)
		and not cam.is_position_behind(world_bottom)
	):
		var p_left := cam.unproject_position(world_left)
		var p_right := cam.unproject_position(world_right)
		var p_top := cam.unproject_position(world_top)
		var p_bottom := cam.unproject_position(world_bottom)
		screen_center = (p_left + p_right + p_top + p_bottom) * 0.25
		var u := (p_right - p_left) * 0.5
		var v := (p_bottom - p_top) * 0.5
		var abs_det := absf(u.x * v.y - u.y * v.x)
		if abs_det > 1.0:
			var a_norm := (absf(v.y) * half_block.x + absf(v.x) * half_block.y) / abs_det
			var b_norm := (absf(u.y) * half_block.x + absf(u.x) * half_block.y) / abs_det
			var max_norm := maxf(a_norm, b_norm)
			if max_norm > 0.0001:
				fit_scale = clampf(_chip_fill / max_norm, CHIP_SCALE_MIN, CHIP_SCALE_MAX)
		else:
			fit_scale = CHIP_SCALE_MIN

	_chip_root.pivot_offset = half_block
	_chip_root.position = screen_center - half_block
	_chip_root.scale = Vector2(fit_scale, fit_scale)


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

	_chip_style_affordable = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 24, 3, 1, 2)
	_chip_style_poor = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 24, 3, 1, 2)

	_apply_label_metrics()
	_refresh_label_text()


func _is_stage1_sidewalk_pad() -> bool:
	return (
		pad_id == "upgrade_bakery_speed"
		or pad_id == "upgrade_production_speed"
		or pad_id == "upgrade_capacity"
	)


func _bold_variation(base: Font) -> Font:
	if base == null:
		return base
	var key := base.get_instance_id()
	if _bold_fonts.has(key):
		return _bold_fonts[key] as Font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.set_variation_opentype({"wght": 700})
	_bold_fonts[key] = fv
	return fv


func _present_on_diamond() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_chip_root.visible = false
		return
	var xform := _mesh.global_transform
	var world_center := xform.origin
	if cam.is_position_behind(world_center):
		_chip_root.visible = false
		return
	var half := pad_size * 0.5
	var half_x := xform.basis.x * half
	var half_z := xform.basis.z * half
	var min_p := Vector2(1.0e9, 1.0e9)
	var max_p := Vector2(-1.0e9, -1.0e9)
	for corner in [
		world_center - half_x - half_z,
		world_center + half_x - half_z,
		world_center - half_x + half_z,
		world_center + half_x + half_z,
	]:
		if cam.is_position_behind(corner):
			_chip_root.visible = false
			return
		var p := cam.unproject_position(corner)
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)
	# Fill the cream. The longest name meets the lower edge of its diamond.
	var avail := (max_p - min_p) * 0.80
	var screen_center := (min_p + max_p) * 0.5
	_fit_diamond_fonts(avail)
	var min_size := _chip_root.get_combined_minimum_size()
	if min_size.x < 2.0 or min_size.y < 2.0:
		_chip_root.visible = false
		return
	if not _chip_root.size.is_equal_approx(min_size):
		_chip_root.size = min_size
	var fit := minf(avail.x / min_size.x, avail.y / min_size.y)
	fit = clampf(fit, 0.45, 1.0)
	_chip_root.pivot_offset = min_size * 0.5
	_chip_root.position = screen_center - min_size * 0.5
	_chip_root.scale = Vector2(fit, fit)
	_chip_root.visible = true


func _fit_diamond_fonts(avail: Vector2) -> void:
	if avail.x < 8.0 or avail.y < 8.0 or _fonts.is_empty():
		return
	var cairo: Font = _bold_variation(_fonts.get("cairo"))
	var text := _pad_label.text
	if cairo == null or text.is_empty():
		return
	var probe := 32
	var width := cairo.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, probe).x
	if width < 1.0:
		return
	var by_width := probe * avail.x / width
	var by_height := avail.y / 2.15
	var name_size := int(floor(clampf(minf(by_width, by_height), 8.0, 48.0)))
	if name_size == _fitted_px:
		return
	_fitted_px = name_size
	var cost_size := maxi(8, int(round(float(name_size) * 0.92)))
	var inter: Font = _bold_variation(_fonts.get("inter"))
	UIStyle.style_label(_cost_label, inter, cost_size, UIStyle.INK, false)
	UIStyle.style_label(_pad_label, cairo, name_size, UIStyle.INK, false)
	_pad_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pad_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_pad_label.max_lines_visible = 1
	_coin_icon.custom_minimum_size = Vector2(cost_size, cost_size)
	_refresh_label_text()


func _apply_label_metrics() -> void:
	if _pad_label == null or _fonts.is_empty():
		return
	var on_ground := _is_stage1_sidewalk_pad()
	var cairo: Font = _fonts.get("cairo")
	var inter: Font = _fonts.get("inter")
	if on_ground:
		cairo = _bold_variation(cairo)
		inter = _bold_variation(inter)
	# Stage 1 sizes are replaced each frame by the diamond fit. These are the
	# other pads' sizes, and a fallback before the first fit.
	var name_size := 22
	var cost_size := 28
	if on_ground:
		name_size = 20
		cost_size = 18
	var margin_x := 2 if on_ground else 15
	var margin_y := 0 if on_ground else 8
	UIStyle.style_label(_cost_label, inter, cost_size, UIStyle.INK, false)
	UIStyle.style_label(_pad_label, cairo, name_size, UIStyle.INK, false)
	_pad_label.add_theme_constant_override("line_spacing", -2 if on_ground else -4)
	_pad_label.autowrap_mode = TextServer.AUTOWRAP_OFF if on_ground else TextServer.AUTOWRAP_WORD_SMART
	_pad_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if on_ground else TextServer.OVERRUN_TRIM_ELLIPSIS
	_pad_label.max_lines_visible = 1 if on_ground else 2
	_chip_margin.add_theme_constant_override("margin_left", margin_x)
	_chip_margin.add_theme_constant_override("margin_right", margin_x)
	_chip_margin.add_theme_constant_override("margin_top", margin_y)
	_chip_margin.add_theme_constant_override("margin_bottom", margin_y)
	var row := _chip_margin.get_node_or_null("VBox/HBox") as HBoxContainer
	if row != null:
		row.add_theme_constant_override("separation", 4 if on_ground else 8)
	var stack := _chip_margin.get_node_or_null("VBox") as VBoxContainer
	if stack != null:
		stack.add_theme_constant_override("separation", 0 if on_ground else 1)
	_coin_icon.custom_minimum_size = Vector2(40, 40) if on_ground else Vector2(34, 34)
	_cost_chip.custom_minimum_size = Vector2.ZERO if on_ground else Vector2(136, 60)
	_chip_fill = CHIP_TILE_FILL_RATIO


func _refresh_label_text() -> void:
	var label_text: String = Game.get_pad_label(pad_id)
	var req_text: String = Game.get_pad_requirement_text(pad_id)
	if not req_text.is_empty():
		label_text = "%s (%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	_pad_label.text = label_text
	var has_text: bool = not label_text.is_empty()
	_pad_label.visible = has_text
	if has_text:
		var width_cap := 2000.0 if _is_stage1_sidewalk_pad() else PAD_LABEL_MAX_WIDTH
		var target_w: float = width_cap
		var font: Font = _pad_label.get_theme_font("font")
		if font != null:
			var font_size: int = _pad_label.get_theme_font_size("font_size")
			var line_w := 0.0
			for line in label_text.split("\n", false):
				line_w = maxf(line_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, -1.0, font_size).x)
			target_w = clampf(ceilf(line_w + 6.0), 1.0, width_cap)
		_pad_label.custom_minimum_size.x = target_w
	_chip_root.reset_size()


func _update_visuals() -> void:
	var progress: float = clampf(float(_paid) / float(maxi(1, _total_cost)), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", _state)
		_shader_mat.set_shader_parameter("progress", progress)

	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_layer.visible = false
		_chip_root.visible = false
		return
	_chip_layer.visible = true

	_refresh_label_text()
	var remaining: int = maxi(0, _total_cost - _paid)
	var gate_met: bool = Game.is_pad_soft_gate_met(pad_id)
	var affordable: bool = gate_met and ((Game.cash >= remaining) or (_state == State.FILLING and Game.cash > 0))

	_cost_label.text = Game.format_number(remaining)
	_coin_icon.affordable = affordable
	if _is_stage1_sidewalk_pad():
		if _chip_style_ground == null:
			_chip_style_ground = StyleBoxEmpty.new()
		_cost_chip.add_theme_stylebox_override("panel", _chip_style_ground)
	else:
		_cost_chip.add_theme_stylebox_override(
			"panel",
			_chip_style_affordable if affordable else _chip_style_poor
		)
	# Stage 1 sidewalk names stay dark even before the player can pay, so the
	# words remain readable on the cream diamond in the opening shot.
	var text_color: Color = UIStyle.INK if (affordable or _is_stage1_sidewalk_pad()) else UIStyle.GREY_INK
	_cost_label.add_theme_color_override("font_color", text_color)
	_pad_label.add_theme_color_override("font_color", text_color)
	_chip_root.reset_size()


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
