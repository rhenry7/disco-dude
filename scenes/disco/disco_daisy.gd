# Daisy, the end of the level.
extends Area2D
class_name DiscoDaisy

signal met(player: DiscoPlayer)

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Turns her round to face `x`, if she isn't already. Her art faces left.
func turn_towards(x: float) -> void:
	var face_right := x > position.x
	if sprite.flip_h == face_right:
		return
	var width := sprite.scale.x
	var tween := create_tween()
	tween.tween_property(sprite, "scale:x", 0.08, 0.11).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		sprite.flip_h = face_right
		sprite.material.set_shader_parameter("ball_center", Vector2(2.0 if face_right else -2.0, -90.0)))
	tween.tween_property(sprite, "scale:x", width, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_body_entered(body: Node2D) -> void:
	if body is DiscoPlayer and body.active:
		met.emit(body)
