# A cello balanced on its foot. He stands on its shoulders, in front of the neck, and it tips
# towards whichever side he is on, carrying him over. It wobbles as it goes, and back upright
# once he is off. He can jump up through it from below.
# Its colours spread in from wherever he first touches it, and stay.
# Goes under Blocks. Origin is the foot it tilts on.
@tool
extends StaticBody2D
class_name TiltingCello

# The art leans to the left. Where its foot is, in image pixels, and how far it leans.
const FOOT := Vector2(800, 1215)
const LEAN := 32.8
const HALF_WIDTH := 160.0 # of the shoulders, in image pixels
const SHOULDERS := 875.0 # how far they are above the foot, in image pixels

## 1 is the size of the art.
@export_range(0.4, 1.5) var size := 0.85:
	set(value):
		size = value
		_rebuild()
## Furthest it tips to each side, in degrees. Over 30 is hard to stand on.
@export_range(5.0, 40.0) var most_tilt := 22.0
## How quickly it tips. Higher is harder.
@export_range(0.5, 5.0) var tip_speed := 2.0
## How much it wobbles before it settles: 0 = a lot, 1 = not at all.
@export_range(0.0, 1.0) var steadiness := 0.35
## Seconds for the colour to spread across it.
@export var color_time := 0.9

var _spin := 0.0
var _weight := 0.0 # -1 to 1: which side he is standing on, and how far out
var _stood_on := 0.0 # seconds left of counting as stood on, so tiny hops don't matter
var _time := 0.0
var _before := Transform2D() # where it was one physics step ago
var _colored := false


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		tip_speed *= GameSettings.speed_scale()
	_before = global_transform


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_before = global_transform
	_time += delta
	_stood_on -= delta
	if _stood_on <= 0.0:
		_weight = 0.0
	# Never quite still, so he can see that it will move.
	var target := deg_to_rad(most_tilt) * _weight + 0.02 * sin(_time * 1.7)
	_spin += ((target - rotation) * tip_speed * tip_speed - _spin * 2.0 * steadiness * tip_speed) * delta
	var limit := deg_to_rad(most_tilt) * 1.15
	rotation = clampf(rotation + _spin * delta, -limit, limit)


## How far to carry someone standing at `feet` (in world space) this physics step.
func ride(feet: Vector2) -> Vector2:
	_weight = clampf(to_local(feet).x / (HALF_WIDTH * size * 0.75), -1.0, 1.0)
	_stood_on = 0.1
	return global_transform * (_before.affine_inverse() * feet) - feet


## Called by the player on contact, with the contact point in world space.
func bring_to_color(contact: Vector2) -> void:
	if _colored:
		return
	_colored = true
	DiscoTint.spread($Sprite2D, contact, color_time)


func _rebuild() -> void:
	if not is_node_ready():
		return
	var sprite: Sprite2D = $Sprite2D
	sprite.scale = Vector2.ONE * size
	sprite.rotation = deg_to_rad(LEAN)
	sprite.position = -(FOOT * size).rotated(sprite.rotation)
	var top := ConvexPolygonShape2D.new()
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, 0.16), Vector2(-0.6, 0), Vector2(0.6, 0), Vector2(1, 0.16), Vector2(0.9, 0.5), Vector2(-0.9, 0.5)]:
		corners.append(Vector2(corner.x, corner.y) * HALF_WIDTH * size - Vector2(0, SHOULDERS * size))
	top.points = corners
	$CollisionShape2D.shape = top
