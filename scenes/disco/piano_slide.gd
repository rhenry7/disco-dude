# A keyboard to slide down. Disco Dude can't walk on it: he picks up speed until he shoots off the
# end, and a jump carries that speed through the air. Holding back slows him a little.
# Rotate it to tilt it: 40 slides to the right, -40 to the left. Steeper than 44 and he falls off.
# Its colours spread in from wherever he first touches it, and stay.
# Goes under Blocks. Origin is the left end of the line he slides on.
@tool
extends StaticBody2D
class_name PianoSlide

# The art is drawn on a slant. Where its sliding edge starts and ends, in image pixels.
const EDGE_FROM := Vector2(330, 2)
const EDGE_TO := Vector2(1336, 1450)
const THICKNESS := 403.0

## How long the slide is. Its thickness grows with it.
@export_range(300.0, 2000.0) var length := 900.0:
	set(value):
		length = value
		_rebuild()
## Seconds for the colour to spread across it.
@export var color_time := 0.9

var _colored := false


func _ready() -> void:
	_rebuild()


## Called by the player on contact, with the contact point in world space.
func bring_to_color(contact: Vector2) -> void:
	if _colored:
		return
	_colored = true
	DiscoTint.spread($Sprite2D, contact, color_time)


func _rebuild() -> void:
	if not is_node_ready():
		return
	var edge := EDGE_TO - EDGE_FROM
	var size := length / edge.length()
	var sprite: Sprite2D = $Sprite2D
	sprite.scale = Vector2.ONE * size
	sprite.rotation = -edge.angle()
	sprite.position = -(EDGE_FROM * size).rotated(sprite.rotation)
	var box := RectangleShape2D.new()
	box.size = Vector2(length, THICKNESS * size)
	$CollisionShape2D.shape = box
	$CollisionShape2D.position = box.size / 2.0
