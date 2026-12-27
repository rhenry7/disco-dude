# A music-player button that draws its own icon. A toggled pause button shows play.
@tool
class_name MediaButton
extends BaseButton

enum Icon { REWIND, PAUSE, FORWARD }

const NORMAL := Color(0.94, 0.94, 0.93)
const HOVERED := Color(1, 1, 1)
const HELD := Color(0.6, 0.6, 0.62)
const LOCKED := Color(0.3, 0.3, 0.32)
const ROUNDING := 2.5
const CORNER_STEPS := 6

@export var icon := Icon.PAUSE:
	set(value):
		icon = value
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var color := NORMAL
	var zoom := 1.0
	match get_draw_mode():
		DRAW_HOVER, DRAW_HOVER_PRESSED:
			color = HOVERED
			zoom = 1.12
		DRAW_DISABLED:
			color = LOCKED
		DRAW_PRESSED:
			if not toggle_mode:
				color = HELD
	draw_set_transform(middle, 0.0, Vector2(zoom, zoom))
	match icon:
		Icon.REWIND:
			_draw_triangle(-1.0, -10.5, Vector2(21, 25), color)
			_draw_triangle(-1.0, 10.5, Vector2(21, 25), color)
		Icon.FORWARD:
			_draw_triangle(1.0, -10.5, Vector2(21, 25), color)
			_draw_triangle(1.0, 10.5, Vector2(21, 25), color)
		Icon.PAUSE when button_pressed:
			_draw_triangle(1.0, 2.0, Vector2(24, 30), color)
		Icon.PAUSE:
			for x: float in [-8.5, 8.5]:
				_draw_shape(PackedVector2Array([Vector2(x - 2, -15), Vector2(x + 2, -15),
						Vector2(x + 2, 15), Vector2(x - 2, 15)]), color)


# `way` is 1 to point right and -1 to point left.
func _draw_triangle(way: float, x: float, extent: Vector2, color: Color) -> void:
	var half := extent / 2.0 - Vector2(ROUNDING, ROUNDING + 1.0)
	_draw_shape(PackedVector2Array([Vector2(x - half.x * way, -half.y * way),
			Vector2(x + half.x * way, 0), Vector2(x - half.x * way, half.y * way)]), color)


# Fills a convex shape, given clockwise, grown by ROUNDING with round corners.
func _draw_shape(points: PackedVector2Array, color: Color) -> void:
	var outline := PackedVector2Array()
	var count := points.size()
	for i in count:
		var before := points[i] - points[(i - 1 + count) % count]
		var after := points[(i + 1) % count] - points[i]
		var start := before.angle() - PI / 2.0 # straight out from the edge before the corner
		var turn := before.angle_to(after)
		for step in CORNER_STEPS + 1:
			outline.append(points[i] + Vector2.from_angle(start + turn * step / CORNER_STEPS) * ROUNDING)
	draw_colored_polygon(outline, color)
	outline.append(outline[0])
	draw_polyline(outline, color, 1.0, true)
