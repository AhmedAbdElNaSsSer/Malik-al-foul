extends Area3D

## Floor unlock pad (1.6x1.6, rotated 8 deg).
## Fills gradually while the player stands on it and pays from Game.cash.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")

const CHIP_TILE_FILL_RATIO: float = 0.70
const CHIP_QUAD_Y: float = 0.07
const CHIP_VP_PADDING: int = 4
const PAD_LABEL_MAX_WIDTH: float = 190.0
const YAW_EPSILON: float = 0.0005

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
@onready var _chip_quad: MeshInstance3D = $ChipQuad
@onready var _chip_viewport: SubViewport = $ChipViewport
@onready var _chip_root: Control = $ChipViewport/ChipRoot
@onready var _cost_chip: PanelContainer = $ChipViewport/ChipRoot/CostChip
@onready var _coin_icon: CoinIcon = $ChipViewport/ChipRoot/CostChip/Margin/VBox/HBox/CoinIcon
@onready var _cost_label: Label = $ChipViewport/ChipRoot/CostChip/Margin/VBox/HBox/CostLabel
@onready var _pad_label: Label = $ChipViewport/ChipRoot/CostChip/Margin/VBox/PadLabel

var _state: int = State.LOCKED
var _total_cost: int = 40
var _paid: int = 0
var _pay_accum: float = 0.0
var _reconfigure_cooldown: float = 0.0
var _player_inside: bool = false
var _player_ref: Node3D = null
var _shader_mat: ShaderMaterial = null
var _chip_plane: PlaneMesh = null
var _chip_mat: StandardMaterial3D = null
var _fonts: Dictionary = {}

var _chip_style_affordable: StyleBoxFlat
var _chip_style_poor: StyleBoxFlat

var _was_shown: bool = false
var _yaw_initialized: bool = false
var _last_cam_yaw: float = 0.0
var _last_pad_yaw: float = 0.0
var _vp_render_frames: int = 0
var _vp_size_bumps: int = 0
var _last_vp_size: Vector2i = Vector2i.ZERO
var _last_pad_size: float = -1.0
var _last_cost_text: String = ""
var _last_pad_text: String = ""
var _last_affordable_state: int = -1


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

	_last_affordable_state = -1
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
	var should_show: bool = _state != State.UNLOCKED and is_visible_in_tree()
	if not should_show:
		if _chip_quad.visible:
			_chip_quad.visible = false
			_chip_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_vp_render_frames = 0
		_was_shown = false
		return

	if not _was_shown:
		_was_shown = true
		_chip_quad.visible = true
		_update_visuals()

	if _vp_render_frames > 0:
		var size_changed: bool = _sync_chip_viewport()
		_chip_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		_vp_render_frames -= 1
		if size_changed and _vp_render_frames == 0 and _vp_size_bumps < 2:
			_vp_render_frames = 1
			_vp_size_bumps += 1

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return

	var cam_right: Vector3 = cam.global_transform.basis.x
	var cam_yaw: float = atan2(-cam_right.z, cam_right.x)
	var pad_yaw: float = global_rotation.y
	if not _yaw_initialized or absf(cam_yaw - _last_cam_yaw) > YAW_EPSILON or absf(pad_yaw - _last_pad_yaw) > YAW_EPSILON:
		_last_cam_yaw = cam_yaw
		_last_pad_yaw = pad_yaw
		_yaw_initialized = true
		_chip_quad.global_rotation = Vector3(0.0, cam_yaw, 0.0)


func _setup_material() -> void:
	if _mesh.mesh is PlaneMesh:
		var plane := (_mesh.mesh as PlaneMesh).duplicate() as PlaneMesh
		plane.size = Vector2(pad_size, pad_size)
		_mesh.mesh = plane
	if _mesh.material_override is ShaderMaterial:
		_shader_mat = (_mesh.material_override as ShaderMaterial).duplicate()
		_mesh.material_override = _shader_mat


