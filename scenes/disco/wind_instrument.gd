# A wind instrument he can travel through, like a pipe. It swallows him, swells as he squeezes
# along the tubing, and blows him out of the other end.
#   Trumpet: straight across, through walls. Walk or jump into either end.
#   Sax: up. Jump into the bell, or stand on it and press down.
#   Trombone: down. In at the bell like the sax; he drops out of the mouthpiece. One way.
#   Horn: a cannon. Walk or jump into the bell and it shoots him up into the air.
# Grey until he goes through; its colour follows him along and stays.
# Goes under Blocks. Origin: the floor below the first end, which for the trumpet is the floor
# he walks in from. The others stand on that floor. The trumpet's valves hang below it, so
# leave a gap in the ground underneath.
@tool
extends Node2D
class_name WindInstrument

enum Kind { TRUMPET, SAX, TROMBONE, HORN }

const GAP := 4.0 # between points along the way through, in art pixels
const SHADER_POINTS := 48 # same as in wind.gdshader
const WALK_IN := 75.0 # from the floor to the middle of the trumpet's ends
const BODY := 70.0 # from his feet to his middle
const SMALL := 0.35 # his size inside
const GULP := 0.28 # seconds to go in, and to come out
const DEEP := 60.0 # how far inside he is when he is out of sight
const JUMPED := 0.12 # in the air at least this long counts as jumping in, not stepping on
const BELL := 60.0 # an end that opens at least this wide to each side can be jumped into from above
const VOICES := {Kind.TRUMPET: "trumpet", Kind.SAX: "sax", Kind.TROMBONE: "trombone", Kind.HORN: "horn"}
const LET_GO := 0.07 # seconds a note takes to give way to the next: one player, one note at a time
const MARGIN := 0.25 # room around the art for the swelling, as a share of its size

# Everything here is in art pixels. `way` runs down the middle of the tubing. `outs` are the
# directions the two ends face and `half` how wide they open. `solid` are shapes he can stand on.
static var SHAPES := {
	Kind.TRUMPET: {
		"art": preload("res://platforms/3x/3x/Asset 1@3x.png"), "scale": 1.6,
		"way": [Vector2(2, 117), Vector2(90, 117), Vector2(300, 119), Vector2(560, 114), Vector2(702, 113)],
		"outs": [Vector2.LEFT, Vector2.RIGHT], "half": [31.0, 113.0],
		"solid": [
			[Vector2(0, 87), Vector2(33, 87), Vector2(33, 148), Vector2(0, 148)],
			[Vector2(30, 103), Vector2(565, 101), Vector2(565, 127), Vector2(30, 130)],
			[Vector2(560, 101), Vector2(640, 62), Vector2(700, 0), Vector2(705, 226), Vector2(640, 165), Vector2(560, 127)]],
	},
	Kind.SAX: {
		"art": preload("res://platforms/3x/3x/Asset 4@3x.png"), "scale": 0.75,
		"way": [Vector2(331, 666), Vector2(290, 760), Vector2(250, 940), Vector2(225, 1040), Vector2(160, 1075), Vector2(90, 1030),
			Vector2(82, 940), Vector2(115, 760), Vector2(165, 480), Vector2(205, 220), Vector2(205, 130), Vector2(150, 70), Vector2(63, 28)],
		"outs": [Vector2.UP, Vector2.LEFT], "half": [125.0, 32.0],
		"solid": [
			[Vector2(222, 582), Vector2(260, 588), Vector2(439, 735), Vector2(438, 750), Vector2(395, 750), Vector2(325, 1010), Vector2(175, 970), Vector2(238, 640)],
			[Vector2(1, 980), Vector2(322, 1010), Vector2(240, 1130), Vector2(165, 1143), Vector2(80, 1120), Vector2(8, 1030)],
			[Vector2(187, 130), Vector2(238, 160), Vector2(155, 985), Vector2(2, 985)],
			[Vector2(95, 35), Vector2(195, 80), Vector2(238, 150), Vector2(187, 130), Vector2(90, 57)],
			[Vector2(38, 0), Vector2(103, 32), Vector2(90, 57), Vector2(24, 24)]],
	},
	Kind.TROMBONE: {
		"art": preload("res://platforms/3x/3x/Asset 2@3x.png"), "scale": 0.8,
		"way": [Vector2(112, 497), Vector2(109, 640), Vector2(98, 900), Vector2(92, 1150), Vector2(110, 1225), Vector2(160, 1254),
			Vector2(212, 1225), Vector2(232, 1150), Vector2(243, 800), Vector2(265, 200), Vector2(262, 50), Vector2(237, 14),
			Vector2(210, 50), Vector2(204, 200), Vector2(193, 560), Vector2(183, 820), Vector2(180, 874)],
		"outs": [Vector2.UP, Vector2.DOWN], "half": [112.0, 34.0],
		"solid": [
			[Vector2(0, 494), Vector2(224, 497), Vector2(222, 508), Vector2(130, 600), Vector2(95, 600), Vector2(4, 505)]],
	},
	Kind.HORN: {
		"art": preload("res://platforms/3x/3x/Asset 5@3x.png"), "scale": 1.15,
		"way": [Vector2(14, 312), Vector2(80, 318), Vector2(140, 322), Vector2(265, 334), Vector2(350, 305), Vector2(405, 240), Vector2(418, 180),
			Vector2(385, 90), Vector2(330, 47), Vector2(265, 34), Vector2(160, 70), Vector2(109, 170), Vector2(140, 240), Vector2(222, 290),
			Vector2(290, 260), Vector2(328, 130), Vector2(330, 55), Vector2(385, 90), Vector2(410, 100), Vector2(418, 4)],
		"outs": [Vector2.LEFT, Vector2.UP], "half": [120.0, 18.0],
		"solid": [
			[Vector2(0, 432), Vector2(22, 192), Vector2(70, 270), Vector2(140, 308), Vector2(140, 338), Vector2(60, 370)],
			[Vector2(95, 170), Vector2(120, 90), Vector2(170, 40), Vector2(265, 20), Vector2(350, 40), Vector2(410, 90), Vector2(433, 180),
				Vector2(405, 270), Vector2(340, 330), Vector2(265, 348), Vector2(140, 338)],
			[Vector2(401, 0), Vector2(437, 3), Vector2(424, 120), Vector2(398, 80)]],
	},
}

