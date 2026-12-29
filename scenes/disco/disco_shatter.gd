# A character smashing: the current frame is cut into jagged pieces that fly off, tumble and
# bounce, along with square pixel sparks and a burst behind, all in that character's colours.
# Made in code by DiscoPlayer.die(), RecordEnemy.smash() and SpinningDisc.smash(); removes itself when it is done.
extends Node2D
class_name DiscoShatter

const BURST := preload("res://scenes/disco/fx/shatter_burst.gdshader")
const BURST_SIZE := 480.0
const BURST_TIME := 0.7
const PIECE := 21.0 # rough size of a shard, in pixels
const SPARKS := 46
const FORCE := 620.0
const GRAVITY := 1700.0
const LIFE := 1.5
const PIXEL := 4.0 # sparks snap to this grid
# Brightest to darkest.
const BALL_PALETTE: Array[Color] = [Color("f2fcff"), Color("d2def6"), Color("badef6"),
	Color("66aede"), Color("4296c6"), Color("4e7e96")]
const RECORD_PALETTE: Array[Color] = [Color("c9a8f0"), Color("b48ae0"), Color("9a6fd0"),
	Color("6b3fa0"), Color("452470"), Color("1c0c2e")]


class Piece:
	var pos: Vector2
	var vel: Vector2
	var angle := 0.0
	var spin := 0.0
	var life := LIFE
	var phase := randf() * TAU
	var color := Color.WHITE
	var size := 0.0 # sparks only
	var points: PackedVector2Array # shards only
	var uvs: PackedVector2Array


var _pieces: Array[Piece] = []
var _texture: Texture2D
var _palette: Array[Color]
var _sparks := Node2D.new()
var _age := 0.0
var _ignore: Array[RID] = []


## `center` is the middle of the character and `push` the way the blow knocks the pieces.
## `shards` optionally recolours the pieces cut from the art. `facing` leaves out the half of
## the art that points the other way, for things half buried in a surface.
static func create(sprite: AnimatedSprite2D, center: Vector2, push: Vector2, ignore: Array[RID],
		palette := BALL_PALETTE, shards: Material = null, facing := Vector2.ZERO) -> DiscoShatter:
	var shatter := DiscoShatter.new()
	shatter.position = center
	shatter.z_index = 3
	shatter._ignore = ignore
	shatter._palette = palette
	shatter._cut_up(sprite, (center - sprite.global_position) / sprite.global_scale.y, push, facing)
	shatter._add_sparks(push)
	shatter._add_burst()
	var flat := CanvasItemMaterial.new() # full colour, whatever the level's darkness
	flat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	shatter.material = shards if shards else flat
	shatter._sparks.material = flat
	shatter._sparks.draw.connect(shatter._draw_sparks)
	shatter.add_child(shatter._sparks)
	return shatter


## Draws one unseen dot of the burst as a level starts, so the graphics card has the shader
## ready and the first smash doesn't stutter.
static func warm_up(parent: Node2D, at: Vector2) -> void:
	var dot := ColorRect.new()
	dot.size = Vector2.ONE
	dot.position = at
	var look := ShaderMaterial.new()
	look.shader = BURST
	look.set_shader_parameter("progress", 1.0)
	dot.material = look
	parent.add_child(dot)
	dot.get_tree().create_timer(0.3).timeout.connect(dot.queue_free)


