extends Control

## Procedural upward arrow icon for the upgrade button.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var affordable: bool = true:
	set(value):
		if affordable != value:
			affordable = value
			queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 4.0 or h <= 4.0:
		return

	var col: Color = UIStyle.INK if affordable else UIStyle.GREY_INK
	var cx: float = w * 0.5

	# Arrow head triangle
	var head := PackedVector2Array([
		Vector2(cx, h * 0.08),
		Vector2(cx + w * 0.36, h * 0.52),
		Vector2(cx - w * 0.36, h * 0.52),
	])
	draw_colored_polygon(head, col)

	# Arrow stem
	var stem_w: float = w * 0.28
	var stem := Rect2(cx - stem_w * 0.5, h * 0.48, stem_w, h * 0.44)
	draw_rect(stem, col, true)
