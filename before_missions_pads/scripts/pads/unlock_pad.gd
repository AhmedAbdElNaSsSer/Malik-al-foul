extends Area3D

## Floor unlock pad (1.6x1.6, rotated 8 deg).
## Fills gradually while the player stands on it and pays from Game.cash.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")

const PAY_BATCH_INTERVAL: float = 0.10
const UI_REFRESH_INTERVAL: float = 0.12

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
var _total_cost_bn: Variant = 40
var _paid_bn: Variant = 0
var _pay_batch_timer: float = 0.0
var _spend_call_count: int = 0
var _visuals_dirty: bool = false
var _ui_refresh_timer: float = 0.0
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
	_pay_batch_timer = 0.0
	if not is_node_ready():
		return

	_pay_batch_timer = 0.0
	_reconfigure_cooldown = 0.9

	if Game.has_method("pad_cost_bn"):
		_total_cost_bn = Game.call("pad_cost_bn", pad_id)
	else:
		_total_cost_bn = maxi(1, Game.pad_cost(pad_id))
	if _total_cost_bn is int:
		_total_cost_bn = maxi(1, int(_total_cost_bn))
	_total_cost = _bn_to_clamped_int(_total_cost_bn, 1)

	if Game.is_pad_completed(pad_id):
		_paid_bn = _bn_clone(_total_cost_bn)
		_paid = _total_cost
		_state = State.UNLOCKED
	else:
		if Game.has_method("get_pad_paid_bn"):
			_paid_bn = Game.call("get_pad_paid_bn", pad_id)
		else:
			_paid_bn = maxi(0, Game.get_pad_paid(pad_id))
		_paid_bn = _bn_min(_total_cost_bn, _paid_bn)
		if _bn_is_zero_or_neg(_paid_bn):
			_paid_bn = 0 if _total_cost_bn is int else _bn_zero_like(_total_cost_bn)
			_state = State.LOCKED
		else:
			_state = State.FILLING
		_paid = _bn_to_clamped_int(_paid_bn, 0)

	_refresh_label_text()
	_update_visuals()


func is_unlocked() -> bool:
	return _state == State.UNLOCKED


func is_soft_gate_met() -> bool:
	return Game.is_pad_soft_gate_met(pad_id)


func get_spend_call_count() -> int:
	return _spend_call_count


func get_remaining_cost() -> int:
	return _bn_to_clamped_int(get_remaining_cost_bn(), 0)


func get_remaining_cost_bn() -> Variant:
	var rem: Variant = _bn_sub(_total_cost_bn, _paid_bn)
	if _bn_is_zero_or_neg(rem):
		return 0 if _total_cost_bn is int else _bn_zero_like(_total_cost_bn)
	return rem


func is_affordable() -> bool:
	if _state == State.UNLOCKED or not is_visible_in_tree():
		return false
	if not is_soft_gate_met():
		return false
	var remaining: Variant = get_remaining_cost_bn()
	var cash_val: Variant = _get_cash_val()
	return _bn_cmp(cash_val, remaining) >= 0 or (_state == State.FILLING and not _bn_is_zero_or_neg(cash_val))


func _physics_process(delta: float) -> void:
	if _reconfigure_cooldown > 0.0:
		_reconfigure_cooldown = maxf(0.0, _reconfigure_cooldown - delta)
		_pay_batch_timer = 0.0
		return
	if _state == State.UNLOCKED or not is_visible_in_tree():
		_pay_batch_timer = 0.0
		return
	if not is_soft_gate_met():
		_pay_batch_timer = 0.0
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
		_pay_batch_timer = 0.0
		return

	var remaining: Variant = get_remaining_cost_bn()
	if _bn_is_zero_or_neg(remaining):
		_complete()
		return

	var cash_val: Variant = _get_cash_val()
	if _bn_is_zero_or_neg(cash_val):
		_pay_batch_timer = 0.0
		return

	if _state != State.FILLING:
		_state = State.FILLING
		_update_visuals()

	_pay_batch_timer += delta
	if _pay_batch_timer < PAY_BATCH_INTERVAL:
		return

	var batch_dt: float = _pay_batch_timer
	_pay_batch_timer = 0.0
	var frac: float = clampf(batch_dt / maxf(0.2, pay_duration), 0.0, 1.0)
	var step: Variant = _bn_mul_float_ceil(_total_cost_bn, frac)
	var max_payable: Variant = _bn_min(remaining, cash_val)
	step = _bn_min(step, max_payable)
	if _bn_is_zero_or_neg(step):
		return

	if _try_spend_val(step):
		_paid_bn = _bn_min(_total_cost_bn, _bn_add(_paid_bn, step))
		_paid = _bn_to_clamped_int(_paid_bn, 0)
		_set_pad_paid_val(pad_id, _paid_bn)
		_update_visuals()
		if _bn_cmp(_paid_bn, _total_cost_bn) >= 0:
			_complete()