@export var kind := Kind.TRUMPET:
	set(value):
		kind = value
		_rebuild()
## 1 is the usual size for its kind.
@export_range(0.5, 3.0) var size := 1.0:
	set(value):
		size = value
		_rebuild()
## Points the other way.
@export var flipped := false:
	set(value):
		flipped = value
		_rebuild()
## How fast he goes through, in pixels per second.
@export var travel_speed := 1100.0
## How hard it blows him out sideways.
@export var blow := 420.0
## How hard it shoots him upwards.
@export var blow_up := 1500.0

var _points: PackedVector2Array # the way through, in local pixels
var _spacing := GAP
var _rider: DiscoPlayer
var _backwards := false
var _clock := 0.0
var _air := 0.0 # how long he has been off the ground
var _just_out := false # until he lands somewhere else, so he doesn't fall straight back in
var _came_from := Vector2.ZERO
var _colored := false
var _notes_played := 0
var _voice := AudioStreamPlayer.new()
var _own_notes := {} # recordings of this instrument, by MIDI note, if the level wants them
var _blown: AudioStreamPlayer # its note that is sounding now
var _solid := StaticBody2D.new()


func _ready() -> void:
	material = material.duplicate() # each has its own colour
	add_child(_solid)
	_voice.stream = NoteChime.SAMPLE
	_voice.bus = GameSettings.FX_BUS
	_voice.volume_db = -12.0
	_voice.max_polyphony = 6
	add_child(_voice)
	_rebuild()
	var level := owner as DiscoLevel
	if not Engine.is_editor_hint() and level and level.real_wind_sounds:
		for note: int in [53, 57, 60, 64, 67, 72]:
			_own_notes[note] = load("res://scenes/disco/fx/winds/%s_%d.wav" % [VOICES[kind], note])


# Keeps each one's own copy of the material out of the level files.
func _validate_property(property: Dictionary) -> void:
	if property.name == "material" and owner:
		property.usage &= ~PROPERTY_USAGE_STORAGE


# --- Travelling ---

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _rider:
		_carry(delta)
		return
	for player: DiscoPlayer in get_tree().get_nodes_in_group("player").filter(func(p): return p is DiscoPlayer):
		if not player.active:
			continue
		var landed := player.is_on_floor() and _air > JUMPED
		_air = 0.0 if player.is_on_floor() else _air + delta
		if player.is_on_floor() and not _is_at_an_end(player):
			_just_out = false
		for backwards: bool in [false, true]:
			if _wants_in(player, backwards, landed):
				_swallow(player, backwards)
				return


