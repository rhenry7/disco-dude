# Disco Dude for the greyscale platformer levels. Origin is at his feet.
extends CharacterBody2D
class_name DiscoPlayer

signal died

const SPEED := 460.0
const ACCEL := 3400.0
const FRICTION := 4200.0
const GRAVITY := 2700.0
const JUMP_VELOCITY := 1180.0
const JUMP_CUT := 0.45 # letting go early keeps this much upward speed: tap = hop, hold = full jump
const MAX_FALL := 1500.0
# Ground covered by one full run cycle (two steps). Raise it for slower legs, lower for faster.
const STRIDE := 330.0
const JUMP_BUFFER_TIME := 0.12
const WALL_REACH := 8.0 # how close to a wall counts as touching it
const WALL_SLIDE := 230.0 # fastest he slides down a wall he is pushing against
const WALL_PUSH := 560.0
const WALL_JUMP := 1080.0
const SAME_WALL_JUMP := 760.0 # again off the same wall: saves him, but gains no height
const WALL_GRACE := 0.1 # can still wall jump this long after letting go
const WALL_LOCK := 0.16 # steering is ignored this long, so he gets clear of the wall
# "jump" is W in the project settings; these add Space/Enter/gamepad A and Up.
const JUMP_ACTIONS: Array[StringName] = [&"jump", &"ui_accept", &"ui_up"]
# The run sheet and the idle/jump art have different canvas sizes; these line up ball and feet.
const SPRITE_OFFSETS := {&"idle": Vector2(1, -96), &"jump": Vector2(1, -96), &"run": Vector2(3, -78)}

# Where the ball sits above his feet in each animation, so glow and shimmer stay centred on it.
const BALL_HEIGHT := {&"idle": -73.0, &"jump": -88.0, &"run": -70.0}

## Slide down walls and spring off them. Switched on from level 4.
@export var can_wall_jump := false
## How long after running off a ledge he can still jump.
@export var coyote_time := 0.1
## Cartoon style: he keeps running on thin air for that time instead of dropping straight away.
@export var coyote_run := false

var active := true
var _coyote := 0.0
var _buffer := 0.0
var _jumping := false
var _wall := 0 # side of the last wall touched: -1 left, 1 right
var _wall_grace := 0.0
var _wall_lock := 0.0
var _jumped_off := 0 # wall he last jumped from, until he lands
var _sliding := false
var _energy := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sprite_scale := sprite.scale.y
@onready var reflection: AnimatedSprite2D = $Reflection
@onready var glow: PointLight2D = $Glow
@onready var halo: Sprite2D = $Halo


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	var direction := Input.get_axis("ui_left", "ui_right") if active else 0.0
	_wall_lock -= delta
	if _wall_lock <= 0.0:
		velocity.x = move_toward(velocity.x, direction * SPEED, (ACCEL if direction else FRICTION) * delta)

	_coyote = coyote_time if is_on_floor() else _coyote - delta
	_buffer = JUMP_BUFFER_TIME if active and _jump_pressed() else _buffer - delta
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -JUMP_VELOCITY
		_jumping = true
		_buffer = 0.0
		_coyote = 0.0
	elif _running_on_air():
		velocity.y = 0.0
	if can_wall_jump and active:
		_update_wall(direction, delta)
	if _jumping and velocity.y < 0.0 and not _jump_held():
		velocity.y *= JUMP_CUT
		_jumping = false
	if velocity.y >= 0.0:
		_jumping = false

	move_and_slide()

	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var platform := hit.get_collider() as MusicPlatform
		if platform == null:
			continue
		platform.bring_to_color(hit.get_position())
		if platform.bouncy and hit.get_normal().y < -0.5:
			velocity.y = -platform.bounce_velocity
			platform.bounce()

	_animate(direction)


func _running_on_air() -> bool:
	return coyote_run and _coyote > 0.0 and not is_on_floor() and velocity.y >= 0.0


func _update_wall(direction: float, delta: float) -> void:
	_sliding = false
	if is_on_floor():
		_wall_grace = 0.0
		_jumped_off = 0
		return
	var side := _touching_wall()
	_wall_grace -= delta
	if side:
		_wall = side
		_wall_grace = WALL_GRACE
		_sliding = velocity.y > 0.0 and signf(direction) == side
		if _sliding:
			velocity.y = minf(velocity.y, WALL_SLIDE)
	if _buffer > 0.0 and _wall_grace > 0.0 and _coyote <= 0.0:
		velocity = Vector2(-_wall * WALL_PUSH, -(SAME_WALL_JUMP if _wall == _jumped_off else WALL_JUMP))
		sprite.flip_h = _wall > 0
		_jumped_off = _wall
		_wall_lock = WALL_LOCK
		_wall_grace = 0.0
		_buffer = 0.0
		_jumping = true
		_sliding = false


