# One line of text whose letters shift up into place one after another. Each letter stays
# hidden outside this control's box, so the word appears from within its own space.
@tool
class_name ShiftingText
extends Control

@export var text := "":
	set(value):
		text = value
		_shape()
@export var font: Font:
	set(value):
		font = value
		_shape()
@export var font_size := 60:
	set(value):
		font_size = value
		_shape()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## How far down the box the letters stand. 0 centres them.
@export var baseline := 0.0:
	set(value):
		baseline = value
		queue_redraw()
## Seconds each letter takes.
@export var duration := 0.5
## Seconds between one letter starting and the next.
@export var stagger := 0.04

var _line := TextLine.new()
var _time := INF # INF once every letter is in place
var _arriving := false # true while the text shifts in for the first time
var _old_color := Color.WHITE


func _init() -> void:
	clip_contents = true
	set_process(false)
	resized.connect(queue_redraw)


# Starts empty and shifts the letters in after `delay` seconds.
func shift_in(delay := 0.0) -> void:
	_arriving = true
	_time = -delay
	set_process(true)
	queue_redraw()


# Shifts the letters out of the top while the same word follows from below in `new_color`.
func roll(new_color: Color) -> void:
	if not _arriving:
		_old_color = color
		_time = 0.0
		set_process(true)
	color = new_color


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration + stagger * text.length():
		_time = INF
		_arriving = false
		set_process(false)
	queue_redraw()


func _shape() -> void:
	_line.clear()
	if font and text:
		_line.add_string(text, font, font_size)
	queue_redraw()


func _draw() -> void:
	var server := TextServerManager.get_primary_interface()
	var pen := Vector2((size.x - _line.get_line_width()) / 2.0, baseline)
	if baseline == 0.0:
		pen.y = (size.y + _line.get_line_ascent() - _line.get_line_descent()) / 2.0
	var glyphs := server.shaped_text_get_glyphs(_line.get_rid())
	for i in glyphs.size():
		var glyph := glyphs[i]
		var done := clampf((_time - i * stagger) / duration, 0.0, 1.0)
		var drop := size.y * pow(1.0 - done, 4.0) # quick at first, then settles
		var at: Vector2 = pen + glyph.offset
		if glyph.font_rid.is_valid():
			if done > 0.0:
				server.font_draw_glyph(glyph.font_rid, get_canvas_item(), glyph.font_size,
						at + Vector2(0.0, drop), glyph.index, color)
			if done < 1.0 and not _arriving:
				server.font_draw_glyph(glyph.font_rid, get_canvas_item(), glyph.font_size,
						at + Vector2(0.0, drop - size.y), glyph.index, _old_color)
		pen.x += glyph.advance
