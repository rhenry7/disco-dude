# Shared logic for the greyscale levels. To add one: Scene > New Inherited Scene from
# disco_level.tscn, drop in blocks/notes/enemies, move Daisy, set level_width, and add
# the path to autoloads/LevelManager.gd.
extends Node2D
class_name DiscoLevel

const KILL_Y := 1700.0 # below this he has fallen into a pit

## Only for a level that isn't in LevelManager yet. The others are numbered by their place there.
@export var level_number := 1
@export var level_width := 5000.0
## Highest point the camera shows. Lower it (more negative) for levels that start high up.
@export var level_top := -600.0
## Shown at the bottom of the screen for a few seconds as the level starts.
@export var hint := ""
## The tune the notes play as he picks them up, in order, like "Ab4 Bb4 C#5". Middle C is C4.
## Blank = the usual rising phrase.
@export var melody := ""
## Each note keeps its own place in the tune (Note1 plays the first, Note2 the second...), so
## missing one doesn't shift the rest. Off = the tune plays in the order he picks them up.
@export var melody_by_note := false
## Wind instruments play in their own voices as he travels through them. Off = piano.
@export var real_wind_sounds := false
## The progress bar follows how high he is, not how far along. For climbs.
@export var progress_by_height := false

var _collected := 0
var _total_notes := 0
var _note_order: Array[Node] = []
var _start := Vector2.ZERO
var _enemies: Array[Area2D] = [] # records, drums and saws still in one piece

@onready var player: DiscoPlayer = $Player
@onready var daisy: DiscoDaisy = $Daisy
@onready var hud: DiscoHUD = $HUD
@onready var chime: NoteChime = $NoteChime
@onready var bloom: ColorBloom = $ColorBloom
@onready var camera: Camera2D = $Player/Camera


func _ready() -> void:
	# Keeps "next level" correct even when this scene is run on its own (F6).
	var index := LevelManager.levels.find(scene_file_path)
	if index >= 0:
		LevelManager.current_index = index

	_start = player.position
	camera.limit_left = 0
	camera.limit_right = int(level_width)
	camera.limit_top = int(level_top)
	player.died.connect(_on_player_died)
	daisy.met.connect(_on_daisy_met)
	for note: DiscoNote in $Notes.get_children():
		note.collected.connect(_on_note_collected)
	for area in find_children("*", "Area2D", true, false): # wherever they are in the level
		if area is RecordEnemy or area is SpinningDisc:
			_enemies.append(area)
			area.tree_exited.connect(_enemies.erase.bind(area)) # fell down a pit
	chime.set_melody(melody)
	DiscoShatter.warm_up(self, player.position)
	_note_order = $Notes.get_children()
	_total_notes = _note_order.size()
	var number := LevelManager.number_of(scene_file_path)
	hud.setup(number if number else level_number, _total_notes, hint)


func _physics_process(_delta: float) -> void:
	player.position.x = clampf(player.position.x, 40.0, level_width - 40.0)
	if player.position.y > KILL_Y:
		player.die(player.position + Vector2(0, 1000))
	_smash_enemies()
	var axis := Vector2.AXIS_Y if progress_by_height else Vector2.AXIS_X
	hud.set_progress(inverse_lerp(_start[axis], daisy.position[axis], player.position[axis]))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		LevelManager.restart_level()


# At the ending the records, drums and saws burst one by one as the colour washes over them.
func _smash_enemies() -> void:
	for enemy: Area2D in _enemies.duplicate():
		if enemy in _enemies and bloom.has_reached(to_local(enemy.visible_center())):
			_smash(enemy)


# Anything attached to it goes at the same time, or it would vanish without bursting.
func _smash(enemy: Area2D) -> void:
	for other: Area2D in _enemies.duplicate():
		if other == enemy or enemy.is_ancestor_of(other):
			_enemies.erase(other)
			other.smash(daisy.position, self)


func _on_note_collected(note: Collectible) -> void:
	_collected += 1
	if melody_by_note:
		chime.skip_to(_note_order.find(note))
	chime.play_next()
	hud.set_notes(_collected)


func _on_player_died() -> void:
	chime.play_crash()
	hud.stop_timer()
	if GameSettings.album_mode:
		LevelManager.album_over = true
		hud.controls.disable() # no skipping to another level instead
	await get_tree().create_timer(1.4, false).timeout
	LevelManager.restart_level()


func _on_daisy_met(who: DiscoPlayer) -> void:
	GameProgress.complete(scene_file_path, hud.time, _collected, _total_notes)
	LevelManager.level_time = 0.0 # playing it again starts a new count
	chime.play_chord()
	daisy.turn_towards(who.position.x)
	var side := 1.0 if who.position.x > daisy.position.x else -1.0
	who.celebrate(side > 0.0)
	# Stand next to her rather than on top of her.
	create_tween().tween_property(who, "position:x", daisy.position.x + side * 125.0, 0.25)
	hud.stop_timer()
	hud.fade_out()
	bloom.start(daisy.position + Vector2(side * 62.0, -65.0))
	await get_tree().create_timer(4.2, false).timeout
	LevelManager.level_completed()
