# A block with notes inside. Jump up into it from below and one pops out, already collected.
# When it is empty it goes dark, but stays solid. Fine to stand on, too.
# Its notes count towards the level's total. Goes under Blocks. Origin is the top-left corner.
@tool
extends StaticBody2D
class_name NoteBlock

const NOTE := preload("res://scenes/disco/disco_note.tscn")
const SIZE := 88.0 # two piano keys
const BUMP := 22.0 # how far it jumps when hit
const WHITE := Color("f2f2f4")
const EDGE := Color("a9a9b0")
const BLACK := Color("232326")
const EMPTY := Color("4a4a50")
const EMPTY_EDGE := Color("75757c")

## How many times it can be hit before it is empty.
@export_range(1, 10) var notes := 1

var _inside: Array[DiscoNote] = []
var _glow := 0.0:
	set(value):
		_glow = value
		queue_redraw()
var _lift := 0.0:
	set(value):
		_lift = value
		queue_redraw()


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = rect.size / 2.0
	add_child(shape)
	if Engine.is_editor_hint():
		return
	# Made now rather than when hit, so the level counts them in its total.
	var level_notes := get_node_or_null("../../Notes")
	if level_notes == null:
		return
	for i in notes:
		var note: DiscoNote = NOTE.instantiate()
		note.monitoring = false # only the block can give it to him
		note.hide()
		level_notes.add_child(note)
		note.global_position = global_position + Vector2(SIZE / 2.0, -50.0)
		_inside.append(note)


## Called by the player when his head hits it.
func hit() -> void:
	if _inside.is_empty():
		return
	var note: DiscoNote = _inside.pop_back()
	note.show()
	note.collect()
	var bump := create_tween()
	bump.tween_property(self, "_lift", -BUMP, 0.07).set_ease(Tween.EASE_OUT)
	bump.tween_property(self, "_lift", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glow = 1.0
	create_tween().tween_property(self, "_glow", 0.0, 0.5)


func _draw() -> void:
	var full := Engine.is_editor_hint() or not _inside.is_empty()
	draw_set_transform(Vector2(0, _lift))
	draw_rect(Rect2(0, 0, SIZE, SIZE), _paint(EDGE if full else EMPTY_EDGE))
	draw_rect(Rect2(6, 6, SIZE - 12, SIZE - 12), _paint(WHITE if full else EMPTY))
	for corner: Vector2 in [Vector2(15, 15), Vector2(73, 15), Vector2(15, 73), Vector2(73, 73)]:
		draw_circle(corner, 3.5, _paint(EDGE if full else EMPTY_EDGE))
	if not full:
		return
	# A quaver: head, stem and flag.
	draw_circle(Vector2(36, 60), 11.0, _paint(BLACK))
	draw_rect(Rect2(41, 22, 6, 39), _paint(BLACK))
	draw_colored_polygon(PackedVector2Array([Vector2(47, 22), Vector2(64, 36), Vector2(62, 48), Vector2(47, 36)]), _paint(BLACK))


# piano.gdshader reads the opacity as "how much of the colour is showing", from 0.5 to 1.
func _paint(color: Color) -> Color:
	return Color(color, 0.5 + 0.5 * _glow)
