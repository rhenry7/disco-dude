# Spreads an instrument's real colours over a sprite, from the spot where it was touched. For
# sprites that use instrument.gdshader, at any angle.
class_name DiscoTint


static func spread(sprite: Sprite2D, contact: Vector2, seconds: float) -> void:
	# Own copy of the material, so only this instrument gains colour.
	var paint: ShaderMaterial = sprite.material.duplicate()
	sprite.material = paint
	var grow := sprite.global_scale.abs()
	var size := sprite.texture.get_size() * grow
	var origin := ((sprite.to_local(contact) - sprite.get_rect().position) * grow).clamp(Vector2.ZERO, size)
	if sprite.flip_h:
		origin.x = size.x - origin.x
	paint.set_shader_parameter("platform_size", size)
	paint.set_shader_parameter("color_origin", origin)
	paint.set_shader_parameter("color_radius", 0.0)
	# Far enough to clear the furthest corner, plus the soft uneven edge.
	var reach := origin.max(size - origin).length() + 70.0
	sprite.create_tween().tween_property(paint, "shader_parameter/color_radius", reach, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
