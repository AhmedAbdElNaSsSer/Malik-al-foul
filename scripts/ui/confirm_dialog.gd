extends Control

## Centered confirmation dialog for the destructive "new game" reset.
## Reused by the main menu and by the in-game pause modal.

signal confirmed()
signal cancelled()

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const MenuWidgets := preload("res://scripts/ui/menu_widgets.gd")

const DEFAULT_MESSAGE := "هيتم مسح كل تقدمك الحالي ونبدأ من المرحلة 1 من الأول."

var _message_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button
var _built: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	var frame := MenuWidgets.build_modal(self, "لعبة جديدة؟", 760.0, _on_cancel_pressed)
	var content: VBoxContainer = frame["content"]
	var fonts: Dictionary = UIStyle.get_fonts()

	_message_lbl = Label.new()
	_message_lbl.name = "Message"
	_message_lbl.text = DEFAULT_MESSAGE
	_message_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_lbl.custom_minimum_size = Vector2(0.0, 150.0)
	UIStyle.style_label(_message_lbl, fonts.get("cairo"), 32, UIStyle.INK, true)
	content.add_child(_message_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	content.add_child(row)

	_cancel_btn = MenuWidgets.make_text_button("إلغاء", fonts.get("lalezar"), 40, Color("#CFC4A8"), UIStyle.INK, 112.0, 22, 0)
	_cancel_btn.name = "CancelButton"
	_cancel_btn.custom_minimum_size.x = 300.0
	_cancel_btn.pressed.connect(_on_cancel_pressed)
	row.add_child(_cancel_btn)

	_confirm_btn = MenuWidgets.make_text_button("ابدأ من جديد", fonts.get("lalezar"), 40, UIStyle.RED, UIStyle.CREAM, 112.0, 22, 0)
	_confirm_btn.name = "ConfirmButton"
	_confirm_btn.custom_minimum_size.x = 300.0
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	row.add_child(_confirm_btn)


func open(message_text: String = "") -> void:
	if not _built:
		_build()
	_message_lbl.text = DEFAULT_MESSAGE if message_text.is_empty() else message_text
	visible = true


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func _on_confirm_pressed() -> void:
	visible = false
	confirmed.emit()


func _on_cancel_pressed() -> void:
	visible = false
	cancelled.emit()
