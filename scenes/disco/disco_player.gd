# Disco Dude for the greyscale platformer levels. Origin is at his feet.
extends CharacterBody2D
class_name DiscoPlayer

signal died

const SPEED := 460.0
const ACCEL := 3400.0
const FRICTION := 4200.0
# The jump arc: rises at one gravity, floats for a moment at the top, then drops faster.
const RISE_GRAVITY := 3000.0
const FALL_GRAVITY := 4200.0 # higher = snappier landings
const APEX_SPEED := 150.0 # moving up or down slower than this counts as the top of the jump
const APEX_GRAVITY := 0.5 # share of normal gravity felt there: lower = longer hang
const JUMP_VELOCITY := 1235.0
const JUMP_CUT := 0.45 # letting go early keeps this much upward speed: tap = hop, hold = full jump
const MAX_FALL := 1500.0
# Ground covered by one full run cycle (two steps). Raise it for slower legs, lower for faster.
const STRIDE := 330.0
const WHEEL_SNAP := 24.0 # keeps his feet on a piano wheel as it curves away under him
const JUMP_BUFFER_TIME := 0.12
const WALL_REACH := 8.0 # how close to a wall counts as touching it
const WALL_SLIDE := 230.0 # fastest he slides down a wall he is pushing against
const WALL_PUSH := 560.0
const WALL_JUMP := 1130.0
const SAME_WALL_JUMP := 785.0 # again off the same wall: saves him, but gains no height
const WALL_GRACE := 0.1 # can still wall jump this long after letting go
const WALL_LOCK := 0.16 # steering is ignored this long, so he gets clear of the wall
# On a PianoSlide. The speed is along the slope.
const SLIDE_SPEED := 1000.0
const SLIDE_BRAKED := 620.0 # while holding back up the slope
const SLIDE_ACCEL := 1500.0
const SLIDE_LAND := 320.0 # slowest he sets off
const SLOPE_SNAP := 24.0 # keeps his feet on slopes as he goes down them
# Off a slide he keeps his speed in the air, losing it this fast, or faster if he steers back.
const GLIDE_LOSS := 200.0
const GLIDE_BRAKE := 2400.0
# "jump" is W in the project settings; these add Space/Enter/gamepad A and Up.
const JUMP_ACTIONS: Array[StringName] = [&"jump", &"ui_accept", &"ui_up"]
# The run sheet and the idle/jump art have different canvas sizes; these line up ball and feet.
const SPRITE_OFFSETS := {&"idle": Vector2(1, -96), &"jump": Vector2(1, -96), &"run": Vector2(3, -78)}

# Where the ball sits above his feet in each animation, so glow and tint stay centred on it.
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
var _hang := false # will float at the top: jumps held all the way up, and drum bounces
var _wall := 0 # side of the last wall touched: -1 left, 1 right
var _wall_grace := 0.0
var _wall_lock := 0.0
var _jumped_off := 0 # wall he last jumped from, until he lands
var _sliding := false
var _energy := 0.0
var _carrier: Node2D # the accordion or cello he is standing on, if any
var _slide: PianoSlide # the one he is sliding down, if any
var _down := Vector2.ZERO # the way down it
var _slide_speed := 0.0
var _gliding := false # in the air with the speed from a slide

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sprite_scale := sprite.scale.y
@onready var glow: PointLight2D = $Glow
@onready var halo: Sprite2D = $Halo