func _setup_chip_ui() -> void:
	_chip_viewport.disable_3d = true
	_chip_viewport.transparent_bg = true
	_chip_viewport.handle_input_locally = false
	_chip_viewport.gui_disable_input = true
	_chip_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	if _chip_quad.mesh is PlaneMesh:
		_chip_plane = (_chip_quad.mesh as PlaneMesh).duplicate() as PlaneMesh
	else:
		_chip_plane = PlaneMesh.new()
	_chip_quad.mesh = _chip_plane

	if _chip_quad.material_override is StandardMaterial3D:
		_chip_mat = (_chip_quad.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		_chip_mat = StandardMaterial3D.new()
	_chip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_chip_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_chip_mat.no_depth_test = false
	_chip_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_chip_mat.render_priority = 0
	_chip_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_chip_mat.albedo_texture = _chip_viewport.get_texture()
	_chip_quad.material_override = _chip_mat
	_chip_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chip_quad.position = Vector3(0.0, CHIP_QUAD_Y, 0.0)

	_chip_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var cairo: Font = _fonts.get("cairo")
	var inter: Font = _fonts.get("inter")

	_chip_style_affordable = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 24, 3, 1, 2)
	_chip_style_poor = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 24, 3, 1, 2)

	UIStyle.style_label(_cost_label, inter, 28, UIStyle.INK, false)
	UIStyle.style_label(_pad_label, cairo, 22, UIStyle.INK, false)
	_pad_label.add_theme_constant_override("line_spacing", -4)
	_pad_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pad_label.max_lines_visible = 2
	_pad_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _build_pad_label_text() -> String:
	var label_text: String = Game.get_pad_label(pad_id)
	var req_text: String = Game.get_pad_requirement_text(pad_id)
	if not req_text.is_empty():
		label_text = "%s (%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	return label_text


func _apply_label_text(label_text: String) -> void:
	_pad_label.text = label_text
	var has_text: bool = not label_text.is_empty()
	_pad_label.visible = has_text
	if has_text:
		var target_w: float = PAD_LABEL_MAX_WIDTH
		var font: Font = _pad_label.get_theme_font("font")
		if font != null:
			var font_size: int = _pad_label.get_theme_font_size("font_size")
			var line_w: float = font.get_string_size(
				label_text,
				HORIZONTAL_ALIGNMENT_CENTER,
				-1.0,
				font_size
			).x
			target_w = clampf(ceilf(line_w + 12.0), 1.0, PAD_LABEL_MAX_WIDTH)
		_pad_label.custom_minimum_size.x = target_w


func _sync_chip_viewport() -> bool:
	_chip_root.reset_size()
	var min_size: Vector2 = _chip_root.get_combined_minimum_size()
	var content_w: float = maxf(1.0, ceilf(min_size.x))
	var content_h: float = maxf(1.0, ceilf(min_size.y))
	_chip_root.position = Vector2(float(CHIP_VP_PADDING), float(CHIP_VP_PADDING))
	_chip_root.size = Vector2(content_w, content_h)

	var vp_w: int = maxi(2, int(content_w) + CHIP_VP_PADDING * 2)
	var vp_h: int = maxi(2, int(content_h) + CHIP_VP_PADDING * 2)
	var vp_size := Vector2i(vp_w, vp_h)
	var size_changed: bool = _chip_viewport.size != vp_size
	if size_changed:
		_chip_viewport.size = vp_size

	if _last_vp_size != vp_size or not is_equal_approx(_last_pad_size, pad_size):
		_last_vp_size = vp_size
		_last_pad_size = pad_size
		var max_dim: float = maxf(float(vp_size.x), float(vp_size.y))
		var scale_world: float = (pad_size * CHIP_TILE_FILL_RATIO) / max_dim
		_chip_plane.size = Vector2(float(vp_size.x) * scale_world, float(vp_size.y) * scale_world)

	return size_changed


func _request_chip_redraw() -> void:
	_sync_chip_viewport()
	_vp_render_frames = 2
	_vp_size_bumps = 0
	_chip_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _update_visuals() -> void:
	var progress: float = clampf(float(_paid) / float(maxi(1, _total_cost)), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", _state)
		_shader_mat.set_shader_parameter("progress", progress)

	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_quad.visible = false
		_chip_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vp_render_frames = 0
		_was_shown = false
		return

	_chip_quad.visible = true
	_was_shown = true

	var label_text: String = _build_pad_label_text()
	var remaining: int = maxi(0, _total_cost - _paid)
	var cost_text: String = Game.format_number(remaining)
	var gate_met: bool = Game.is_pad_soft_gate_met(pad_id)
	var affordable: bool = gate_met and ((Game.cash >= remaining) or (_state == State.FILLING and Game.cash > 0))
	var aff_state: int = 1 if affordable else 0

	var dirty: bool = _last_affordable_state == -1
	if dirty or label_text != _last_pad_text:
		_apply_label_text(label_text)
		_last_pad_text = label_text
		dirty = true

	if dirty or cost_text != _last_cost_text:
		_cost_label.text = cost_text
		_last_cost_text = cost_text
		dirty = true

	if aff_state != _last_affordable_state:
		_last_affordable_state = aff_state
		_coin_icon.affordable = affordable
		_cost_chip.add_theme_stylebox_override(
			"panel",
			_chip_style_affordable if affordable else _chip_style_poor
		)
		var text_color: Color = UIStyle.INK if affordable else UIStyle.GREY_INK
		_cost_label.add_theme_color_override("font_color", text_color)
		_pad_label.add_theme_color_override("font_color", text_color)
		dirty = true

	if dirty:
		_request_chip_redraw()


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
