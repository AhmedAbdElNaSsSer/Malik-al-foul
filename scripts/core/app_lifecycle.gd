extends Node

## Centralizes Android/desktop app lifecycle notifications in one place.
## Runs with PROCESS_MODE_ALWAYS so it stays responsive while the tree is paused.
## - Leaving app (APPLICATION_PAUSED / APPLICATION_FOCUS_OUT):
##     immediately saves, records background timestamp once, releases joystick,
##     pauses the scene tree, and shows the pause sheet (when not in main menu).
## - Returning (APPLICATION_RESUMED / APPLICATION_FOCUS_IN):
##     keeps the tree paused on the pause sheet and awards offline earnings once
##     for gaps >= 60 s via Game.on_app_resumed().
## - Close request (WM_CLOSE_REQUEST):
##     immediately saves before quitting (when not in main menu).
## - Android back (WM_GO_BACK_REQUEST):
##     delegates to HUD.handle_back_request().

var _hud: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_in_group("app_lifecycle"):
		add_to_group("app_lifecycle")


func set_hud(hud: Node) -> void:
	_hud = hud


func _get_hud() -> Node:
	if _hud != null and is_instance_valid(_hud):
		return _hud
	var parent_node := get_parent()
	if parent_node != null:
		var ui_node := parent_node.get_node_or_null("UI")
		if ui_node != null:
			_hud = ui_node
			return _hud
		if parent_node.has_method("open_pause_sheet"):
			_hud = parent_node
			return _hud
	return null


func _is_in_main_menu(hud: Node) -> bool:
	if Game.has_method("is_in_main_menu") and bool(Game.call("is_in_main_menu")):
		return true
	if hud != null and hud.has_method("get_main_menu"):
		var mm := hud.call("get_main_menu") as Control
		if mm != null and mm.visible:
			return true
	return false


func _release_joystick() -> void:
	if not is_inside_tree():
		return
	var joy := get_tree().get_first_node_in_group("joystick")
	if joy != null and joy.has_method("release_all_input"):
		joy.call("release_all_input", "app_lifecycle")


func _handle_leave_app() -> void:
	var hud := _get_hud()
	if _is_in_main_menu(hud):
		return
	Game.on_app_backgrounded()
	_release_joystick()
	if hud != null:
		var pause_sheet := hud.call("get_pause_sheet") as Control if hud.has_method("get_pause_sheet") else null
		if pause_sheet == null or not pause_sheet.visible:
			if hud.has_method("open_pause_sheet"):
				hud.call("open_pause_sheet")
		elif is_inside_tree():
			get_tree().paused = true
	elif is_inside_tree():
		get_tree().paused = true


func _handle_return_app() -> void:
	var hud := _get_hud()
	if _is_in_main_menu(hud):
		Game.on_app_resumed()
		return
	Game.on_app_resumed()


func _handle_close_request() -> void:
	var hud := _get_hud()
	if _is_in_main_menu(hud):
		return
	Game.on_app_close_requested()


func _handle_go_back_request() -> void:
	var hud := _get_hud()
	if hud != null and hud.has_method("handle_back_request"):
		hud.call("handle_back_request")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_handle_leave_app()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_handle_return_app()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_handle_close_request()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_go_back_request()
