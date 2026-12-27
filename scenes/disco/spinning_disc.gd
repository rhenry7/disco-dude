# A record half buried in a platform, spinning like a saw blade. Touching it is fatal.
# Origin is the middle of the disc, so place it right on the surface. Rotate it to match:
# 0 = floor, 90 = wall facing right, -90 = wall facing left, 180 = ceiling.
# Goes under Blocks in a level, or inside a platform to stay attached to it.
@tool
extends Area2D
class_name SpinningDisc

const HIT_SIZE := 0.84 # the deadly part is a bit smaller than it looks, so near misses are safe

## How far it sticks out.
@export_range(30.0, 300.0) var radius := 80.0:
	set(value):
		radius = value
		_rebuild()
## Negative spins the other way. Much faster than 2 and the teeth seem to turn backwards.
@export_range(-3.0, 3.0) var turns_per_second := 1.8:
	set(value):
		turns_per_second = value
		_rebuild()
## How far it glides to each side of where it is placed, along the surface. 0 = stays put.
## Leave room for its radius, or it will hang over the edge.
@export_range(0.0, 1000.0) var travel := 0.0
## Fastest it glides, in pixels per second. It eases off at each end.
@export_range(10.0, 400.0) var travel_speed := 60.0

var _glide := 0.0

@onready var _home := position
@onready var sprite: Sprite2D = $Sprite
@onready var sparks: CPUParticles2D = $Sparks


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		travel_speed *= GameSettings.speed_scale()
		body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or travel <= 0.0:
		return
	_glide += delta * travel_speed / travel
	position = _home + Vector2.from_angle(rotation) * sin(_glide) * travel


func _rebuild() -> void:
	if not is_node_ready():
		return
	sprite.scale = Vector2.ONE
	sprite.region_rect = Rect2(0, 0, radius * 2.0, radius * 2.0)
	sprite.material.set_shader_parameter("radius", radius)
	sprite.material.set_shader_parameter("turns_per_second", turns_per_second)
	# Sparks fly from where the teeth come up out of the surface.
	var side := -signf(turns_per_second)
	sparks.position = Vector2(side * radius * 0.92, -2.0)
	sparks.direction = Vector2(side * 0.7, -1.0)

	var half := PackedVector2Array()
	for i in 13:
		half.append(Vector2.from_angle(-PI * i / 12.0) * radius * HIT_SIZE)
	var shape := ConvexPolygonShape2D.new()
	shape.points = half
	$CollisionShape2D.shape = shape


func _on_body_entered(body: Node2D) -> void:
	if body is DiscoPlayer:
		body.die(global_position)
