# The ending: colour washes over the whole grey world from the spot where they meet.
# The colours themselves are in fx/bloom.gdshaderinc and disco_level.tscn (`day`).
extends Node
class_name ColorBloom

const DURATION := 2.6

var _materials: Array[ShaderMaterial] = []
var _origin := Vector2.ZERO
var _radius := 0.0


func _ready() -> void:
	set_process(false)
	# Materials are shared between levels, so clear what the last ending left behind.
	_find_materials.call_deferred()
	_apply.call_deferred()


## `origin` is in level coordinates.
func start(origin: Vector2) -> void:
	_find_materials() # again: instruments get their own material once touched
	_origin = origin
	set_process(true)
	var screen := get_viewport().get_visible_rect().size
	var tween := create_tween()
	tween.tween_property(self, "_radius", screen.length() + 200.0 / _window_scale(), DURATION) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## True once the spot is fully in colour. `at` is in level coordinates.
func has_reached(at: Vector2) -> bool:
	return _radius - 170.0 > at.distance_to(_origin)


func _process(_delta: float) -> void:
	_apply()


func _find_materials() -> void:
	_materials.clear()
	for node in owner.find_children("*", "CanvasItem", true, false):
		var found := (node as CanvasItem).material as ShaderMaterial
		if found and found not in _materials and _can_bloom(found.shader):
			_materials.append(found)


func _can_bloom(shader: Shader) -> bool:
	return shader.get_shader_uniform_list().any(func(u): return u.name == "bloom_radius")


# The game is drawn larger or smaller to fit the window, and the shaders count real pixels.
func _window_scale() -> float:
	return get_viewport().get_stretch_transform().get_scale().x


func _apply() -> void:
	if not is_inside_tree():
		return # the level was left straight away
	var center := get_viewport().get_canvas_transform() * _origin * _window_scale()
	for material in _materials:
		material.set_shader_parameter("bloom_center", center)
		material.set_shader_parameter("bloom_radius", _radius * _window_scale())
