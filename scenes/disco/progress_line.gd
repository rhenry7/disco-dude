# The bar in the top-right corner, styled like a music player: the blue dot is Disco
# Dude, the pink dot at the end is Daisy, and the white part is how far he has come.
extends Control

const THICKNESS := 8.0
const DOT := 9.0 # radius
const PLAYED := Color(0.94, 0.94, 0.93)
const REMAINING := Color(0.38, 0.38, 0.4)
const DUDE := Color(0.45, 0.78, 1.0)
const DAISY := Color(1.0, 0.62, 0.7)

var ratio := 0.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if not is_equal_approx(value, ratio):
			ratio = value
			queue_redraw()


func _draw() -> void:
	var y := size.y / 2.0
	var x := size.x * ratio
	_draw_pill(Rect2(0, y - THICKNESS / 2.0, size.x, THICKNESS), REMAINING)
	if x > THICKNESS:
		_draw_pill(Rect2(0, y - THICKNESS / 2.0, x, THICKNESS), PLAYED)
	draw_circle(Vector2(size.x, y), DOT, DAISY, true, -1.0, true)
	draw_circle(Vector2(x, y), DOT, DUDE, true, -1.0, true)


func _draw_pill(rect: Rect2, color: Color) -> void:
	var pill := StyleBoxFlat.new()
	pill.bg_color = color
	pill.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) / 2.0))
	draw_style_box(pill, rect)
