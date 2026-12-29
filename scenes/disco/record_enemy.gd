# Evil record. Walks to and fro around where it is placed, stopping briefly to turn
# around at each end. Touching it is fatal.
extends Area2D
class_name RecordEnemy

const SHARDS := preload("res://scenes/disco/fx/record_shard.gdshader")
const TURN_TIME := 0.4 # seconds standing still at each end: half facing each way
const WALK_ANIM_SPEED := 110.0 # movement speed at which the walk cycle plays at normal rate

## How far it walks to each side of its starting position.
@export var patrol := 200.0
@export var speed := 110.0

var _direction := -1.0
var _turning := 0.0
@onready var _home := position.x
@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	speed *= GameSettings.speed_scale()
	body_entered.connect(_on_body_entered)
	_show("walk")


func _physics_process(delta: float) -> void:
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
