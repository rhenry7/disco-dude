# Greyscale block. Set `size` in the Inspector (origin is the top-left corner)
# and the art and collision both follow. FLOATING blocks can be jumped up through.
@tool
extends StaticBody2D
class_name DiscoBlock

enum Style { GROUND, FLOATING }

const TOP := Color(1.0, 1.0, 1.0)
const LIP := Color(0.33, 0.33, 0.36)
const GROUND := Color(0.25, 0.25, 0.275)
const SLAT := Color(0.34, 0.34, 0.37)
const TOP_HEIGHT := 13.0

@export var size := Vector2(480, 400):
	set(value):
		size = value
		_rebuild()
@export var style := Style.GROUND:
	set(value):
		style = value
		_rebuild()


func _ready() -> void:
	_rebuild()


## World-space rectangle, used by the player's reflection.
func surface_rect() -> Rect2:
	return Rect2(global_position, size)


func _rebuild() -> void:
	if not is_node_ready():
		return
	# Own shape per instance, otherwise resizing one block would resize them all.
	var rect := RectangleShape2D.new()
	rect.size = size
	$CollisionShape2D.shape = rect
	$CollisionShape2D.position = size / 2.0
	$CollisionShape2D.one_way_collision = style == Style.FLOATING
	queue_redraw()


func _draw() -> void:
	if style == Style.GROUND:
		draw_rect(Rect2(Vector2.ZERO, size), GROUND)
		draw_rect(Rect2(0, TOP_HEIGHT, size.x, 6), LIP)
	else:
		# Uneven slats, a bit like piano keys.
		var x := 0.0
		var widths := [54.0, 48.0, 150.0, 48.0]
		var i := 0
		while x < size.x:
			var w: float = minf(widths[i % widths.size()], size.x - x)
			draw_rect(Rect2(x, 0, w, size.y), SLAT)
			x += w + 7.0
			i += 1
	draw_rect(Rect2(0, 0, size.x, TOP_HEIGHT), TOP * Color(0.98, 0.98, 1.0))