## Is he at this end and going in? `landed` means he has just come down out of the air. An end
## that faces down only lets him out.
func _wants_in(player: DiscoPlayer, backwards: bool, landed: bool) -> bool:
	var feet := to_local(player.global_position)
	var mouth := _mouth(backwards)
	var out := _way_out(backwards)
	var half := _half(backwards)
	if out == Vector2.UP:
		if not player.is_on_floor() or not _is_on_top(feet, backwards):
			return false
		return (landed and half >= BELL and not _just_out) \
				or (Input.is_action_pressed("ui_down") or Input.is_action_pressed("drop_down"))
	if out == Vector2.DOWN:
		return false
	var away := (feet.x - mouth.x) * out.x
	if away < -10.0 or away > 60.0 or Input.get_axis("ui_left", "ui_right") * out.x > -0.3:
		return false
	if not player.is_on_floor(): # jumping in: his middle has to be level with the opening
		return not _just_out and absf(feet.y - BODY - mouth.y) < half + 30.0
	var above_floor := feet.y - mouth.y
	return above_floor > 20.0 and above_floor < maxf(half, WALK_IN) + 25.0


# Standing on an end that faces up. Some bells are tilted, so allow for being a bit above or
# below the middle.
func _is_on_top(feet: Vector2, last: bool) -> bool:
	var half := _half(last)
	return absf(feet.x - _mouth(last).x) < half * 0.7 + 8.0 and absf(feet.y - _mouth(last).y) < half * 0.6 + 12.0


func _is_at_an_end(player: DiscoPlayer) -> bool:
	var feet := to_local(player.global_position)
	return [false, true].any(func(last): return _way_out(last) == Vector2.UP and _is_on_top(feet, last))


# How wide an end opens, to each side of its middle.
func _half(last: bool) -> float:
	return SHAPES[kind].half[1 if last else 0] * _scale()


func _swallow(player: DiscoPlayer, backwards: bool) -> void:
	_rider = player
	_backwards = backwards
	_clock = 0.0
	_notes_played = 0
	_came_from = to_local(player.global_position)
	material.set_shader_parameter("backwards", backwards)
	player.enter_pipe()


func _carry(delta: float) -> void:
	_clock += delta
	var whole := _whole()
	var through := maxf(whole - DEEP * 2.0, 1.0) / travel_speed
	var shrunk := SMALL
	var inside := 0.0
	if _clock < GULP:
		var part := smoothstep(0.0, 1.0, _clock / GULP)
		shrunk = lerpf(1.0, SMALL, part)
		inside = DEEP * part
		_rider.global_position = to_global(_came_from.lerp(_along(DEEP) + Vector2(0, BODY * SMALL), part))
	elif _clock < GULP + through:
		inside = DEEP + (_clock - GULP) * travel_speed
		_rider.global_position = to_global(_along(inside) + Vector2(0, BODY * SMALL))
		_play_run((_clock - GULP) / through)
	else:
		var part := clampf((_clock - GULP - through) / GULP, 0.0, 1.0)
		shrunk = lerpf(SMALL, 1.0, part)
		inside = whole - DEEP * (1.0 - part)
		var start := _along(whole - DEEP) + Vector2(0, BODY * SMALL)
		_rider.global_position = to_global(start.lerp(_landing(), part))
		if part >= 1.0:
			_blow_out()
			return
	_rider.show_in_pipe(shrunk, _clock < GULP or _clock > GULP + through)
	if not _colored:
		material.set_shader_parameter("reached", inside / whole + 0.02)
	# Swells up as he goes in and settles as he comes out.
	material.set_shader_parameter("swell", 0.45 * smoothstep(0.0, DEEP, minf(inside, whole - inside)))
	material.set_shader_parameter("him", _to_art(_along(inside)))


func _blow_out() -> void:
	var out := _way_out(not _backwards)
	_colored = true
	_just_out = true
	_air = 0.0
	material.set_shader_parameter("reached", 2.0)
	material.set_shader_parameter("swell", 0.0)
	var rider := _rider
	_rider = null
	match out:
		Vector2.UP:
			rider.leave_pipe(Vector2.ZERO)
			rider.bounce_up(blow_up)
		Vector2.DOWN:
			rider.leave_pipe(Vector2(0, blow))
		_:
			rider.leave_pipe(Vector2(out.x * blow, -blow * 0.6))


# Where his feet are once he is out.
func _landing() -> Vector2:
	var out := _way_out(not _backwards)
	var mouth := _mouth(not _backwards)
	if out == Vector2.UP:
		return mouth + Vector2(0, -4)
	if out == Vector2.DOWN:
		return mouth + Vector2(0, 130)
	# The horn stands on the floor, so the middle of its bell is higher than the others'.
	return mouth + Vector2(out.x * 60.0, (-mouth.y if kind == Kind.HORN else WALK_IN) - 2.0)


