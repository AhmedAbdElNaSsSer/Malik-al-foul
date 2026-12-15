extends Control

## Modal wardrobe & customization drawer for player name, character archetype, skin tone, and outfit.
## Styled with warm Cairo tin-plaque aesthetic and SmoothScrollContainer support.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

signal closed()

var _fonts: Dictionary = {}
var _scroll: SmoothScrollScript
var _content_list: VBoxContainer
var _name_input: LineEdit
var _save_name_btn: Button

var _char_buttons: Dictionary = {}
var _skin_buttons: Dictionary = {}
var _outfit_buttons: Dictionary = {}

var _sb_card: StyleBoxFlat
var _sb_btn_idle: StyleBoxFlat
var _sb_btn_active: StyleBoxFlat
var _sb_btn_pressed: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	_refresh_from_game()


func open_drawer() -> void:
	if not visible:
		visible = true
	else:
		_refresh_from_game()


func open() -> void:
	open_drawer()


func close_drawer() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func close() -> void:
	close_drawer()


func _on_visibility_changed() -> void:
	if visible:
		if _scroll != null:
			_scroll.reset_scroll()
		_refresh_from_game()


func _init_styleboxes() -> void:
	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 2, 4)
	_sb_btn_idle = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 16, 2, 0, 2)
	_sb_btn_active = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.TEAL, 16, 4, 0, 3)
	_sb_btn_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)
	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 16, 3, 0, 4)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "تخصيص الشخصية", _fonts, close_drawer)
	var panel: PanelContainer = shell["panel"]
	panel.custom_minimum_size = Vector2(900.0, 1140.0)

	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]

	_scroll = SmoothScrollScript.new()
	_scroll.name = "CharacterScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0.0, 480.0)
	content_box.add_child(_scroll)

	_content_list = VBoxContainer.new()
	_content_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_content_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_list.add_theme_constant_override("separation", 16)
	_scroll.add_child(_content_list)

	_build_name_section()
	_build_character_section()
	_build_skin_section()
	_build_outfit_section()
	_apply_scroll_mouse_filters(_content_list)


func _build_name_section() -> void:
	var vbox := _add_section_card("اسم الشخصية")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	_save_name_btn = Button.new()
	_save_name_btn.name = "SaveNameBtn"
	_save_name_btn.custom_minimum_size = Vector2(150.0, 64.0)
	_save_name_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(_save_name_btn, _sb_btn_gold, _sb_btn_gold_pressed)
	_save_name_btn.pressed.connect(_on_save_name_pressed)
	row.add_child(_save_name_btn)

	var save_lbl := Label.new()
	save_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	save_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_lbl.text = "حفظ"
	UIStyle.style_label(save_lbl, _fonts.get("cairo"), 26, UIStyle.INK, true)
	_save_name_btn.add_child(save_lbl)

	_name_input = LineEdit.new()
	_name_input.name = "NameInput"
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.custom_minimum_size = Vector2(0.0, 64.0)
	_name_input.max_length = 20
	_name_input.placeholder_text = "اكتب اسمك..."
	_name_input.mouse_filter = Control.MOUSE_FILTER_STOP
	UIStyle.style_line_edit(_name_input, _fonts.get("cairo"), 26, UIStyle.INK)
	_name_input.text_submitted.connect(func(_new_text: String) -> void:
		_commit_player_name()
	)
	row.add_child(_name_input)


func _build_character_section() -> void:
	var vbox := _add_section_card("اختر الشخصية")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(grid)

	for preset in Game.get_character_presets():
		var char_id: String = str(preset.get("id", ""))
		var label_ar: String = str(preset.get("label", char_id))
		var primary_col: Color = preset.get("primary", UIStyle.GOLD) as Color
		var accent_col: Color = preset.get("accent", UIStyle.CREAM) as Color

		var btn := Button.new()
		btn.name = "CharBtn_%s" % char_id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 86.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _scroll != null and _scroll.should_ignore_button_press():
				return
			Game.set_player_character(char_id)
		)
		grid.add_child(btn)
		_char_buttons[char_id] = btn

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_theme_constant_override("margin_right", 14)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 12)
		margin.add_child(hbox)

		var swatch := _make_dual_swatch(primary_col, accent_col, Vector2(44.0, 44.0), 12)
		hbox.add_child(swatch)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = label_ar
		UIStyle.style_label(lbl, _fonts.get("cairo"), 24, UIStyle.INK, true)
		hbox.add_child(lbl)


