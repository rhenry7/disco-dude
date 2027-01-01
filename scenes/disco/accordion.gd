# An accordion used as a moving platform. Its keyboard end stays put while the bellows stretch
# to the right and squeeze back in, over and over. The button end carries him along with it;
# on the bellows he is carried part of the way. He can jump up through it from below.
# Rotate it to stand it on end: 90 hangs down from a ceiling, -90 grows up from the floor. Then
# it is solid, so it blocks the way like a gate, and he can wall jump off its sides. Coming down
# on his head it stops until he moves.
# Its colours spread in from wherever Disco Dude first touches it, and stay.
# Goes under Blocks. Origin is the top-left corner, on the line he stands on.
# The editor shows it fully open, so you can see how far it reaches.
@tool
extends StaticBody2D
class_name Accordion

const HEIGHT := 104.0 # same as the piano run's keys
const ART := preload("res://platforms/3x/3x/accordion.png")
# Where things are in the art, in image pixels.
const BELLOWS_FROM := 240.0
const BELLOWS_TO := 518.0
const RIBS := [256.0, 289.0, 322.0, 355.0, 388.0, 421.0, 454.0, 487.0]
const RIB_WIDTH := 14.0
const RIB_GROWTH := 2.4 # ribs get this much wider when fully open

const ART_SCALE := HEIGHT / 478.0
const LEFT_END := BELLOWS_FROM * ART_SCALE
const RIGHT_END := (743.0 - BELLOWS_TO) * ART_SCALE
const CLOSED := 743.0 * ART_SCALE # about 162

## How long it is when fully open.
@export_range(200.0, 2000.0) var open_length := 520.0:
	set(value):
		open_length = value
		_resize()
## Seconds it takes to open, and the same again to close. Lower is harder.
@export_range(0.4, 5.0) var move_time := 1.3
## Seconds it waits at each end.
@export_range(0.0, 3.0) var hold_time := 0.6
## Where in its loop it starts: 0 = closed and about to open, 0.5 = open and about to close.
## Give neighbours different values to put them out of step.
@export_range(0.0, 1.0) var start_at := 0.0
## Seconds for the colour to spread across it.
@export var color_time := 0.9

var length := CLOSED
var _last_length := CLOSED # one physics step ago
var _time := 0.0
var _colored := false
var _shape := RectangleShape2D.new()
var _blocked := false # by someone under it


func _ready() -> void:
	$CollisionShape2D.shape = _shape
	if not Engine.is_editor_hint():
		move_time /= GameSettings.speed_scale()
		_time = start_at * _cycle()
	_resize()
	_last_length = length


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time = fmod(_time + delta, _cycle())
	_last_length = length
	_blocked = _hangs() and _someone_below(delta)
	_resize()
	if not _blocked and _hangs(): # after being held up it catches up, rather than jumping
		var fastest := 1.6 * (open_length - CLOSED) / move_time * delta
		_set_length(minf(length, _last_length + fastest))


## Standing on end, so solid and good for wall jumps.
func is_upright() -> bool:
	return absf(global_transform.x.normalized().y) > 0.7


func _hangs() -> bool:
	return global_transform.x.normalized().y > 0.7


# Is there a character right under the end of it? Someone sliding down its side doesn't count.
func _someone_below(delta: float) -> bool:
	var reach := 6.0 + 1.6 * (open_length - CLOSED) / move_time * delta
	var space := PhysicsShapeQueryParameters2D.new()
	space.shape = RectangleShape2D.new()
	space.shape.size = Vector2(reach, HEIGHT - 8.0)
	space.transform = global_transform * Transform2D(0.0, Vector2(length + reach / 2.0, HEIGHT / 2.0))
	space.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(space).any(func(hit): return hit.collider is CharacterBody2D)


