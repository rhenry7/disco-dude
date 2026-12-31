# A pair of doors in the floor. They rattle when he stands on them, swing open to drop him
# through, then swing shut again, so he can come back to it. For a floor that falls for good,
# use a PianoRun.
# Goes under Blocks, level with the ground on each side. Origin is the top-left corner.
@tool
extends StaticBody2D
class_name TrapDoor

const THICKNESS := 38.0
const SWING := 0.16 # seconds to swing open; closing takes twice as long
const OPEN_ANGLE := 1.5 # radians, so nearly straight down
const RATTLE := 2.0 # pixels
const INK := Color(0.58, 0.58, 0.61) # the colours fx/ink.gdshader knows
const TOP_LINE := Color(1.0, 1.0, 1.0)

enum State { SHUT, RATTLING, OPEN }

@export_range(120.0, 600.0) var width := 300.0:
	set(value):
		width = value
		_rebuild()
## Seconds from stepping on it to it opening. Lower is harder.
@export_range(0.0, 3.0) var open_after := 0.45
## Seconds it stays open.
@export_range(0.3, 6.0) var stays_open := 1.4

var _state := State.SHUT
var _time := 0.0 # in this state
var _angle := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		open_after *= GameSettings.fall_scale()
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	match _state:
		State.SHUT:
			if _angle > 0.0:
				_swing(-delta / 2.0)
			elif _is_someone_in(Rect2(0, -6, width, 6)):
				_enter(State.RATTLING)
		State.RATTLING:
			queue_redraw()
			if _time >= open_after:
				_enter(State.OPEN)
				$CollisionShape2D.disabled = true
		State.OPEN:
			_swing(delta)
			if _time >= stays_open and not _is_someone_in(Rect2(0, 0, width, width / 2.0)):
				_enter(State.SHUT)
				$CollisionShape2D.disabled = false


func _enter(state: State) -> void:
	_state = state
	_time = 0.0


func _swing(amount: float) -> void:
	_angle = clampf(_angle + amount / SWING * OPEN_ANGLE, 0.0, OPEN_ANGLE)
	queue_redraw()


func _is_someone_in(area: Rect2) -> bool:
	var space := PhysicsShapeQueryParameters2D.new()
	space.shape = RectangleShape2D.new()
	space.shape.size = area.size
	space.transform = global_transform * Transform2D(0.0, area.get_center())
	space.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(space).any(func(hit): return hit.collider is CharacterBody2D)


func _rebuild() -> void:
	if not is_node_ready():
		return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, THICKNESS)
	$CollisionShape2D.shape = shape
	$CollisionShape2D.position = shape.size / 2.0
	queue_redraw()


# Each door hangs from its outer top corner.
func _draw() -> void:
	var shake := sin(_time * 80.0) * RATTLE if _state == State.RATTLING else 0.0
	for side: float in [1.0, -1.0]:
		var hinge := Vector2(0.0 if side > 0.0 else width, shake * side)
		var along := Vector2(cos(_angle) * side, sin(_angle)) # from the hinge to the door's free end
		var across := Vector2(-sin(_angle) * side, cos(_angle)) # through its thickness
		draw_set_transform_matrix(Transform2D(along, across, hinge))
		var long := width / 2.0 - 2.0
		draw_rect(Rect2(0, 0, long, THICKNESS), DiscoBlock.GROUND)
		draw_rect(Rect2(0, 0, long, 7), TOP_LINE)
		for x: float in [0.0, long - 5.0]:
			draw_rect(Rect2(x, 7, 5, THICKNESS - 7), INK)
		draw_rect(Rect2(0, THICKNESS - 5, long, 5), INK)
		draw_circle(Vector2(long - 24.0, THICKNESS / 2.0 + 2.0), 6.0, INK) # handle
	draw_set_transform(Vector2.ZERO)
