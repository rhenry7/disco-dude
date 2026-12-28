# Walking drum. Patrols like the evil record and is just as deadly from the side, but its
# head is a drum skin: land on top and it throws him high into the air. It is never harmed.
extends RecordEnemy
class_name DrumEnemy

const HEAD_ROOM := 45.0 # feet may be this far below the top of the head and still count as on it

## Same as the drums he bounces on. Higher throws him further up.
@export var bounce_velocity := 1730.0

@onready var _sprite_scale := sprite.scale
@onready var _box: CollisionShape2D = $CollisionShape2D


func _physics_process(delta: float) -> void:
	super(delta)
	# Checked all the time, not only as he arrives, because he may brush the rim on his way up.
	for body in get_overlapping_bodies():
		if body is DiscoPlayer and body.active:
			_touch(body)


func _touch(player: DiscoPlayer) -> void:
	var head: float = global_position.y + (_box.position.y - _box.shape.size.y / 2.0) * global_scale.y
	if player.global_position.y > head + HEAD_ROOM:
		player.die(_box.global_position)
	elif player.velocity.y >= 0.0:
		player.bounce_up(bounce_velocity)
		_squash()


func _squash() -> void:
	sprite.scale = _sprite_scale * Vector2(1.18, 0.72)
	create_tween().tween_property(sprite, "scale", _sprite_scale, 0.4) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# The art only faces right, so it is mirrored for walking left.
func _show(action: String) -> void:
	sprite.play(action)
	sprite.speed_scale = speed / WALK_ANIM_SPEED / scale.x
	sprite.flip_h = _direction < 0.0


# _physics_process above decides what a touch means.
func _on_body_entered(_body: Node2D) -> void:
	pass
