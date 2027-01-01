# The piano run: a bridge of grey piano keys that collapses behind him. Each key dips and
# lights up white when he steps on it, trembles, then drops straight down, still lit.
# Keys he jumps over stay put.
# Rotate it to stand it on end as a wall: he can wall jump off it, and keys he touches fall.
# -90 is for the left side of a shaft, 90 for the right side.
# Origin is the top-left corner, on the line he runs on.
@tool
extends StaticBody2D
class_name PianoRun

const KEY_WIDTH := 44.0
const KEY_LENGTH := 104.0
const BODY := 40.0 # half the height of him that presses keys when it stands on end
const GROW_BACK := 0.2 # seconds a returning key takes to appear
const FEET := 30.0 # half his width and a bit: any key holding him up counts as stepped on
const DIP := 6.0
const GRAVITY := 1900.0
const TILT := 0.22 # most a key leans as it falls, in radians per second
const GONE := 1800.0 # how far a key falls before it is forgotten
const BLACK_AFTER := [0, 1, 3, 4, 5] # white keys in each group of seven with a black key on their right

const WHITE := Color("f2f2f4")
const EDGE := Color("a9a9b0")
const BLACK := Color("232326")
const LIT := Color("ffffff") # from when he steps on it

@export_range(2, 120) var keys := 40:
	set(value):
		keys = value
		_reset()
## Seconds between stepping on a key and it falling. Lower is harder.
@export var fall_delay := 0.3
## Seconds after falling until a key comes back. 0 = never. Use it for walls, so he can try again.
@export_range(0.0, 10.0) var returns_after := 0.0


class PianoKey:
	var pressed := -1.0 # seconds since he stepped on it, -1 = not yet
	var fallen := false
	var age := 1.0 # seconds since it came back
	var drop := 0.0
	var speed := 0.0
	var angle := 0.0
	var spin := 0.0


var _keys: Array[PianoKey] = []


func _ready() -> void:
	if not Engine.is_editor_hint():
		fall_delay *= GameSettings.fall_scale()
	_reset()


func _reset() -> void:
	if not is_node_ready():
		return
	_keys.clear()
	for i in keys:
		_keys.append(PianoKey.new())
	_rebuild_floor()
	queue_redraw()


## Called by the player while he stands on it. `x` is where his feet are, in world space.
func step_on(x: float) -> void:
	_press((x - global_position.x) / global_scale.x, FEET / global_scale.x)


## Called by the player while he is against it as a wall. `middle` is his middle, in world space.
func cling(middle: Vector2) -> void:
	_press(to_local(middle).x, BODY)


## Standing on end, so good for wall jumps.
func is_upright() -> bool:
	return absf(global_transform.x.normalized().y) > 0.7


func _press(at: float, reach: float) -> void:
	for i in range(maxi(floori((at - reach) / KEY_WIDTH), 0), mini(floori((at + reach) / KEY_WIDTH) + 1, keys)):
		if _keys[i].pressed < 0.0:
			_keys[i].pressed = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var moving := false
	var broke := false
	for i in keys:
		var key := _keys[i]
		if key.age < GROW_BACK:
			key.age += delta
			moving = true
		if key.pressed < 0.0 or (key.drop > GONE and returns_after <= 0.0):
			continue
		moving = true
		key.pressed += delta
		if key.fallen and returns_after > 0.0 and key.pressed > fall_delay + returns_after and not _is_blocked(i):
			_keys[i] = PianoKey.new()
			_keys[i].age = 0.0
			broke = true
		elif key.fallen:
			key.speed += GRAVITY * delta
			key.drop += key.speed * delta
			key.angle += key.spin * delta
		elif key.pressed >= fall_delay:
			key.fallen = true
			key.spin = randf_range(-TILT, TILT)
			broke = true
	if broke:
		_rebuild_floor()
	if moving:
		queue_redraw()


# Is he where this key would come back?
func _is_blocked(i: int) -> bool:
	var space := PhysicsShapeQueryParameters2D.new()
	space.shape = RectangleShape2D.new()
	space.shape.size = Vector2(KEY_WIDTH, KEY_LENGTH) + Vector2.ONE * 12.0
	space.transform = global_transform * Transform2D(0.0, Vector2((i + 0.5) * KEY_WIDTH, KEY_LENGTH / 2.0))
	return get_world_2d().direct_space_state.intersect_shape(space).any(func(hit): return hit.collider is CharacterBody2D)


# One solid rectangle for each unbroken stretch, so he never trips on the joins between keys.
func _rebuild_floor() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			child.queue_free()
	var from := -1
	for i in keys + 1:
		var solid := i < keys and not _keys[i].fallen
		if solid and from < 0:
			from = i
		elif not solid and from >= 0:
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = Vector2((i - from) * KEY_WIDTH, KEY_LENGTH)
			shape.position = Vector2((i + from) * KEY_WIDTH, KEY_LENGTH) / 2.0
			add_child(shape)
			from = -1


# Falling keys are drawn first, so they drop away behind the ones still standing.
func _draw() -> void:
	for falling: bool in [true, false]:
		for black: bool in [false, true]:
			for i in _keys.size():
				if _keys[i].fallen == falling and _keys[i].drop <= GONE:
					_draw_key(i, black)
	draw_set_transform(Vector2.ZERO)


func _draw_key(i: int, black: bool) -> void:
	if black and (i % 7 not in BLACK_AFTER or i == keys - 1):
		return
	var key := _keys[i]
	var glow := clampf(key.pressed / 0.06, 0.0, 1.0)
	var offset := Vector2(0, key.drop).rotated(-global_rotation) # always straight down
	if not is_upright():
		offset.y += DIP * glow
	if glow > 0.0 and not key.fallen:
		offset.x = sin(key.pressed * 90.0) * 1.8 * key.pressed / fall_delay
	draw_set_transform(Vector2((i + 0.5) * KEY_WIDTH, KEY_LENGTH / 2.0) + offset, key.angle,
			Vector2.ONE * clampf(key.age / GROW_BACK, 0.05, 1.0))
	var box := Rect2(-KEY_WIDTH / 2.0, -KEY_LENGTH / 2.0, KEY_WIDTH, KEY_LENGTH)
	if black:
		draw_rect(Rect2(box.end.x - 12.0, box.position.y, 24.0, KEY_LENGTH * 0.55), _paint(BLACK, glow))
		return
	draw_rect(box, _paint(EDGE, glow))
	draw_rect(Rect2(box.position + Vector2(1.5, 0), box.size - Vector2(3, 3)), _paint(WHITE.lerp(LIT, glow), glow))


# piano.gdshader reads the opacity as "how much of the colour is showing", from 0.5 to 1.
func _paint(color: Color, colored: float) -> Color:
	return Color(color, 0.5 + 0.5 * colored)
