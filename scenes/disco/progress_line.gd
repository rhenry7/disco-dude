# The line in the top-right corner: blue dot is Disco Dude, pink dot is Daisy.
extends Control

var ratio := 0.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if not is_equal_approx(value, ratio):
			ratio = value
			queue_redraw()


func _draw() -> void:
	var y := size.y / 2.0
	draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.45, 0.45, 0.47), 2.0)
	draw_circle(Vector2(size.x, y), 9.0, Color(1.0, 0.62, 0.7))
	draw_circle(Vector2(size.x * ratio, y), 9.0, Color(0.45, 0.78, 1.0))
