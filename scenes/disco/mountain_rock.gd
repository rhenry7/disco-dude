# Floating rock from the mountain art: ground for the mountain levels, used like SheetPlatform.
# The rock keeps its proportions, so a wider one is deeper too, unless you lower `depth_scale`.
# Rock 4 is the shallowest.
# Origin is the top-left corner. `width` is the flat top he runs on.
# For a wall to climb, give it `extra_height` and tick `wall_edges`.
@tool
extends SheetPlatform
class_name MountainRock

const FROM_EDGE := 5.0 # keeps the music just inside the rock's edges

# Outlines are in image pixels, clockwise from the top left. The second point is the end of the flat top.
const ROCKS := [
	{"art": preload("res://platforms/3x/mountain area/3x/Asset 1@3x.png"), "outline": [Vector2(0, 0), Vector2(895, 0),
		Vector2(952, 184), Vector2(844, 741), Vector2(593, 937), Vector2(240, 833), Vector2(14, 498)]},
	{"art": preload("res://platforms/3x/mountain area/3x/Asset 2@3x.png"), "outline": [Vector2(0, 0), Vector2(895, 0),
		Vector2(891, 412), Vector2(830, 545), Vector2(411, 698), Vector2(89, 587), Vector2(7, 295)]},
	{"art": preload("res://platforms/3x/mountain area/3x/Asset 3@3x.png"), "outline": [Vector2(0, 0), Vector2(894, 0),
		Vector2(910, 306), Vector2(854, 629), Vector2(547, 745), Vector2(92, 778), Vector2(7, 410)]},
	{"art": preload("res://platforms/3x/mountain area/3x/Asset 4@3x.png"), "outline": [Vector2(0, 0), Vector2(894, 0),
		Vector2(891, 313), Vector2(711, 463), Vector2(416, 510), Vector2(177, 343), Vector2(7, 296)]},
	{"art": preload("res://platforms/3x/mountain area/3x/Asset 5@3x.png"), "outline": [Vector2(0, 0), Vector2(895, 0),
		Vector2(891, 412), Vector2(721, 528), Vector2(410, 698), Vector2(171, 527), Vector2(7, 296)]},
]

## Which of the five rocks.
@export_range(1, 5) var rock := 1:
	set(value):
		rock = value
		_rebuild()

## Makes it taller by this much, with straight sides above the chipped underside.
@export_range(0.0, 3000.0) var extra_height := 0.0:
	set(value):
		extra_height = value
		_rebuild()

## Below 1 makes the chipped part shallower, for thin ledges with little room underneath.
@export_range(0.1, 1.0) var depth_scale := 1.0:
	set(value):
		depth_scale = value
		_rebuild()

var _outline := PackedVector2Array()
var _inside := PackedVector2Array() # where the music may go


func _validate_property(property: Dictionary) -> void:
	if property.name == "ground_depth": # the rock decides
		property.usage = PROPERTY_USAGE_NONE


func _rebuild() -> void:
	if not is_node_ready():
		return
	var points: Array = ROCKS[rock - 1].outline
	var down := Vector2(0, extra_height)
	_outline.clear()
	if extra_height > 0.0:
		_outline.append_array([Vector2.ZERO, Vector2(width, 0)])
	for point: Vector2 in points.slice(1) + [points[0]]: # clockwise, so the top left comes last
		_outline.append(point * _art_scale() + down)
	var depth: float = ROCKS[rock - 1].art.get_height() * _art_scale().y + extra_height
	if not is_equal_approx(ground_depth, depth):
		ground_depth = depth # comes back here
		return
	var smaller := Geometry2D.offset_polygon(_outline, -FROM_EDGE)
	_inside = smaller[0] if smaller else PackedVector2Array()
	$CollisionPolygon2D.polygon = _outline
	queue_redraw()


func _art_scale() -> Vector2:
	var across: float = width / ROCKS[rock - 1].outline[1].x
	return Vector2(across, across * depth_scale)


func _draw_block() -> void:
	var art: Texture2D = ROCKS[rock - 1].art
	if extra_height > 0.0:
		draw_rect(Rect2(0, 0, width, extra_height + 1.0), DiscoBlock.GROUND)
	draw_texture_rect(art, Rect2(Vector2(0, extra_height), art.get_size() * _art_scale()), false, DiscoBlock.GROUND)


# Only as far as the sides stay straight.
func _edge_depth() -> float:
	return extra_height + 290.0 * _art_scale().y


# Cuts the music to the rock's shape. The bits above the running line stay whole.
func _print_music(art: Texture2D, to: Rect2, from: Rect2, color: Color) -> void:
	if to.end.y <= 0.5:
		super(art, to, from, color)
		return
	var box := PackedVector2Array([to.position, Vector2(to.end.x, to.position.y), to.end, Vector2(to.position.x, to.end.y)])
	for piece_left in Geometry2D.intersect_polygons(box, _inside):
		var spots := PackedVector2Array()
		for point in piece_left:
			spots.append((from.position + (point - to.position) / to.size * from.size) / art.get_size())
		draw_colored_polygon(piece_left, color, spots, art)
