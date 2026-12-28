# The piano wheel: piano keys bent round into a ring, turning slowly and carrying him along.
# Like the piano run, a key dips and lights up when he steps on it, trembles, then drops.
# The gaps travel round with the wheel. Fall through one and the keys at the bottom catch
# him for a moment, before they go too.
# Origin is the middle of the wheel.
@tool
extends AnimatableBody2D
class_name PianoWheel

const KEY_WIDTH := 46.0 # roughly, along the rim: it is adjusted so that whole octaves fit round
const KEY_LENGTH := 104.0
const FEET := 30.0 # as on the piano run: any key holding him up counts as stepped on
const DIP := 6.0
const GRAVITY := 1900.0
const TILT := 0.5 # most a key turns as it falls, in radians per second
const GONE := 1800.0 # how far a key falls before it is forgotten
const SEAM := 1.5 # half the line between two keys

@export_range(180.0, 600.0) var radius := 320.0:
	set(value):
		radius = value
		_reset()
## Which way it turns. Off = counterclockwise.
@export var clockwise := true
## Seconds for one full turn. Lower is faster.
@export_range(3.0, 60.0) var turn_time := 14.0
## Seconds between stepping on a key and it falling. Lower is harder.
@export var fall_delay := 0.4


class WheelKey:
	var pressed := -1.0 # seconds since he stepped on it, -1 = not yet
	var fallen := false
	var drop := 0.0
	var speed := 0.0
	var angle := 0.0
	var spin := 0.0
	var from := Transform2D() # where the wheel had turned to when the key came off
	var shape: CollisionShape2D


var _keys: Array[WheelKey] = []
var _step := 0.0 # angle taken up by one key


func _ready() -> void:
	if not Engine.is_editor_hint():
		fall_delay *= GameSettings.fall_scale()
	_reset()


func _reset() -> void:
	if not is_node_ready():
		return
	for key in _keys:
		key.shape.queue_free()
	_keys.clear()
	var count := maxi(roundi(TAU * radius / KEY_WIDTH / 7.0), 2) * 7
	_step = TAU / count
	for i in count:
		var key := WheelKey.new()
		key.shape = CollisionShape2D.new()
		var solid := ConvexPolygonShape2D.new()
		solid.points = _wedge(i * _step, (i + 1) * _step, radius - KEY_LENGTH, radius)
		key.shape.shape = solid
		add_child(key.shape)
		_keys.append(key)
	queue_redraw()


## Called by the player while he stands on it. `feet` is the point between his feet and
## `contact` a point just inside the key he touches, both in world space.
func step_on(feet: Vector2, contact: Vector2) -> void:
	_press(_key_at(contact))
	var touched := contact - global_position
	var above := touched.y < 0.0
	# Standing on the outside of the ring, or inside it on the keys at the bottom.
	var reach := radius if above else radius - KEY_LENGTH
	var middle := feet.x - global_position.x
	# Points closer together than the narrow end of a key, so none is missed.
	for i in 7:
		var x := middle + lerpf(-FEET, FEET, i / 6.0)
		if absf(x) < reach:
			var y := sqrt(reach * reach - x * x)
			_press(_key_at(global_position + Vector2(x, -y if above else y)))


func _key_at(point: Vector2) -> int:
	return floori(fposmod((point - global_position).angle() - global_rotation, TAU) / _step) % _keys.size()


func _press(i: int) -> void:
	if _keys[i].pressed < 0.0:
		_keys[i].pressed = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	rotation += (TAU if clockwise else -TAU) / turn_time * delta
	var moving := false
	for key in _keys:
		if key.pressed < 0.0 or key.drop > GONE:
			continue
		moving = true
		key.pressed += delta
		if key.fallen:
			key.speed += GRAVITY * delta
			key.drop += key.speed * delta
			key.angle += key.spin * delta
		elif key.pressed >= fall_delay:
			key.fallen = true
			key.from = global_transform
			key.spin = randf_range(-TILT, TILT)
			key.shape.set_deferred("disabled", true)
	if moving:
		queue_redraw()


# Falling keys are drawn first, so they drop away behind the ones still standing.
func _draw() -> void:
	for falling: bool in [true, false]:
		for black: bool in [false, true]:
			for i in _keys.size():
				if _keys[i].fallen == falling and _keys[i].drop <= GONE:
					_draw_key(i, black)
	draw_set_transform(Vector2.ZERO)


func _draw_key(i: int, black: bool) -> void:
	if black and i % 7 not in PianoRun.BLACK_AFTER:
		return
	var key := _keys[i]
	var glow := clampf(key.pressed / 0.06, 0.0, 1.0)
	var start := i * _step
	var middle := start + _step / 2.0
	var center := Vector2.from_angle(middle) * (radius - KEY_LENGTH / 2.0)
	if key.fallen:
		# Straight down the screen from where it came off, however the wheel turns on.
		var place := key.from * center + Vector2(0, key.drop)
		var lands := Transform2D(key.from.get_rotation() + key.angle, place).translated_local(-center)
		draw_set_transform_matrix(global_transform.affine_inverse() * lands)
	else:
		var shake := sin(key.pressed * 90.0) * 1.8 * key.pressed / fall_delay if glow > 0.0 else 0.0
		draw_set_transform(Vector2.from_angle(middle) * -DIP * glow + Vector2.from_angle(middle).orthogonal() * shake)
	var outer := radius
	var inner := radius - KEY_LENGTH
	if black:
		var half := 12.0 / radius
		var edge := start + _step
		draw_colored_polygon(_wedge(edge - half, edge + half, radius - KEY_LENGTH * 0.55, outer), _paint(PianoRun.BLACK, glow))
		return
	draw_colored_polygon(_wedge(start, start + _step, inner, outer), _paint(PianoRun.EDGE, glow))
	var seam := SEAM / radius
	draw_colored_polygon(_wedge(start + seam, start + _step - seam, inner + 3.0, outer),
		_paint(PianoRun.WHITE.lerp(PianoRun.LIT, glow), glow))


# A slice of the ring between two angles.
func _wedge(from: float, to: float, inner: float, outer: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2.from_angle(from) * inner, Vector2.from_angle(from) * outer,
		Vector2.from_angle(to) * outer, Vector2.from_angle(to) * inner])


# Same as on the piano run: piano.gdshader reads the opacity as "how much colour is showing".
func _paint(color: Color, colored: float) -> Color:
	return Color(color, 0.5 + 0.5 * colored)
