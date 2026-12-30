# Solid ground with sheet music layered on its face, taken from the GroundNotes art.
# Two layers share one size and line weight and differ only in brightness: a clear one
# whose top staff line is the surface he runs on, and a faint one behind it.
# Origin is the top-left corner.
@tool
extends StaticBody2D
class_name SheetPlatform

const TOP_LINE := Color(1.0, 1.0, 1.0)
const INK := Color(0.58, 0.58, 0.61)
const FAINT_INK := Color(0.295, 0.295, 0.32) # the block itself is about 0.25
const ABOVE_LINE := 0.25 # opacity of the bits that poke up above the running line

## Same for every platform, so notes and lines always match. Change it here, not per platform.
const MUSIC_SCALE := 1.8
## The last page has notes stacked high above the staff, right where he runs, so it is
## only used for the faint layer.
const CLEAR_PAGES := 2
const FAINT_OFFSET := 112.0 # drops the faint page into the gap between the clear staves
const FAINT_SPACING := 400.0 # faint pages repeat downwards on tall blocks
const WALL_SPACING := 520.0 # clear pages repeat downwards on climbing walls

## Pixel positions inside the art: left edge, top staff line, and the bar lines that are
## good places to start (the last one is where the page wraps round).
const PAGES := [
	{"art": preload("res://GroundNotes/Untitled_Artwork-3 9.png"), "left": 70.0, "top": 51.0,
		"bars": [254.0, 385.0, 517.0, 650.0, 781.0, 914.0, 1060.0, 1192.0]},
	{"art": preload("res://GroundNotes/Untitled_Artwork-2 10.png"), "left": 70.0, "top": 46.0,
		"bars": [212.0, 336.0, 460.0, 615.0, 769.0, 887.0, 1007.0, 1167.0]},
	{"art": preload("res://GroundNotes/Untitled_Artwork-1 14.png"), "left": 92.0, "top": 59.0,
		"bars": [293.0, 447.0, 601.0, 754.0, 900.0, 1045.0, 1190.0]},
]

@export var width := 900.0:
	set(value):
		width = value
		_rebuild()
@export var ground_depth := 460.0:
	set(value):
		ground_depth = value
		_rebuild()
## Start with the clefs. One per level is plenty.
@export var show_clef := false:
	set(value):
		show_clef = value
		_rebuild()
## Picks the page and the measure it starts on, so neighbouring platforms differ.
@export_range(0, 20) var piece := 0:
	set(value):
		piece = value
		_rebuild()


## Draws the running line down these sides too, marking walls to jump between.
@export_flags("Left", "Right") var wall_edges := 0:
	set(value):
		wall_edges = value
		queue_redraw()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, ground_depth)
	$CollisionShape2D.shape = rect
	$CollisionShape2D.position = rect.size / 2.0
	queue_redraw()


func _draw() -> void:
	_draw_block()

	var y := FAINT_OFFSET
	var row := 0
	while y < ground_depth:
		_draw_music(PAGES[(piece % CLEAR_PAGES + 1 + row) % PAGES.size()], piece + 3 + row * 2, false, y, FAINT_INK)
		y += FAINT_SPACING
		row += 1

	_draw_music(PAGES[piece % CLEAR_PAGES], piece, show_clef, 0.0, INK)
	if wall_edges: # walls are seen from top to bottom, so the music carries on down them
		y = WALL_SPACING
		row = 1
		while y < ground_depth:
			_draw_music(PAGES[(piece + row) % CLEAR_PAGES], piece + row * 3, false, y, INK)
			y += WALL_SPACING
			row += 1
	draw_rect(Rect2(0, 0, width, 9), TOP_LINE)
	if wall_edges & 1:
		draw_rect(Rect2(0, 0, 7, _edge_depth()), TOP_LINE)
	if wall_edges & 2:
		draw_rect(Rect2(width - 7, 0, 7, _edge_depth()), TOP_LINE)


# How far down the sides the running line goes.
func _edge_depth() -> float:
	return ground_depth


func _draw_block() -> void:
	draw_rect(Rect2(0, 0, width, ground_depth), DiscoBlock.GROUND)


## Fills the platform's width with one line of music whose top staff line is at height `y`.
func _draw_music(page: Dictionary, start_bar: int, from_clef: bool, y: float, color: Color) -> void:
	var bars: Array = page.bars
	var last: float = bars[-1]
	var from: float = page.left if from_clef else bars[start_bar % (bars.size() - 1)]
	var x := 0.0
	while x < width:
		var span := minf(last - from, (width - x) / MUSIC_SCALE)
		_draw_strip(page, Rect2(from, 0, span, page.art.get_height()), Vector2(x, y), color)
		x += span * MUSIC_SCALE
		from = bars[0]


## Draws part of a page, dimming what lies above the surface and cutting at the block's bottom.
func _draw_strip(page: Dictionary, source: Rect2, at: Vector2, color: Color) -> void:
	var surface: float = clampf(page.top - at.y / MUSIC_SCALE, 0.0, source.size.y)
	var bottom: float = clampf(page.top + (ground_depth - at.y) / MUSIC_SCALE, 0.0, source.size.y)
	for part: Array in [[0.0, surface, Color(color, ABOVE_LINE)], [surface, bottom, color]]:
		var height: float = part[1] - part[0]
		if height <= 0.0 or (part[0] == 0.0 and at.y > 0.0 and part[1] == surface):
			continue
		var top_y: float = at.y + (part[0] - page.top) * MUSIC_SCALE
		_print_music(page.art,
			Rect2(at.x, top_y, source.size.x * MUSIC_SCALE, height * MUSIC_SCALE),
			Rect2(source.position.x, part[0], source.size.x, height), part[2])


func _print_music(art: Texture2D, to: Rect2, from: Rect2, color: Color) -> void:
	draw_texture_rect_region(art, to, from, color)