func _process(delta: float) -> void:
	_ui_refresh_timer += delta
	if _visuals_dirty and _ui_refresh_timer >= UI_REFRESH_INTERVAL:
		_visuals_dirty = false
		_ui_refresh_timer = 0.0
		_update_visuals()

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
	var gate_met: bool = is_soft_gate_met()
	var req_text: String = Game.get_pad_requirement_text(pad_id)
	if not gate_met and req_text.is_empty():
		req_text = "مقفل"
	if not gate_met and req_text.length() > 36:
		var parts: PackedStringArray = req_text.replace("يتطلب:", "").strip_edges().split("،")
		if parts.size() > 1:
			var tail: String = parts[parts.size() - 1].strip_edges()
			req_text = "يتطلب: %s (+%s)" % [tail, Game.format_number(parts.size() - 1)]
	if not gate_met and not req_text.is_empty():
		label_text = "%s\n(%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	elif not req_text.is_empty():
		label_text = "%s (%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	_pad_label.text = label_text
	_pad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pad_label.visible = not label_text.is_empty()
	_pad_label.add_theme_color_override("font_color", UIStyle.CREAM if gate_met else UIStyle.GREY_FILL)


func _update_visuals() -> void:
	_visuals_dirty = false
	_ui_refresh_timer = 0.0

	var progress: float = clampf(_bn_ratio(_paid_bn, _total_cost_bn), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", _state)
		_shader_mat.set_shader_parameter("progress", progress)

	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_root.visible = false
		return

	_refresh_label_text()
	var remaining: Variant = get_remaining_cost_bn()
	var gate_met: bool = is_soft_gate_met()
	var cash_val: Variant = _get_cash_val()
	var affordable: bool = gate_met and ((_bn_cmp(cash_val, remaining) >= 0) or (_state == State.FILLING and not _bn_is_zero_or_neg(cash_val)))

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
	_paid_bn = _bn_clone(_total_cost_bn)
	_paid = _total_cost
	_state = State.UNLOCKED
	_pay_batch_timer = 0.0
	_update_visuals()
	Game.complete_pad(pad_id)


func _on_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group("player"):
		_player_inside = true
		_player_ref = body


func _on_body_exited(body: Node3D) -> void:
	if body == _player_ref or (body != null and body.is_in_group("player")):
		_player_inside = false
		_pay_batch_timer = 0.0


func _on_cash_changed(_total: Variant = null) -> void:
	_visuals_dirty = true


func _on_pad_completed(id: String) -> void:
	if id == pad_id and _state != State.UNLOCKED:
		_paid_bn = _bn_clone(_total_cost_bn)
		_paid = _total_cost
		_state = State.UNLOCKED
		_pay_batch_timer = 0.0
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


# ---------------------------------------------------------------------------
# BigNumber / int duck-typed arithmetic helpers (zero compile-time dependency)
# ---------------------------------------------------------------------------

func _get_cash_val() -> Variant:
	if Game.has_method("get_cash_bn"):
		return Game.call("get_cash_bn")
	var cash_bn: Variant = Game.get("cash_bn")
	if cash_bn != null:
		return cash_bn
	return Game.cash


func _try_spend_val(amount: Variant) -> bool:
	_spend_call_count += 1
	if amount is Object and Game.has_method("try_spend_bn"):
		return bool(Game.call("try_spend_bn", amount))
	return bool(Game.call("try_spend", amount))


func _set_pad_paid_val(id: String, paid_val: Variant) -> void:
	if paid_val is Object and Game.has_method("set_pad_paid_bn"):
		Game.call("set_pad_paid_bn", id, paid_val)
	else:
		Game.set_pad_paid(id, paid_val)


func _bn_is_zero_or_neg(v: Variant) -> bool:
	if v == null:
		return true
	if v is int:
		return int(v) <= 0
	if v is float:
		return float(v) <= 0.0
	if v is Object:
		var obj := v as Object
		if obj.has_method("is_positive"):
			return not bool(obj.call("is_positive"))
		if obj.has_method("is_zero"):
			return bool(obj.call("is_zero"))
		return _bn_to_float(obj) <= 0.0
	return true


func _bn_to_float(v: Variant) -> float:
	if v == null:
		return 0.0
	if v is int or v is float:
		return float(v)
	if v is Object:
		var obj := v as Object
		if obj.has_method("to_float"):
			return float(obj.call("to_float"))
		if obj.has_method("to_double"):
			return float(obj.call("to_double"))
		if "mantissa" in obj and "exponent" in obj:
			return float(obj.get("mantissa")) * pow(10.0, float(obj.get("exponent")))
		if "m" in obj and "e" in obj:
			return float(obj.get("m")) * pow(10.0, float(obj.get("e")))
	return 0.0


func _bn_to_clamped_int(v: Variant, min_val: int) -> int:
	if v is int:
		return maxi(min_val, int(v))
	var f: float = _bn_to_float(v)
	if f >= 9000000000000000000.0:
		return 9223372036854775807
	return maxi(min_val, int(round(f)))


func _bn_clone(v: Variant) -> Variant:
	if v is int or v is float:
		return v
	if v is Object:
		var obj := v as Object
		if obj.has_method("clone"):
			return obj.call("clone")
		if obj.has_method("duplicate_bn"):
			return obj.call("duplicate_bn")
		var script_res: Variant = obj.get_script()
		if script_res is GDScript:
			if "mantissa" in obj and "exponent" in obj:
				return (script_res as GDScript).new(obj.get("mantissa"), obj.get("exponent"))
			if "m" in obj and "e" in obj:
				return (script_res as GDScript).new(obj.get("m"), obj.get("e"))
	return v


func _bn_zero_like(v: Variant) -> Variant:
	if v is Object:
		var obj := v as Object
		var script_res: Variant = obj.get_script()
		if script_res is GDScript:
			if script_res.has_method("zero"):
				return script_res.call("zero")
			return (script_res as GDScript).new(0.0, 0)
	return 0


func _bn_cmp(a: Variant, b: Variant) -> int:
	if (a is int or a is float) and (b is int or b is float):
		var fa: float = float(a)
		var fb: float = float(b)
		if a is int and b is int:
			if int(a) > int(b):
				return 1
			if int(a) < int(b):
				return -1
			return 0
		if fa > fb:
			return 1
		if fa < fb:
			return -1
		return 0
	if a is Object:
		var oa := a as Object
		var ob: Variant = b
		if oa.has_method("cmp"):
			return int(oa.call("cmp", ob))
		if oa.has_method("compare"):
			return int(oa.call("compare", ob))
		if oa.has_method("gte") and oa.has_method("lte"):
			var ge: bool = bool(oa.call("gte", ob))
			var le: bool = bool(oa.call("lte", ob))
			if ge and le:
				return 0
			return 1 if ge else -1
	var diff: float = _bn_to_float(a) - _bn_to_float(b)
	if diff > 0.0:
		return 1
	if diff < 0.0:
		return -1
	return 0


func _bn_min(a: Variant, b: Variant) -> Variant:
	return a if _bn_cmp(a, b) <= 0 else b


func _bn_add(a: Variant, b: Variant) -> Variant:
	if a is int and b is int:
		return int(a) + int(b)
	if a is Object:
		var oa := a as Object
		if oa.has_method("add"):
			return oa.call("add", b)
		if oa.has_method("plus"):
			return oa.call("plus", b)
	if b is Object:
		var ob := b as Object
		if ob.has_method("add"):
			return ob.call("add", a)
		if ob.has_method("plus"):
			return ob.call("plus", a)
	return _bn_to_float(a) + _bn_to_float(b)


func _bn_sub(a: Variant, b: Variant) -> Variant:
	if a is int and b is int:
		return maxi(0, int(a) - int(b))
	if a is Object:
		var oa := a as Object
		if oa.has_method("sub"):
			return oa.call("sub", b)
		if oa.has_method("minus"):
			return oa.call("minus", b)
		if oa.has_method("subtract"):
			return oa.call("subtract", b)
	return maxf(0.0, _bn_to_float(a) - _bn_to_float(b))


func _bn_mul_float_ceil(v: Variant, frac: float) -> Variant:
	if v is int:
		return maxi(1, int(ceil(float(v) * frac)))
	if v is Object:
		var obj := v as Object
		var res: Variant = null
		if obj.has_method("mul_float"):
			res = obj.call("mul_float", frac)
		elif obj.has_method("multiply_float"):
			res = obj.call("multiply_float", frac)
		else:
			var cloned: Variant = _bn_clone(obj)
			if cloned is Object:
				var cobj := cloned as Object
				if "mantissa" in cobj and "exponent" in cobj:
					cobj.set("mantissa", float(cobj.get("mantissa")) * frac)
					if cobj.has_method("normalize"):
						cobj.call("normalize")
					res = cobj
				elif "m" in cobj and "e" in cobj:
					cobj.set("m", float(cobj.get("m")) * frac)
					if cobj.has_method("normalize"):
						cobj.call("normalize")
					res = cobj
		if res != null:
			if res is Object:
				var robj := res as Object
				if robj.has_method("ceil"):
					return robj.call("ceil")
				if "exponent" in robj and "mantissa" in robj:
					var rexp: int = int(robj.get("exponent"))
					if rexp < 0:
						var sres: Variant = robj.get_script()
						if sres is GDScript:
							return (sres as GDScript).new(1.0, 0)
					elif rexp < 15:
						var ceiled: float = ceil(_bn_to_float(robj))
						var sres2: Variant = robj.get_script()
						if sres2 is GDScript:
							return (sres2 as GDScript).new(ceiled, 0)
			return res
	return maxi(1, int(ceil(_bn_to_float(v) * frac)))


func _bn_ratio(paid_v: Variant, total_v: Variant) -> float:
	if paid_v is int and total_v is int:
		return float(paid_v) / float(maxi(1, int(total_v)))
	if paid_v is Object and total_v is Object:
		var op := paid_v as Object
		var ot := total_v as Object
		if "mantissa" in op and "exponent" in op and "mantissa" in ot and "exponent" in ot:
			var mt: float = float(ot.get("mantissa"))
			if absf(mt) < 1e-12:
				return 1.0
			var exp_diff: int = int(op.get("exponent")) - int(ot.get("exponent"))
			if exp_diff > 12:
				return 1.0
			if exp_diff < -12:
				return 0.0
			return (float(op.get("mantissa")) / mt) * pow(10.0, float(exp_diff))
		if "m" in op and "e" in op and "m" in ot and "e" in ot:
			var mt2: float = float(ot.get("m"))
			if absf(mt2) < 1e-12:
				return 1.0
			var exp_diff2: int = int(op.get("e")) - int(ot.get("e"))
			if exp_diff2 > 12:
				return 1.0
			if exp_diff2 < -12:
				return 0.0
			return (float(op.get("m")) / mt2) * pow(10.0, float(exp_diff2))
	var tot: float = _bn_to_float(total_v)
	if tot <= 0.0:
		return 1.0
	return _bn_to_float(paid_v) / tot