func _cut_up(sprite: AnimatedSprite2D, middle_of_art: Vector2, push: Vector2, facing: Vector2) -> void:
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var size := frame.get_size()
	var origin := Vector2.ZERO
	_texture = frame
	if frame is AtlasTexture:
		_texture = frame.atlas
		origin = frame.region.position - frame.margin.position

	# A grid with its corners nudged about, each square split in two: jagged triangles.
	var step := PIECE / sprite.scale.y
	var half := Vector2i(ceili(105.0 / PIECE), ceili(90.0 / PIECE))
	var corners := {}
	for y in range(-half.y, half.y + 1):
		for x in range(-half.x, half.x + 1):
			corners[Vector2i(x, y)] = middle_of_art + (Vector2(x, y) + Vector2(randf_range(-0.32, 0.32), randf_range(-0.32, 0.32))) * step
	for y in range(-half.y, half.y):
		for x in range(-half.x, half.x):
			var a: Vector2 = corners[Vector2i(x, y)]
			var b: Vector2 = corners[Vector2i(x + 1, y)]
			var c: Vector2 = corners[Vector2i(x + 1, y + 1)]
			var d: Vector2 = corners[Vector2i(x, y + 1)]
			for corner_set: Array in ([[a, b, c], [a, c, d]] if randf() < 0.5 else [[a, b, d], [b, c, d]]):
				var middle: Vector2 = (corner_set[0] + corner_set[1] + corner_set[2]) / 3.0
				var piece := Piece.new()
				var inside := (middle - middle_of_art).dot(facing) >= 0.0
				for corner: Vector2 in corner_set:
					var pixel := corner - sprite.offset
					if sprite.flip_h:
						pixel.x *= -1.0
					pixel += size / 2.0
					inside = inside and Rect2(Vector2.ZERO, size).has_point(pixel)
					piece.uvs.append((origin + pixel) / _texture.get_size())
					piece.points.append((corner - middle) * sprite.scale.y)
				if not inside:
					continue
				piece.pos = (middle - middle_of_art) * sprite.scale.y
				var out := piece.pos.normalized().rotated(randf_range(-0.35, 0.35))
				piece.vel = out * FORCE * randf_range(0.35, 1.0) + push * randf_range(0.4, 1.0)
				piece.spin = randf_range(-14.0, 14.0)
				piece.life = LIFE * randf_range(0.65, 1.0)
				_pieces.append(piece)


func _add_sparks(push: Vector2) -> void:
	for i in SPARKS:
		var spark := Piece.new()
		var out := Vector2.from_angle(randf() * TAU)
		spark.pos = out * randf_range(5.0, 40.0)
		spark.vel = out * FORCE * randf_range(0.5, 1.7) + push * randf_range(0.3, 1.0)
		spark.size = PIXEL * randi_range(1, 3)
		spark.color = _palette.pick_random()
		spark.life = LIFE * randf_range(0.35, 0.8)
		_pieces.append(spark)


func _add_burst() -> void:
	var burst := ColorRect.new()
	burst.size = Vector2.ONE * BURST_SIZE
	burst.position = -burst.size / 2.0
	burst.show_behind_parent = true
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = BURST
	look.set_shader_parameter("size_px", BURST_SIZE)
	look.set_shader_parameter("seed", randf() * 100.0)
	look.set_shader_parameter("progress", 0.0)
	look.set_shader_parameter("colors", PackedColorArray([
		_palette[0], _palette[2], _palette[3], _palette[4], _palette[5]]))
	burst.material = look
	add_child(burst)
	burst.ready.connect(func():
		var tween := burst.create_tween()
		tween.tween_property(look, "shader_parameter/progress", 1.0, BURST_TIME)
		tween.tween_callback(burst.queue_free))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	var space := get_world_2d().direct_space_state
	for piece in _pieces:
		if _age > piece.life:
			continue
		piece.vel.y += GRAVITY * delta
		piece.vel.x *= 1.0 - 0.9 * delta
		var move := piece.vel * delta
		if piece.vel.y > 0.0:
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
				to_global(piece.pos), to_global(piece.pos + move + Vector2(0, 4)), 1, _ignore))
			if hit and hit.normal.y < -0.5:
				piece.pos.y = to_local(hit.position).y - 4.0
				move = Vector2(move.x, 0.0)
				piece.vel = Vector2(piece.vel.x * 0.65, -piece.vel.y * randf_range(0.2, 0.45))
				piece.spin *= 0.5
		piece.pos += move
		piece.angle += piece.spin * delta
	queue_redraw()
	_sparks.queue_redraw()


func _draw() -> void:
	for piece in _pieces:
		if _age > piece.life or piece.size > 0.0:
			continue
		# Shards shrink away at the end and glint as they turn.
		var fade := clampf((piece.life - _age) / 0.3, 0.0, 1.0)
		var glint := 1.0 + 0.9 * pow(0.5 + 0.5 * sin(piece.angle * 2.0 + piece.phase), 6.0)
		draw_set_transform(piece.pos, piece.angle, Vector2.ONE * fade)
		if fade > 0.05:
			draw_colored_polygon(piece.points, Color(glint, glint, glint), piece.uvs, _texture)
		draw_set_transform(Vector2.ZERO)


func _draw_sparks() -> void:
	for piece in _pieces:
		if _age <= piece.life and piece.size > 0.0:
			_sparks.draw_rect(Rect2(piece.pos.snappedf(PIXEL), Vector2.ONE * piece.size), piece.color)
