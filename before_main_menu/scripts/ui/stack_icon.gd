extends Control

## Procedural stacked-sandwiches icon for the stack counter badge.

const BREAD := Color("#D9A75E")
const BREAD_TOP := Color("#E8BF78")
const FILL := Color("#7A5230")
const INK := Color("#2A211B")


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 4.0 or h <= 4.0:
		return

	var cx: float = w * 0.5
	var layer_w: float = w * 0.72
	var layer_h: float = h * 0.19
	var step_y: float = h * 0.22

	for i in range(3):
		var cy: float = h * 0.74 - float(i) * step_y
		var rect := Rect2(cx - layer_w * 0.5, cy - layer_h * 0.5, layer_w, layer_h)
		draw_rect(rect.grow(1.5), INK, true)
		draw_rect(rect, BREAD, true)
		# Filling line in middle
		var fill_rect := Rect2(rect.position.x - 1.0, cy - 1.5, layer_w + 2.0, 3.0)
		draw_rect(fill_rect, FILL, true)
		# Top highlight on highest sandwich
		if i == 2:
			var top_rect := Rect2(rect.position.x + 2.0, rect.position.y, layer_w - 4.0, layer_h * 0.35)
			draw_rect(top_rect, BREAD_TOP, true)
