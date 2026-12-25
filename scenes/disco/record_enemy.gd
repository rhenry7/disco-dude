# Evil record. Walks to and fro around where it is placed, stopping briefly to turn
# around at each end. Touching it is fatal.
extends Area2D
class_name RecordEnemy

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


func _show(action: String) -> void:
	var left := _direction < 0.0
	sprite.play(action + ("_left" if left else "_right"))
	sprite.speed_scale = speed / WALK_ANIM_SPEED
	# The disc sits slightly off-centre in the art, on opposite sides for each direction.
	sprite.offset.x = 3.0 if left else -2.0


func _on_body_entered(body: Node2D) -> void:
	if body is DiscoPlayer:
		body.die()
