# Daisy, the end of the level. She stands on whatever is below her and falls if it goes. Over a
# bottomless pit she stays put instead, because without her the level can't be finished.
extends Area2D
class_name DiscoDaisy

signal met(player: DiscoPlayer)

const GRAVITY := 4200.0 # same as Disco Dude coming down
const MAX_FALL := 1500.0
const FEET := 20.0 # half the width of what she stands on
const STEP := 40.0 # looks for the floor from this far above her feet
const SNAP := 12.0 # stays on the floor over dips this deep
const DEPTH := 6000.0 # no floor within this distance below her means a bottomless pit

var _fall := 0.0 # speed downwards

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var ground := _floor_below()
	if ground.is_empty():
		_fall = 0.0
		return
	_fall = minf(_fall + GRAVITY * delta, MAX_FALL)
	var gap: float = ground.position.y - global_position.y
	if gap > maxf(_fall * delta, SNAP):
		global_position.y += _fall * delta
		return
	global_position.y = ground.position.y
	_fall = 0.0
	if ground.collider is Accordion:
		global_position.x += ground.collider.ride(global_position).x


# The highest thing under her feet, or empty if there is nothing.
func _floor_below() -> Dictionary:
	var best := {}
	for side: float in [0.0, -FEET, FEET]:
		var from := global_position + Vector2(side, -STEP)
		var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, STEP + DEPTH), 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		while hit and hit.collider is CharacterBody2D: # Disco Dude isn't floor
			ray.exclude = ray.exclude + [hit.rid]
			hit = get_world_2d().direct_space_state.intersect_ray(ray)
		if hit and (best.is_empty() or hit.position.y < best.position.y):
			best = hit
	return best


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