# A quick run of notes on the way: up, down, or up and back.
func _play_run(part: float) -> void:
	const RUNS := {Kind.TRUMPET: [-12, -8, -5, 0, -5, 0], Kind.SAX: [-19, -15, -12, -8, -5, 0],
		Kind.TROMBONE: [0, -5, -8, -12, -15, -19], Kind.HORN: [-19, -12, -15, -8, -12, 0]}
	var run: Array = RUNS[kind]
	if _notes_played >= run.size() or part < float(_notes_played) / run.size():
		return
	var at := run.size() - 1 - _notes_played if _backwards else _notes_played
	_notes_played += 1
	if _own_notes:
		_blow_note(_own_notes[72 + run[at]])
		return
	_voice.pitch_scale = pow(2.0, (run[at] - 7) / 12.0 + 1.0) # C major
	_voice.play()


func _blow_note(note: AudioStream) -> void:
	if is_instance_valid(_blown):
		var fade := _blown.create_tween()
		fade.tween_property(_blown, "volume_linear", 0.0, LET_GO)
		fade.tween_callback(_blown.queue_free)
	_blown = AudioStreamPlayer.new()
	_blown.stream = note
	_blown.bus = GameSettings.FX_BUS
	_blown.volume_db = _voice.volume_db
	_blown.finished.connect(_blown.queue_free)
	add_child(_blown)
	_blown.play()


# --- Shape ---

func _scale() -> float:
	return SHAPES[kind].scale * size


# The first end sits right above the origin.
func _from_art(pixel: Vector2) -> Vector2:
	var first: Vector2 = SHAPES[kind].way[0]
	var ground: float = first.y + WALK_IN / _scale() if kind == Kind.TRUMPET else float(SHAPES[kind].art.get_height())
	return Vector2((pixel.x - first.x) * (-1.0 if flipped else 1.0), pixel.y - ground) * _scale()


func _to_art(spot: Vector2) -> Vector2:
	var zero := _from_art(Vector2.ZERO)
	return (spot - zero) / _scale() * Vector2(-1.0 if flipped else 1.0, 1.0)


func _whole() -> float:
	return (_points.size() - 1) * _spacing


# `distance` counts from the end he went in at.
func _along(distance: float) -> Vector2:
	var at := clampf((_whole() - distance if _backwards else distance) / _spacing, 0.0, _points.size() - 1.001)
	return _points[int(at)].lerp(_points[int(at) + 1], fmod(at, 1.0))


func _mouth(last: bool) -> Vector2:
	return _points[-1] if last else _points[0]


func _way_out(last: bool) -> Vector2:
	var out: Vector2 = SHAPES[kind].outs[1 if last else 0]
	return Vector2(-out.x, out.y) if flipped and out.x else out


func _rebuild() -> void:
	if not is_node_ready():
		return
	# A smooth curve through the traced points.
	var way: Array = SHAPES[kind].way
	var curve := Curve2D.new()
	curve.bake_interval = GAP
	for i in way.size():
		var before: Vector2 = way[maxi(i - 1, 0)]
		var after: Vector2 = way[mini(i + 1, way.size() - 1)]
		var lean := (after - before).normalized()
		curve.add_point(way[i], -lean * way[i].distance_to(before) * 0.3, lean * way[i].distance_to(after) * 0.3)
	var count := floori(curve.get_baked_length() / GAP)
	_spacing = curve.get_baked_length() / count * _scale()
	_points.clear()
	for i in count + 1:
		_points.append(_from_art(curve.sample_baked(curve.get_baked_length() * i / count)))
	var marks := PackedVector2Array()
	for i in SHADER_POINTS:
		marks.append(curve.sample_baked(curve.get_baked_length() * i / (SHADER_POINTS - 1)))

	var art: Texture2D = SHAPES[kind].art
	material.set_shader_parameter("art", art)
	material.set_shader_parameter("art_size", art.get_size())
	material.set_shader_parameter("path", marks)
	material.set_shader_parameter("swell_size", 75.0 / _scale())

	for child in _solid.get_children():
		child.queue_free()
	for outline: Array in SHAPES[kind].solid:
		var corners := PackedVector2Array()
		for corner: Vector2 in outline:
			corners.append(_from_art(corner))
		var hull := ConvexPolygonShape2D.new()
		hull.set_point_cloud(corners)
		var shape := CollisionShape2D.new()
		shape.shape = hull
		_solid.add_child(shape)
	queue_redraw()


# The shader does the drawing. This only gives it an area to fill, a bit bigger than the art.
func _draw() -> void:
	var art_size: Vector2 = SHAPES[kind].art.get_size()
	var corners := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var uv := corner * (1.0 + MARGIN * 2.0) - Vector2.ONE * MARGIN
		uvs.append(uv)
		corners.append(_from_art(uv * art_size))
	draw_colored_polygon(corners, Color.WHITE, uvs)
