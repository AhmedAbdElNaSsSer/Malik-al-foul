extends Control

## In-game pause / menu modal opened from the HUD ☰ button.
## Pauses the tree while open; «القائمة الرئيسية» saves and opens the main menu overlay,
## «لعبة جديدة» asks for confirmation before resetting progress.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const MenuWidgets := preload("res://scripts/ui/menu_widgets.gd")
const ConfirmDialogScript := preload("res://scripts/ui/confirm_dialog.gd")
const SpeakerIconScript := preload("res://scripts/ui/speaker_icon.gd")

const SOUND_OPEN_TEXT := "الصوت: مفتوح"
const SOUND_MUTED_TEXT := "الصوت: مقفول"

var _fonts: Dictionary = {}
var _content: VBoxContainer
var _resume_btn: Button
var _main_menu_btn: Button
var _new_game_btn: Button
var _sound_btn: Button
var _sound_label: Label
var _sound_icon: Control
var _confirm: Control
var _built: bool = false


func _ready() -> void:
	name = "PauseMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fonts = UIStyle.get_fonts()
	_build()
	Game.sound_changed.connect(_on_sound_changed)
	_refresh_sound()


func _build() -> void:
	if _built:
		return
	_built = true
	var frame := MenuWidgets.build_modal(self, "القائمة", 840.0, close_menu)
	_content = frame["content"]
	_content.add_theme_constant_override("separation", 18)

	_resume_btn = MenuWidgets.make_text_button("متابعة اللعب", _fonts.get("lalezar"), 46, Color("#3E9B4F"), UIStyle.CREAM, 122.0, 24, 8)
	_resume_btn.name = "ResumeButton"
	_resume_btn.pressed.connect(close_menu)
	_content.add_child(_resume_btn)

	_main_menu_btn = MenuWidgets.make_text_button("القائمة الرئيسية", _fonts.get("lalezar"), 44, UIStyle.TEAL, UIStyle.CREAM, 116.0, 24, 0)
	_main_menu_btn.name = "MainMenuButton"
	_main_menu_btn.pressed.connect(_on_main_menu_pressed)
	_content.add_child(_main_menu_btn)

	_new_game_btn = MenuWidgets.make_text_button("لعبة جديدة", _fonts.get("lalezar"), 44, UIStyle.GOLD, UIStyle.INK, 116.0, 24, 0)
	_new_game_btn.name = "PauseNewGameButton"
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	_content.add_child(_new_game_btn)

	_sound_icon = SpeakerIconScript.new()
	_sound_icon.name = "SpeakerIcon"
	var sound_row := MenuWidgets.make_icon_button(
		SOUND_OPEN_TEXT, _fonts.get("cairo"), 32, UIStyle.DARK_GREEN, UIStyle.CREAM, 104.0, 22, _sound_icon, 52.0
	)
	_sound_btn = sound_row["button"]
	_sound_label = sound_row["label"]
	_sound_btn.name = "PauseSoundButton"
	_sound_btn.pressed.connect(_on_sound_pressed)
	_content.add_child(_sound_btn)

	_confirm = ConfirmDialogScript.new()
	_confirm.name = "ConfirmDialog"
	add_child(_confirm)
	_confirm.confirmed.connect(_begin_new_game)


func open_menu() -> void:
	_confirm.close()
	_refresh_sound()
	visible = true
	var joystick := get_tree().get_first_node_in_group("joystick")
	if joystick != null and joystick.has_method("set_input_blocked"):
		joystick.call("set_input_blocked", true)
	get_tree().paused = true


func close_menu() -> void:
	if _confirm != null:
		_confirm.close()
	visible = false
	get_tree().paused = false
	var joystick := get_tree().get_first_node_in_group("joystick")
	if joystick != null and joystick.has_method("set_input_blocked"):
		joystick.call("set_input_blocked", false)


func close_drawer() -> void:
	## HUD modal registry compatibility (close_all_modals).
	close_menu()


func is_open() -> bool:
	return visible


func _on_main_menu_pressed() -> void:
	close_menu()
	Game.save_game()
	var main_menu := get_tree().get_first_node_in_group("main_menu")
	if main_menu != null and main_menu.has_method("open_menu"):
		main_menu.call("open_menu")


func _on_new_game_pressed() -> void:
	if Game.has_progress():
		_confirm.open()
	else:
		_begin_new_game()


func _begin_new_game() -> void:
	close_menu()
	Game.start_new_game()


func _on_sound_pressed() -> void:
	Game.toggle_sound()


func _on_sound_changed(_enabled: bool) -> void:
	_refresh_sound()


func _refresh_sound() -> void:
	if _sound_label == null or _sound_icon == null:
		return
	var enabled: bool = Game.sound_enabled
	_sound_label.text = SOUND_OPEN_TEXT if enabled else SOUND_MUTED_TEXT
	_sound_icon.muted = not enabled