func _build_skin_section() -> void:
	var vbox := _add_section_card("لون البشرة")

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	vbox.add_child(row)

	for preset in Game.get_skin_presets():
		var skin_id: String = str(preset.get("id", ""))
		var label_ar: String = str(preset.get("label", skin_id))
		var skin_col: Color = preset.get("color", Color("#C68B59")) as Color

		var btn := Button.new()
		btn.name = "SkinBtn_%s" % skin_id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 108.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _scroll != null and _scroll.should_ignore_button_press():
				return
			Game.set_player_skin(skin_id)
		)
		row.add_child(btn)
		_skin_buttons[skin_id] = btn

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var inner := VBoxContainer.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 6)
		margin.add_child(inner)

		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(40.0, 40.0)
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(skin_col, UIStyle.INK, 20, 2, 0, 0))
		inner.add_child(swatch)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = label_ar
		UIStyle.style_label(lbl, _fonts.get("cairo"), 20, UIStyle.INK, true)
		inner.add_child(lbl)


func _build_outfit_section() -> void:
	var vbox := _add_section_card("الملابس والألوان")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(grid)

	for preset in Game.get_outfit_presets():
		var outfit_id: String = str(preset.get("id", ""))
		var label_ar: String = str(preset.get("label", outfit_id))
		var robe_col: Color = preset.get("primary", UIStyle.DARK_GREEN) as Color
		var apron_col: Color = preset.get("secondary", preset.get("apron", UIStyle.CREAM)) as Color

		var btn := Button.new()
		btn.name = "OutfitBtn_%s" % outfit_id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 86.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _scroll != null and _scroll.should_ignore_button_press():
				return
			Game.set_player_outfit(outfit_id)
		)
		grid.add_child(btn)
		_outfit_buttons[outfit_id] = btn

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_theme_constant_override("margin_right", 14)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 12)
		margin.add_child(hbox)

		var swatch := _make_dual_swatch(robe_col, apron_col, Vector2(52.0, 40.0), 10)
		hbox.add_child(swatch)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = label_ar
		UIStyle.style_label(lbl, _fonts.get("cairo"), 22, UIStyle.INK, true)
		hbox.add_child(lbl)


func _add_section_card(title_ar: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _sb_card)
	_content_list.add_child(card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_bottom", 16)
	card.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	m.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_lbl.text = title_ar
	UIStyle.style_label(title_lbl, _fonts.get("cairo"), 26, UIStyle.DARK_GREEN, true)
	vbox.add_child(title_lbl)

	return vbox


func _make_dual_swatch(primary_col: Color, secondary_col: Color, swatch_size: Vector2, radius: int) -> PanelContainer:
	var outer := PanelContainer.new()
	outer.custom_minimum_size = swatch_size
	outer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(primary_col, UIStyle.INK, radius, 2, 0, 0))

	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_right", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	outer.add_child(m)

	var inner := Panel.new()
	inner.custom_minimum_size = Vector2(maxf(12.0, swatch_size.x * 0.42), maxf(12.0, swatch_size.y * 0.42))
	inner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(secondary_col, Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.45), maxi(4, radius - 4), 1, 0, 0)
	)
	m.add_child(inner)
	return outer


func _apply_scroll_mouse_filters(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			var ctrl := child as Control
			if ctrl is LineEdit:
				ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
			elif ctrl is BaseButton:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
			elif ctrl is PanelContainer or ctrl is BoxContainer or ctrl is MarginContainer or ctrl is GridContainer:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
			else:
				ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not (ctrl is BaseButton) and not (ctrl is LineEdit):
				_apply_scroll_mouse_filters(ctrl)


func _connect_game_signals() -> void:
	Game.character_customized.connect(_on_character_customized)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_drawer()


func _on_save_name_pressed() -> void:
	if _scroll != null and _scroll.should_ignore_button_press():
		return
	_commit_player_name()


func _commit_player_name() -> void:
	if _name_input == null:
		return
	Game.set_player_name(_name_input.text)
	_name_input.text = Game.player_name
	_name_input.release_focus()


func _on_character_customized(_char_id: String, _skin_id: String, _outfit_id: String, _display_name: String) -> void:
	_refresh_selections()
	if _name_input != null and not _name_input.has_focus():
		_name_input.text = Game.player_name


func _refresh_from_game() -> void:
	if _name_input != null:
		_name_input.text = Game.player_name
	_refresh_selections()


func _refresh_selections() -> void:
	_apply_selection_styles(_char_buttons, Game.player_character)
	_apply_selection_styles(_skin_buttons, Game.player_skin)
	_apply_selection_styles(_outfit_buttons, Game.player_outfit)


func _apply_selection_styles(btn_map: Dictionary, active_id: String) -> void:
	for id_key in btn_map.keys():
		var btn: Button = btn_map[id_key] as Button
		if btn == null:
			continue
		var selected: bool = (str(id_key) == active_id)
		UIStyle.apply_button_styles(
			btn,
			_sb_btn_active if selected else _sb_btn_idle,
			_sb_btn_pressed
		)
