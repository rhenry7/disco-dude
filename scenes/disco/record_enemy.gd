# Evil record. Walks to and fro around where it is placed, stopping briefly to turn
# around at each end, or sooner if the floor ends. If the floor goes from under it, it falls.
# Touching it is fatal.
extends Area2D
class_name RecordEnemy

const SHARDS := preload("res://scenes/disco/fx/record_shard.gdshader")
const TURN_TIME := 0.4 # seconds standing still at each end: half facing each way
const WALK_ANIM_SPEED := 110.0 # movement speed at which the walk cycle plays at normal rate
const GRAVITY := 4200.0 # same as Disco Dude coming down
const MAX_FALL := 1500.0
const FEET := 20.0 # half the width of what it stands on
const STEP := 40.0 # looks for the floor from this far above its feet
const SNAP := 12.0 # stays on the floor over dips this deep
const LOST := 2400.0 # fallen this far down, it is gone for good

## How far it walks to each side of its starting position.
@export var patrol := 200.0
@export var speed := 110.0

var _direction := -1.0
var _turning := 0.0
var _fall := 0.0 # speed downwards
var _grounded := true
var _ignore: Array[RID] = [] # characters, which are not floor
@onready var _home := position.x
@onready var _height := global_position.y # kept here so one attached to another falls by itself
@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	speed *= GameSettings.speed_scale()
	body_entered.connect(_on_body_entered)
	_show("walk")


func _physics_process(delta: float) -> void:
	_drop(delta)
	if _grounded:
		_walk(delta)


func _drop(delta: float) -> void:
	_fall = minf(_fall + GRAVITY * delta, MAX_FALL)
	var step := _fall * delta
	var floor_hit := _floor_under(maxf(step, SNAP) if _grounded else step)
	var was_grounded := _grounded
	_grounded = not floor_hit.is_empty()
	if _grounded:
		_height = floor_hit.position.y
		_fall = 0.0
		var accordion := floor_hit.collider as Accordion
		if accordion:
			var ride := accordion.ride(Vector2(global_position.x, _height))
			position.x += ride.x
			_home += ride.x
	else:
		_height += step
	global_position.y = _height
	if _grounded != was_grounded:
		_show("walk" if _grounded and _turning <= 0.0 else "stand")
	if _height > LOST:
		queue_free()


# What it stands on, up to `reach` below its feet. Empty if it is in the air.
func _floor_under(reach: float) -> Dictionary:
	for side: float in [0.0, -FEET, FEET]:
		var hit := _look_down(side * global_scale.x, reach)
		if hit:
			return hit
	return {}


func _look_down(x: float, reach: float) -> Dictionary:
	var feet := Vector2(global_position.x + x, _height)
	var ray := PhysicsRayQueryParameters2D.create(feet - Vector2(0, STEP), feet + Vector2(0, reach), 1, _ignore)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider is CharacterBody2D:
		_ignore.append(hit.rid)
		return _look_down(x, reach)
	return hit


func _walk(delta: float) -> void:
	if _turning > 0.0:
		var before := _turning
		_turning -= delta
		if before > TURN_TIME / 2.0 and _turning <= TURN_TIME / 2.0:
			_direction *= -1.0
			_show("stand")
		if _turning <= 0.0:
			_show("walk")
		return

	position.x += _direction * speed * delta
	if (position.x - _home) * _direction >= patrol:
		position.x = _home + patrol * _direction
		_turn()
	elif _look_down(_direction * FEET * global_scale.x, STEP).is_empty():
		_turn() # the floor ends here


func _turn() -> void:
	_turning = TURN_TIME
	_show("stand")


## The middle of its body, in world space.
func visible_center() -> Vector2:
	return sprite.global_position + sprite.offset * sprite.global_scale


## Silently bursts into purple pieces, knocked away from `hit_from`. Used at the ending.
func smash(hit_from: Vector2, level: Node2D) -> void:
	var center := visible_center()
	var push := Vector2(signf(center.x - hit_from.x) * 200.0, -260.0)
	var look := ShaderMaterial.new()
	look.shader = SHARDS
	var pieces := DiscoShatter.create(sprite, center, push, [], DiscoShatter.RECORD_PALETTE, look)
	pieces.scale = global_scale # a giant record bursts into giant pieces
	level.add_child(pieces)
	queue_free()


func _show(action: String) -> void:
	var left := _direction < 0.0
	sprite.play(action + ("_left" if left else "_right"))
	sprite.speed_scale = speed / WALK_ANIM_SPEED / scale.x # bigger ones take bigger, slower steps
	# The disc sits slightly off-centre in the art, on opposite sides for each direction.
	sprite.offset.x = 3.0 if left else -2.0


func _on_body_entered(body: Node2D) -> void:
	if body is DiscoPlayer:
		body.die(sprite.global_position)