## -1 or 1 for ground blocks right beside him, 0 for none. Instruments don't count.
func _touching_wall() -> int:
	for side: int in [-1, 1]:
		var hit := move_and_collide(Vector2(side * WALL_REACH, 0), true)
		if hit and hit.get_collider() is SheetPlatform and absf(hit.get_normal().x) > 0.7:
			return side
	return 0


func _process(delta: float) -> void:
	# Moving makes the tiles twinkle a little quicker and the glow a touch brighter.
	_energy = move_toward(_energy, clampf(velocity.length() / SPEED, 0.0, 1.0), delta * 3.0)
	sprite.material.set_shader_parameter("energy", _energy)
	glow.energy = lerpf(0.5, 0.7, _energy)
	var ball_y: float = BALL_HEIGHT[sprite.animation]
	sprite.material.set_shader_parameter("ball_center", Vector2(0, ball_y / sprite_scale))
	halo.position.y = lerpf(halo.position.y, ball_y, 1.0 - exp(-20.0 * delta))
	glow.position.y = halo.position.y
	_update_reflection()


## Smashes him to pieces. `hit_from` is where the blow came from.
func die(hit_from: Vector2) -> void:
	if not active:
		return
	active = false
	set_physics_process(false)
	set_process(false)
	var center := Vector2(position.x, position.y + BALL_HEIGHT[sprite.animation])
	# Down a pit he is already out of sight, so smash at the bottom of the screen instead.
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	center.y = minf(center.y, view.end.y - 30.0)
	var push := (center - hit_from).normalized() * 260.0 + Vector2(0, -260)
	if hit_from.y > center.y + 200.0:
		push = Vector2(0, -900)
	get_parent().add_child.call_deferred(DiscoShatter.create(sprite, center, push, [get_rid()]))
	sprite.hide()
	reflection.hide()
	halo.hide()
	glow.position.y = center.y - position.y
	glow.energy = 2.2 # a flash on the world around him
	create_tween().tween_property(glow, "energy", 0.0, 0.6)
	_shake()
	died.emit()


func _shake() -> void:
	var tween := create_tween()
	for strength: float in [14.0, 11.0, 8.0, 5.0, 3.0]:
		tween.tween_property($Camera, "offset", Vector2.from_angle(randf() * TAU) * strength, 0.04)
	tween.tween_property($Camera, "offset", Vector2.ZERO, 0.05)


## Hands control over to the level once he has reached Daisy.
func celebrate(face_left: bool) -> void:
	active = false
	sprite.flip_h = face_left


func _jump_pressed() -> bool:
	return JUMP_ACTIONS.any(func(a): return Input.is_action_just_pressed(a))


func _jump_held() -> bool:
	return JUMP_ACTIONS.any(func(a): return Input.is_action_pressed(a))


func _animate(direction: float) -> void:
	if direction and _wall_lock <= 0.0:
		sprite.flip_h = direction < 0.0
	var wanted := &"jump"
	if is_on_floor() or _running_on_air():
		wanted = &"run" if absf(velocity.x) > 30.0 else &"idle"
	if sprite.animation != wanted:
		sprite.play(wanted)
	# The run animation is one cycle per second at normal rate, so this keeps his legs in
	# step with the ground: slow as he sets off, quicker at full speed.
	sprite.speed_scale = maxf(absf(velocity.x) / STRIDE, 0.4) if wanted == &"run" else 1.0
	sprite.offset = SPRITE_OFFSETS[wanted]
	# Leans back off the wall while sliding down it.
	sprite.rotation = lerp_angle(sprite.rotation, -0.16 * _wall if _sliding else 0.0, 0.3)
	if sprite.flip_h:
		sprite.offset.x *= -1.0


func _update_reflection() -> void:
	var query := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -8), global_position + Vector2(0, 100), 1, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	reflection.visible = active and not hit.is_empty() and hit.collider.has_method("surface_rect")
	if not reflection.visible:
		return
	var rect: Rect2 = hit.collider.surface_rect()
	reflection.animation = sprite.animation
	reflection.frame = sprite.frame
	reflection.flip_h = sprite.flip_h
	reflection.offset = sprite.offset * Vector2(1, -1)
	reflection.position.y = 2.0 * (rect.position.y - global_position.y)
	reflection.material.set_shader_parameter("surface_min", rect.position)
	reflection.material.set_shader_parameter("surface_max", rect.end)
