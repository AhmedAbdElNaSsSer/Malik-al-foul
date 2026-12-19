extends Control

## Procedural hamburger menu icon (three rounded cream bars).

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.CREAM


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return
	var bar_w: float = w * 0.62
	var bar_h: float = maxf(7.0, h * 0.13)
	var gap: float = bar_h * 0.85
	var total: float = bar_h * 3.0 + gap * 2.0
	var x0: float = (w - bar_w) * 0.5
	var y0: float = (h - total) * 0.5
	var radius: float = bar_h * 0.5
	for i in 3:
		var y: float = y0 + float(i) * (bar_h + gap)
		draw_rect(Rect2(x0, y, bar_w, bar_h), icon_color)
		draw_circle(Vector2(x0, y + radius), radius, icon_color)
		draw_circle(Vector2(x0 + bar_w, y + radius), radius, icon_color)