func _physics_process(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		_hang = false
	velocity.y = minf(velocity.y + _gravity() * delta, MAX_FALL)
	var direction := Input.get_axis("ui_left", "ui_right") if active else 0.0
	_wall_lock -= delta
	if _slide:
		_go_down_slide(direction, delta)
	elif _gliding and not is_on_floor() and absf(velocity.x) > SPEED:
		var steering_back := direction * velocity.x < 0.0
		velocity.x = move_toward(velocity.x, direction * SPEED, (GLIDE_BRAKE if steering_back else GLIDE_LOSS) * delta)
	elif _wall_lock <= 0.0:
		_gliding = false
		velocity.x = move_toward(velocity.x, direction * SPEED, (ACCEL if direction else FRICTION) * delta)

	_coyote = coyote_time if is_on_floor() else _coyote - delta
	_buffer = JUMP_BUFFER_TIME if active and _jump_pressed() else _buffer - delta
	if _buffer > 0.0 and _coyote > 0.0:
		if _slide:
			velocity.x = _down.x * _slide_speed
			_slide = null
		velocity.y = -JUMP_VELOCITY
		_jumping = true
		_hang = true
		_buffer = 0.0
		_coyote = 0.0
	elif _running_on_air():
		velocity.y = 0.0
	if can_wall_jump and active:
		_update_wall(direction, delta)
	# Letting go on the way up cuts the jump short, with no float, so taps stay quick.
	if _jumping and velocity.y < -APEX_SPEED and not _jump_held():
		velocity.y *= JUMP_CUT
		_jumping = false
		_hang = false
	if velocity.y >= -APEX_SPEED:
		_jumping = false

	if _carrier:
		move_and_collide(_carrier.ride(global_position))
		_carrier = null
	var incoming := velocity
	move_and_slide()
	if not is_on_floor():
		floor_snap_length = 1.0
		if _slide: # off the end
			velocity = _down * _slide_speed
			_slide = null

	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider() is PianoRun and not hit.get_collider().is_upright() and hit.get_normal().y < -0.5:
			hit.get_collider().step_on(global_position.x)
		if hit.get_collider() is PianoWheel and hit.get_normal().y < -0.5:
			hit.get_collider().step_on(global_position, hit.get_position() - hit.get_normal() * 6.0)
			floor_snap_length = WHEEL_SNAP
		if hit.get_collider() is Accordion:
			hit.get_collider().bring_to_color(hit.get_position())
			if hit.get_normal().y < -0.5:
				_carrier = hit.get_collider()
		if hit.get_collider() is TiltingCello:
			hit.get_collider().bring_to_color(hit.get_position())
			_carrier = hit.get_collider()
			floor_snap_length = SLOPE_SNAP
		if hit.get_normal().y < -0.5:
			_step_onto(hit, incoming)
		if hit.get_collider() is NoteBlock and hit.get_normal().y > 0.5:
			hit.get_collider().hit()
		var platform := hit.get_collider() as MusicPlatform
		if platform == null:
			continue
		platform.bring_to_color(hit.get_position())
		if platform.bouncy and hit.get_normal().y < -0.5:
			bounce_up(platform.bounce_velocity)
			platform.bounce()
	# Following the ground down onto a slide doesn't count as a collision, so look under his feet.
	if _slide == null and is_on_floor():
		var under := move_and_collide(Vector2(0, 8), true)
		if under and under.get_collider() is PianoSlide:
			_step_onto(under, incoming)

	_animate(direction)


# Starts, carries on or ends sliding, depending on what is under him.
func _step_onto(hit: KinematicCollision2D, incoming: Vector2) -> void:
	var slide := hit.get_collider() as PianoSlide
	if slide == null:
		_slide = null
		_gliding = false
		if hit.get_collider() is SheetPlatform and hit.get_collider().rotation:
			floor_snap_length = SLOPE_SNAP
		return
	slide.bring_to_color(hit.get_position())
	if slide == _slide:
		return
	_slide = slide
	_gliding = true
	_down = Vector2.from_angle(slide.global_rotation)
	if _down.y < 0.0:
		_down = -_down
	_slide_speed = clampf(incoming.dot(_down), SLIDE_LAND, SLIDE_SPEED)
	floor_snap_length = SLOPE_SNAP


func _go_down_slide(direction: float, delta: float) -> void:
	var wanted := SLIDE_BRAKED if direction * _down.x < 0.0 else SLIDE_SPEED
	_slide_speed = move_toward(_slide_speed, wanted, SLIDE_ACCEL * delta)
	var into := Vector2(-_down.y, _down.x) * signf(_down.x) # presses him onto it
	velocity = _down * _slide_speed + into * 60.0


## Thrown up by a drum. Letting go of jump doesn't cut this short.
func bounce_up(speed: float) -> void:
	velocity.y = -speed
	_hang = true
	_jumping = false


func _gravity() -> float:
	var pull := RISE_GRAVITY if velocity.y < 0.0 else FALL_GRAVITY
	if _hang and absf(velocity.y) < APEX_SPEED:
		pull = RISE_GRAVITY * APEX_GRAVITY
	return pull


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
		_hang = true
		_sliding = false


## -1 or 1 for ground blocks, upright accordions or upright piano keys right beside him, 0 for none. Other
## instruments don't count.
func _touching_wall() -> int:
	for side: int in [-1, 1]:
		var hit := move_and_collide(Vector2(side * WALL_REACH, 0), true)
		if hit == null or absf(hit.get_normal().x) <= 0.7:
			continue
		var accordion := hit.get_collider() as Accordion
		if hit.get_collider() is SheetPlatform or (accordion and accordion.is_upright()):
			return side
		var piano := hit.get_collider() as PianoRun
		if piano and piano.is_upright():
			piano.cling(global_position + Vector2(0, -50))
			return side
	return 0


func _process(delta: float) -> void:
	# Moving makes the glow a touch brighter.
	_energy = move_toward(_energy, clampf(velocity.length() / SPEED, 0.0, 1.0), delta * 3.0)
	glow.energy = lerpf(0.5, 0.7, _energy)
	var ball_y: float = BALL_HEIGHT[sprite.animation]
	sprite.material.set_shader_parameter("ball_center", Vector2(0, ball_y / sprite_scale))
	halo.position.y = lerpf(halo.position.y, ball_y, 1.0 - exp(-20.0 * delta))
	glow.position.y = halo.position.y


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


## A wind instrument has swallowed him and moves him about until it calls leave_pipe().
func enter_pipe() -> void:
	active = false
	set_physics_process(false)
	set_process(false)
	velocity = Vector2.ZERO
	z_index = 0 # behind the instrument, in front of the ground
	halo.hide()
	sprite.rotation = 0.0
	sprite.play(&"idle")
	sprite.offset = SPRITE_OFFSETS[&"idle"]


## His size on the way through, and whether he can be seen. His glow shines either way.
func show_in_pipe(size: float, seen: bool) -> void:
	sprite.visible = seen
	sprite.scale = Vector2.ONE * sprite_scale * size
	glow.position.y = BALL_HEIGHT[&"idle"] * size


func leave_pipe(push: Vector2) -> void:
	show_in_pipe(1.0, true)
	halo.show()
	z_index = 2
	velocity = push
	_hang = false
	_jumping = false
	_coyote = 0.0
	_buffer = 0.0
	active = true
	set_physics_process(true)
	set_process(true)


## Hands control over to the level once he has reached Daisy.
func celebrate(face_left: bool) -> void:
	active = false
	sprite.flip_h = face_left


func _jump_pressed() -> bool:
	return JUMP_ACTIONS.any(func(a): return Input.is_action_just_pressed(a))


func _jump_held() -> bool:
	return JUMP_ACTIONS.any(func(a): return Input.is_action_pressed(a))


func _animate(direction: float) -> void:
	if _slide:
		sprite.flip_h = _down.x < 0.0
	elif direction and _wall_lock <= 0.0:
		sprite.flip_h = direction < 0.0
	var wanted := &"jump"
	if is_on_floor() or _running_on_air():
		wanted = &"run" if absf(velocity.x) > 30.0 and not _slide else &"idle"
	if sprite.animation != wanted:
		sprite.play(wanted)
	# The run animation is one cycle per second at normal rate, so this keeps his legs in
	# step with the ground: slow as he sets off, quicker at full speed.
	sprite.speed_scale = maxf(absf(velocity.x) / STRIDE, 0.4) if wanted == &"run" else 1.0
	if wanted == &"jump":
		# One pose for each part of the arc: launch, stretched out at the top, coming down.
		sprite.speed_scale = 0.0
		sprite.frame = 0 if velocity.y < -APEX_SPEED else 1 if velocity.y < APEX_SPEED else 2
	sprite.offset = SPRITE_OFFSETS[wanted]
	# Leans back off the wall while sliding down it.
	var lean := -0.16 * _wall if _sliding else 0.0
	if _slide: # surfs down it
		lean = _down.angle() if _down.x > 0.0 else _down.angle() - PI
	elif _carrier is TiltingCello:
		lean = _carrier.rotation
	sprite.rotation = lerp_angle(sprite.rotation, lean, 0.3)
	if sprite.flip_h:
		sprite.offset.x *= -1.0
