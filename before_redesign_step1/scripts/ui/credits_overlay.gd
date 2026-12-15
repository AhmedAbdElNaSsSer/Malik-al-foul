extends Control

## Placeholder Credits screen ("الحقوق") using existing UIStyle helpers.
## Loads res://assets/CREDITS.txt if present; otherwise displays clean Arabic placeholder entries.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

const CREDITS_TXT_PATH := "res://assets/CREDITS.txt"

signal closed()

var _fonts: Dictionary = {}
var _panel: PanelContainer
var _credits_text_lbl: Label
var _back_btn: Button
var _close_btn: Button


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_build_ui()
	_reload_credits_content()


func open_credits() -> void:
	_reload_credits_content()
	visible = true


func close_credits() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func get_back_button() -> Button:
	return _back_btn


func get_close_button() -> Button:
	return _close_btn


func get_credits_text() -> String:
	return _credits_text_lbl.text if _credits_text_lbl != null else ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_credits()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close_credits()


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "الحقوق", _fonts, close_credits)
	_panel = shell["panel"]
	_panel.custom_minimum_size = Vector2(900.0, 1080.0)
	_close_btn = shell["close_btn"]

	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]
	content_box.add_theme_constant_override("separation", 18)

	# Game title header card
	var title_card := PanelContainer.new()
	title_card.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 20, 3, 2, 4))
	content_box.add_child(title_card)

	var t_margin := MarginContainer.new()
	t_margin.add_theme_constant_override("margin_left", 20)
	t_margin.add_theme_constant_override("margin_top", 18)
	t_margin.add_theme_constant_override("margin_right", 20)
	t_margin.add_theme_constant_override("margin_bottom", 18)
	title_card.add_child(t_margin)

	var t_vbox := VBoxContainer.new()
	t_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	t_vbox.add_theme_constant_override("separation", 4)
	t_margin.add_child(t_vbox)

	var game_title := Label.new()
	game_title.text = "ملك الفول"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(game_title, _fonts.get("lalezar"), 54, UIStyle.SIGN_YELLOW, true)
	t_vbox.add_child(game_title)

	var sub_title := Label.new()
	sub_title.text = "قائمة الحقوق والإسناد"
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(sub_title, _fonts.get("cairo"), 26, UIStyle.CREAM, true)
	t_vbox.add_child(sub_title)

	# Scrollable credits body card
	var body_card := PanelContainer.new()
	body_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_card.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 0, 2))
	content_box.add_child(body_card)

	var b_margin := MarginContainer.new()
	b_margin.add_theme_constant_override("margin_left", 24)
	b_margin.add_theme_constant_override("margin_top", 22)
	b_margin.add_theme_constant_override("margin_right", 24)
	b_margin.add_theme_constant_override("margin_bottom", 22)
	body_card.add_child(b_margin)

	var scroll: ScrollContainer = SmoothScrollScript.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b_margin.add_child(scroll)

	var list_vbox := VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 14)
	scroll.add_child(list_vbox)

	_credits_text_lbl = Label.new()
	_credits_text_lbl.name = "CreditsBodyLabel"
	_credits_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.style_label(_credits_text_lbl, _fonts.get("cairo"), 28, UIStyle.INK, true)
	list_vbox.add_child(_credits_text_lbl)

	# Back button
	_back_btn = Button.new()
	_back_btn.name = "CreditsBackBtn"
	_back_btn.custom_minimum_size = Vector2(0.0, 96.0)
	_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_back_btn,
		UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 20, 4, 2, 5),
		UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 20, 4, 0, 2)
	)
	_back_btn.pressed.connect(close_credits)
	content_box.add_child(_back_btn)

	var back_lbl := Label.new()
	back_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_lbl.text = "رجوع"
	UIStyle.style_label(back_lbl, _fonts.get("cairo"), 34, UIStyle.INK, true)
	_back_btn.add_child(back_lbl)


func _reload_credits_content() -> void:
	if _credits_text_lbl == null:
		return
	if FileAccess.file_exists(CREDITS_TXT_PATH):
		var file := FileAccess.open(CREDITS_TXT_PATH, FileAccess.READ)
		if file != null:
			var content: String = file.get_as_text().strip_edges()
			if not content.is_empty():
				_credits_text_lbl.text = content
				return

	_credits_text_lbl.text = (
		"ملك الفول\n\n"
		+ "الحقوق هتتضاف هنا.\n\n"
		+ "الخطوط المستخدمة:\n"
		+ "- Lalezar\n"
		+ "- Cairo\n"
		+ "- Inter\n\n"
		+ "حقوق الأصول والملفات الفنية والصوتية سيتم إضافتها لاحقاً."
	)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			close_credits()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			accept_event()
			close_credits()
