extends Control

## Crisp procedural ☰ hamburger menu icon drawn with 3 horizontal bars.
## Font-independent so it renders identically on Windows and Android without glyph fallbacks.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var bar_color: Color = UIStyle.INK:
	set(value):
		bar_color = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return
	var bar_w: float = w * 0.56
	var bar_h: float = maxf(4.0, h * 0.085)
	var gap: float = h * 0.19
	var x0: float = (w - bar_w) * 0.5
	var cy: float = h * 0.5

	for idx in [-1, 0, 1]:
		var y0: float = cy + float(idx) * gap - bar_h * 0.5
		var rect := Rect2(Vector2(x0, y0), Vector2(bar_w, bar_h))
		draw_rect(rect, bar_color, true)
		var r: float = bar_h * 0.5
		draw_circle(Vector2(x0, y0 + r), r, bar_color)
		draw_circle(Vector2(x0 + bar_w, y0 + r), r, bar_color)
