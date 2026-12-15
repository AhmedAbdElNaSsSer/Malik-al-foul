extends Control

## Procedural padlock icon for level-locked cards (no external texture needed).

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var tint: Color = UIStyle.GREY_INK:
	set(value):
		if tint != value:
			tint = value
			queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 6.0 or h <= 6.0:
		return

	var cx: float = w * 0.5
	var body_w: float = w * 0.68
	var body_h: float = h * 0.48
	var body_x: float = cx - body_w * 0.5
	var body_y: float = h * 0.44

	# Shackle arc (thick top U-shape)
	var shackle_r: float = body_w * 0.34
	var shackle_center := Vector2(cx, body_y + h * 0.02)
	draw_arc(shackle_center, shackle_r, PI, TAU, 16, tint, maxf(2.4, w * 0.12), true)

	# Padlock body with dark border and cream keyhole
	var body_rect := Rect2(body_x, body_y, body_w, body_h)
	draw_rect(body_rect, tint, true)
	var inner_rect := body_rect.grow(-maxf(1.5, w * 0.06))
	draw_rect(inner_rect, tint.lightened(0.18), true)

	# Keyhole dot + slot
	var hole_col := UIStyle.CREAM
	var kh_center := Vector2(cx, body_y + body_h * 0.42)
	draw_circle(kh_center, maxf(1.8, w * 0.08), hole_col)
	var slot_w: float = maxf(1.8, w * 0.08)
	draw_rect(Rect2(cx - slot_w * 0.5, kh_center.y, slot_w, body_h * 0.30), hole_col, true)
