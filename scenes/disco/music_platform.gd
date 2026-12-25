# Instrument used as a platform. Pick any art from platforms/3x and it is turned greyscale;
# collision is sized to fit. Origin is the left end of the line he runs on: the top edge,
# or further down (`surface_y`) for things like a guitar neck or trumpet tube.
# Its real colours spread back in from wherever Disco Dude first touches it, and stay.
# Turn on `bouncy` for drums.
@tool
extends StaticBody2D
class_name MusicPlatform

@export var icon: Texture2D:
	set(value):
		icon = value
		_rebuild()
@export var icon_scale := 1.6:
	set(value):
		icon_scale = value
		_rebuild()
## How far down the art the running line is, in image pixels.
@export var surface_y := 0.0:
	set(value):
		surface_y = value
		_rebuild()
@export var bouncy := false:
	set(value):
		bouncy = value
		_rebuild()
@export var bounce_velocity := 1650.0
## Seconds for the colour to spread across the whole instrument.
@export var color_time := 0.9

var size := Vector2.ZERO
var _colored := false


func _ready() -> void:
	_rebuild()


func surface_rect() -> Rect2:
	# Necks and tubes are too thin to reflect in; it would show in the air below them.
	return Rect2(global_position, size if surface_y == 0.0 else Vector2.ZERO)


## Called by the player on contact, with the contact point in world space.
func bring_to_color(contact: Vector2) -> void:
	if _colored:
		return
	_colored = true
	# Own copy of the material, so only this instrument gains colour.
	var paint: ShaderMaterial = $Sprite2D.material.duplicate()
	$Sprite2D.material = paint
	var origin := (contact - global_position + Vector2(0, surface_y * icon_scale)).clamp(Vector2.ZERO, size)
	paint.set_shader_parameter("platform_size", size)
	paint.set_shader_parameter("color_origin", origin)
	paint.set_shader_parameter("color_radius", 0.0)
	# Far enough to clear the furthest corner, plus the soft uneven edge.
	var reach := origin.max(size - origin).length() + 70.0
	create_tween().tween_property(paint, "shader_parameter/color_radius", reach, color_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Called by the player when he lands on a bouncy instrument.
func bounce() -> void:
	var sprite: Sprite2D = $Sprite2D
	sprite.scale = Vector2(icon_scale * 1.15, icon_scale * 0.7)
	create_tween().tween_property(sprite, "scale", Vector2.ONE * icon_scale, 0.35) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _rebuild() -> void:
	if not is_node_ready() or icon == null:
		return
	size = icon.get_size() * icon_scale
	$Sprite2D.texture = icon
	$Sprite2D.scale = Vector2.ONE * icon_scale
	# Anchor at bottom-centre so the bounce squash stays planted.
	$Sprite2D.position = Vector2(size.x / 2.0, size.y - surface_y * icon_scale)
	$Sprite2D.offset = Vector2(0, -icon.get_size().y / 2.0)
	var rect := RectangleShape2D.new()
	rect.size = size - Vector2(0, surface_y * icon_scale)
	$CollisionShape2D.shape = rect
	$CollisionShape2D.position = rect.size / 2.0
	$CollisionShape2D.one_way_collision = not bouncy
