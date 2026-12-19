extends PanelContainer
## Shared by the top HUD and NextStageCard. The stack badge remains inventory only.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

var _count := Label.new()
var _bar := ProgressBar.new()


func _ready() -> void:
	name = "StageProgressPanel"
	mouse_filter = MOUSE_FILTER_IGNORE
	var panel := UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 22, 2, 0, 0)
	panel.content_margin_left = 18
	panel.content_margin_right = 18
	add_theme_stylebox_override("panel", panel)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var fonts := UIStyle.get_fonts()
	UIStyle.style_label(_count, fonts.inter, 25, UIStyle.CREAM)
	row.add_child(_count)
	_bar.show_percentage = false
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.size_flags_horizontal = SIZE_EXPAND_FILL
	_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	_bar.custom_minimum_size.y = 19
	_bar.add_theme_stylebox_override("background", UIStyle.make_plaque_style(UIStyle.INK, UIStyle.CREAM, 9, 1, 0, 0))
	_bar.add_theme_stylebox_override("fill", UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.GOLD, 9, 0, 0, 0))
	row.add_child(_bar)
	var title := Label.new()
	title.text = "تطوير المرحلة"
	UIStyle.style_label(title, fonts.cairo, 25, UIStyle.CREAM, true)
	row.add_child(title)
	Game.stage_changed.connect(_refresh.unbind(3))
	Game.pad_completed.connect(_refresh.unbind(1))
	Game.station_upgraded.connect(_refresh.unbind(3))
	_refresh()


func _refresh() -> void:
	var pid := Game.get_pending_stage_transform()
	var total := Game.get_transform_requirements(pid).size()
	visible = total > 0
	if visible:
		var done := Game.get_stage_upgrade_count(pid)
		_count.text = "%s / %s" % [Game.format_number(done), Game.format_number(total)]
		_bar.max_value = total
		_bar.value = done
