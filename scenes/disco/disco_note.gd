# A note pickup. Reuses Collectible (pickup + `collected` signal), adds a gentle bob,
# and lights up gold when touched before fading away.
extends Collectible
class_name DiscoNote

const GOLD := Color(1.0, 0.8, 0.2)

var _time := 0.0
var _picked := false


func _ready() -> void:
	super()
	_time = global_position.x * 0.01 # neighbours bob out of step, like a wave


func _process(delta: float) -> void:
	if _picked:
		return
	_time += delta
	sprite.position.y = sin(_time * 3.0) * 6.0


func collect() -> void:
	if _picked:
		return
	_picked = true
	collected.emit(self)

	# Own copy of the material, so only this note turns gold.
	var gold: ShaderMaterial = sprite.material.duplicate()
	gold.set_shader_parameter("tint", GOLD)
	sprite.material = gold
	z_index = 3 # in front of Disco Dude, so the highlight isn't hidden behind him

	var tween := create_tween()
	tween.tween_property(sprite, "scale", icon_scale * 1.35, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.15)
	tween.tween_property(gold, "shader_parameter/tint", Color(GOLD, 0.0), 0.3)
	tween.parallel().tween_property(sprite, "position:y", sprite.position.y - 40.0, 0.3)
	tween.tween_callback(queue_free)
