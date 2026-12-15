extends SceneTree
## Review screenshots: stages 1, 5, 10 plus upgrades drawer. Prefix from env SHOT_PREFIX.
var _main: Node = null
var _frame := 0
var _step := 0
var _prefix := "shot"
var _stages := [1, 5, 10]

func _initialize() -> void:
	var p := OS.get_environment("SHOT_PREFIX")
	if not p.is_empty():
		_prefix = p
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("D:/game/logs/%s_%s.png" % [_prefix, name])
	print("SAVED ", name)

func _process(_d: float) -> bool:
	_frame += 1
	if _frame < 30:
		return false
	var game := root.get_node_or_null("/root/Game")
	if _step < _stages.size():
		if (_frame - 30) % 90 == 0:
			if game and game.has_method("debug_jump_to_stage"):
				game.call("debug_jump_to_stage", _stages[_step], 50000)
			_shot("stage_%02d" % _stages[_step])
			_step += 1
		return false
	if _step == _stages.size() and (_frame - 30) % 90 == 0:
		var hud := _find_hud(_main)
		if hud:
			for m in ["open_upgrades", "_open_upgrades", "toggle_upgrades", "_toggle_upgrades_drawer"]:
				if hud.has_method(m):
					hud.call(m)
					break
			var d := _find_drawer(hud)
			if d and not d.visible:
				d.visible = true
		_shot("upgrades")
		_step += 1
		return false
	if _step > _stages.size() and (_frame - 30) % 90 == 30:
		return true
	return false

func _find_hud(n: Node) -> Node:
	if n.get_script() and str(n.get_script().resource_path).ends_with("hud.gd"):
		return n
	for c in n.get_children():
		var r := _find_hud(c)
		if r:
			return r
	return null

func _find_drawer(n: Node) -> Node:
	for c in n.find_children("*", "Control", true, false):
		if c.get_script() and str(c.get_script().resource_path).ends_with("upgrades_drawer.gd"):
			return c
	return null