## How far to carry someone standing at `feet` (in world space) this physics step.
func ride(feet: Vector2) -> Vector2:
	var bellows := _last_length - LEFT_END - RIGHT_END
	var share := clampf((to_local(feet).x - LEFT_END) / bellows, 0.0, 1.0)
	return global_transform.x * share * (length - _last_length)


## Called by the player on contact, with the contact point in world space.
func bring_to_color(contact: Vector2) -> void:
	if _colored:
		return
	_colored = true
	# Own copy of the material, so only this accordion gains colour. The shader works on the
	# art as it is when closed, so find the matching spot there.
	var paint: ShaderMaterial = material.duplicate()
	material = paint
	var size := Vector2(CLOSED, HEIGHT)
	var spot := to_local(contact)
	var origin := Vector2(_to_closed(spot.x), spot.y).clamp(Vector2.ZERO, size)
	paint.set_shader_parameter("platform_size", size)
	paint.set_shader_parameter("color_origin", origin)
	paint.set_shader_parameter("color_radius", 0.0)
	var reach := origin.max(size - origin).length() + 70.0
	create_tween().tween_property(paint, "shader_parameter/color_radius", reach, color_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _cycle() -> float:
	return (move_time + hold_time) * 2.0


# 0 = closed, 1 = open. The loop goes: open up, wait, close, wait.
func _openness() -> float:
	if Engine.is_editor_hint():
		return 1.0
	if _time < move_time + hold_time:
		return smoothstep(0.0, move_time, _time)
	return 1.0 - smoothstep(0.0, move_time, _time - move_time - hold_time)


func _to_closed(x: float) -> float:
	if x <= LEFT_END:
		return x
	if x >= length - RIGHT_END:
		return x - length + CLOSED
	return remap(x, LEFT_END, length - RIGHT_END, LEFT_END, CLOSED - RIGHT_END)


func _resize() -> void:
	if not is_node_ready():
		return
	var wanted := lerpf(CLOSED, open_length, _openness())
	_set_length(minf(wanted, length) if _blocked else wanted)


func _set_length(value: float) -> void:
	length = value
	$CollisionShape2D.one_way_collision = not is_upright()
	_shape.size = Vector2(length, HEIGHT)
	$CollisionShape2D.position = _shape.size / 2.0
	queue_redraw()


# The two ends never change shape. Between them the dark folds stretch and the ribs spread out.
func _draw() -> void:
	var from := LEFT_END
	var to := length - RIGHT_END
	var stretch := (to - from) / ((BELLOWS_TO - BELLOWS_FROM) * ART_SCALE)
	var rib := RIB_WIDTH * ART_SCALE * lerpf(1.0, RIB_GROWTH, inverse_lerp(CLOSED, open_length, length))
	var ribs: Array[float] = []
	for x: float in RIBS:
		ribs.append(from + (x + RIB_WIDTH / 2.0 - BELLOWS_FROM) * ART_SCALE * stretch)
	for i in RIBS.size() + 1:
		var left := from - 1.0 if i == 0 else ribs[i - 1]
		var right := to + 1.0 if i == RIBS.size() else ribs[i]
		# A plain sliver of the same fold in the art, so colour reaches each fold in turn.
		var source: float = (BELLOWS_TO if i == RIBS.size() else RIBS[i]) - 5.0
		_draw_piece(source, 3.0, left, right - left)
	for i in RIBS.size():
		_draw_piece(RIBS[i], RIB_WIDTH, ribs[i] - rib / 2.0, rib)
	_draw_piece(0.0, BELLOWS_FROM, 0.0, LEFT_END)
	_draw_piece(BELLOWS_TO, 743.0 - BELLOWS_TO, to, RIGHT_END)


# Draws an upright slice of the art, `source` and `source_width` in image pixels.
func _draw_piece(source: float, source_width: float, x: float, width: float) -> void:
	draw_texture_rect_region(ART, Rect2(x, 0, width, HEIGHT), Rect2(source, 0, source_width, 478.0))
