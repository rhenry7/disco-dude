# Title screen. One row of choices, moved through with left/right or A/D; Options and
# TrackList open a list above it, moved through with up/down or W/S. The mouse works too.
# One pointer shows what is selected. The open choice in the row stays white.
# Moving through the menu clicks like a switch. Each level in the TrackList has its own piano note, climbing a scale from Level 1,
# and picking it plays a chord to match. Play sounds the chord
# of the level it is about to open.
# Switching an option plays a C5.
# The text shifts in when the screen opens, and a choice shifts again when it is selected.
extends Node2D

const CLICK := preload("res://scenes/disco/fx/click.wav")
const BRIGHT := Color(1, 1, 1)
const DIM := Color(0.55, 0.55, 0.58)
const LEVEL_PREFIX := "res://scenes/disco/disco_"
const GAP := 14.0 # between a list and the row below it
const POINTER_GAP := 36.0 # from the pointer to the word in the row
const ROW_INSET := 22.0 # where the pointer sits inside a list
const SCORES_WIDTH := 570.0 # of the TrackList, once there are best scores to show
const EDGE := 40.0 # keeps lists this far from the sides of the screen
const STORY_DELAY := 0.55 # seconds after the title starts
const MENU_DELAY := 0.85
# Seconds each star takes to shift out and back in: top, left, right, bottom. Uneven, so they drift apart.
const STAR_CYCLES: Array[float] = [7.1, 9.3, 5.7, 11.3]
const STAR_SMALL := 0.35 # size a star shrinks to as it fades away
const START_DELAY := 0.35 # lets the word Play shift before the level opens

var _choice := 0
var _row := 0
var _open: PanelContainer # the list being shown, if any
var _starting := false # Play was chosen and its word is still shifting
var _tracks: Array[int] = [] # places in LevelManager.levels
var _chime := NoteChime.new()
var _clicker := AudioStreamPlayer.new()

@onready var choices: Array[Button] = [$Menu/Play, $Menu/Options, $Menu/TrackList]
# What the player sees of each choice. The buttons themselves are invisible.
@onready var words: Array[ShiftingText] = [$Menu/Play/Word, $Menu/Options/Word, $Menu/TrackList/Word]
@onready var options: PanelContainer = $OptionsPanel
@onready var track_list: PanelContainer = $TrackPanel
@onready var hard_mode: Button = $OptionsPanel/Rows/HardMode
@onready var shuffle_mode: Button = $OptionsPanel/Rows/ShuffleMode
@onready var music: Button = $OptionsPanel/Rows/Music
@onready var sound_fx: Button = $OptionsPanel/Rows/SoundFX
@onready var pointer: Polygon2D = $Pointer
@onready var track_rows: VBoxContainer = $TrackPanel/Scroll/Rows


func _ready() -> void:
	add_child(_chime)
	_clicker.stream = CLICK
	_clicker.bus = GameSettings.FX_BUS
	_clicker.volume_db = -8.0
	add_child(_clicker)
	_add_tracks()
	for i in choices.size():
		choices[i].mouse_entered.connect(_on_choice_hovered.bind(i))
		choices[i].pressed.connect(_on_choice_clicked.bind(i))
	for panel: PanelContainer in [options, track_list]:
		panel.hide()
		var rows := _rows_of(panel)
		for i in rows.size():
			rows[i].mouse_entered.connect(_select_row.bind(i, false))
			rows[i].pressed.connect(_use_row.bind(i))
	_refresh()
	_shift_everything_in()
	# The row has no layout until the first frame, and the pointer shouldn't fly in from a corner.
	pointer.hide()
	set_process(false)
	await get_tree().process_frame
	_place_pointer(1.0)
	set_process(true)


func _process(delta: float) -> void:
	_place_pointer(1.0 - exp(-28.0 * delta))


func _shift_everything_in() -> void:
	$Title/Disco.shift_in()
	$Title/Dude.shift_in(0.2)
	for line: ShiftingText in $Story.get_children(): # add or remove lines freely
		line.shift_in(STORY_DELAY + 0.12 * line.get_index())
	for i in words.size():
		words[i].shift_in(MENU_DELAY + 0.1 * i)
	for star: Node2D in $Stars.get_children():
		star.scale = Vector2.ZERO
		var arrive := create_tween()
		arrive.tween_property(star, "scale", Vector2.ONE, 0.5) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
				.set_delay(0.6 + 0.08 * star.get_index())
		arrive.tween_callback(_twinkle.bind(star))
	pointer.modulate.a = 0.0
	create_tween().tween_property(pointer, "modulate:a", 1.0, 0.2).set_delay(MENU_DELAY + 0.25)


# Softly shrinks and fades a star away and back again, for as long as the screen is open.
func _twinkle(star: Node2D) -> void:
	var half: float = STAR_CYCLES[star.get_index() % STAR_CYCLES.size()] / 2.0
	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(star, "scale", Vector2.ONE * STAR_SMALL, half)
	tween.parallel().tween_property(star, "modulate:a", 0.0, half)
	tween.tween_property(star, "scale", Vector2.ONE, half)
	tween.parallel().tween_property(star, "modulate:a", 1.0, half)


# Slides the pointer towards the selection. `weight` 1 jumps straight there.
func _place_pointer(weight: float) -> void:
	var word := choices[_choice].get_global_rect()
	var target := Vector2(word.position.x - POINTER_GAP, word.get_center().y - 3.0)
	pointer.visible = true
	if _open:
		var row := _rows_of(_open)[_row].get_global_rect()
		target = Vector2(row.position.x + ROW_INSET, row.get_center().y - 2.0)
		# The mouse wheel can scroll the selected level out of sight.
		pointer.visible = _open.get_global_rect().has_point(target)
	pointer.position = pointer.position.lerp(target, weight)


# One entry for each disco level, in play order, so new levels turn up by themselves. Beaten
# levels show the best time and the most notes collected.
func _add_tracks() -> void:
	var template: Button = track_rows.get_child(0)
	for i in LevelManager.levels.size():
		if not LevelManager.levels[i].begins_with(LEVEL_PREFIX):
			continue
		var row: Button = template if _tracks.is_empty() else template.duplicate()
		if row != template:
			track_rows.add_child(row)
		var number := LevelManager.levels[i].trim_prefix(LEVEL_PREFIX).to_int()
		row.set_meta("label", "Level %d" % number)
		row.get_node("Time").text = GameProgress.best_time(LevelManager.levels[i])
		row.get_node("Notes").text = GameProgress.best_notes(LevelManager.levels[i])
		if row.get_node("Time").text:
			$TrackPanel/Scroll.custom_minimum_size.x = SCORES_WIDTH
		_tracks.append(i)


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	var view := get_viewport() # this screen may be gone by the end, if a level was started
	if _pressed(event, [&"ui_left", &"ui_focus_prev"]):
		_choose(_choice - 1)
	elif _pressed(event, [&"ui_right", &"ui_focus_next"]):
		_choose(_choice + 1)
	elif _pressed(event, [&"ui_accept"], false):
		if _open:
			_use_row(_row)
		else:
			_on_choice_clicked(_choice)
	elif _pressed(event, [&"ui_up", &"jump"]):
		if _open:
			_select_row(_row - 1)
		elif _choice > 0: # lists open upwards, so up goes into them
			_show_list()
	elif _pressed(event, [&"ui_down", &"drop_down"]):
		if _open:
			_select_row(_row + 1)
	elif _open and _pressed(event, [&"ui_cancel"], false):
		_clicker.play()
		_close()
	else:
		return
	view.set_input_as_handled()


func _pressed(event: InputEvent, actions: Array[StringName], repeat := true) -> bool:
	for action in actions:
		if event.is_action_pressed(action, repeat, action == &"ui_focus_prev" or action == &"ui_focus_next"):
			# A stick sends many events for one push; only the first counts.
			return not event is InputEventJoypadMotion or Input.is_action_just_pressed(action)
	return false


func _choose(index: int) -> void:
	_close()
	var previous := _choice
	_choice = wrapi(index, 0, choices.size())
	if _choice != previous:
		_clicker.play()
		words[_choice].roll(BRIGHT)
	_refresh()


func _on_choice_hovered(index: int) -> void:
	if not _open and not _starting and index != _choice:
		_choose(index)


func _on_choice_clicked(index: int) -> void:
	if _starting:
		return
	_clicker.play()
	var was_open := _open != null and index == _choice
	if index == _choice and not was_open:
		words[index].roll(BRIGHT)
	_choose(index)
	if index == 0:
		_starting = true
		var first := LevelManager.first_of_run()
		_chime.play_level_chord(_tracks.find(first))
		await get_tree().create_timer(START_DELAY).timeout
		LevelManager.play_level(first)
	elif not was_open:
		_show_list()


func _show_list() -> void:
	_open = options if _choice == 1 else track_list
	_open.show()
	_row = -1 # nothing yet, so the first level sounds its note too
	_select_row(0)
	# Sits right above its name in the row.
	var name_rect := choices[_choice].get_global_rect()
	_open.reset_size()
	var x := name_rect.get_center().x - _open.size.x / 2.0
	_open.position.x = clampf(x, EDGE, get_viewport_rect().size.x - _open.size.x - EDGE)
	_open.position.y = name_rect.position.y - _open.size.y - GAP


func _close() -> void:
	if _open:
		_open.hide()
		_open = null
		_refresh()


func _rows_of(panel: PanelContainer) -> Array[Button]:
	var rows: Array[Button] = []
	rows.assign((track_rows if panel == track_list else $OptionsPanel/Rows).get_children())
	return rows


func _select_row(index: int, scroll := true) -> void:
	var rows := _rows_of(_open)
	var previous := _row
	_row = wrapi(index, 0, rows.size())
	if _row != previous:
		if _open == track_list:
			_chime.play_scale(_row)
		else:
			_clicker.play()
	_refresh()
	if scroll and _open == track_list:
		$TrackPanel/Scroll.ensure_control_visible.call_deferred(rows[_row])


func _use_row(index: int) -> void:
	_row = index
	if _open == track_list:
		_chime.play_level_chord(index)
		LevelManager.start_run(_tracks[index])
	elif index == hard_mode.get_index():
		GameSettings.hard_mode = not GameSettings.hard_mode
	elif index == shuffle_mode.get_index():
		GameSettings.shuffle_mode = not GameSettings.shuffle_mode
	elif index == music.get_index():
		GameSettings.music = not GameSettings.music
	else:
		GameSettings.sound_fx = not GameSettings.sound_fx
	if _open == options:
		# After the setting changes, so turning the effects on is heard.
		_clicker.play()
		_chime.play_switch()
	_refresh()


func _refresh() -> void:
	hard_mode.set_meta("label", "Hard Mode: %s" % ("On" if GameSettings.hard_mode else "Off"))
	shuffle_mode.set_meta("label", "Shuffle Mode: %s" % ("On" if GameSettings.shuffle_mode else "Off"))
	music.set_meta("label", "Background Music: %s" % ("On" if GameSettings.music else "Off"))
	sound_fx.set_meta("label", "Sound FX: %s" % ("On" if GameSettings.sound_fx else "Off"))
	for i in choices.size():
		words[i].color = BRIGHT if i == _choice else DIM
	if _open:
		var rows := _rows_of(_open)
		for i in rows.size():
			rows[i].text = rows[i].get_meta("label")
			_paint(rows[i], i == _row)


func _paint(button: Button, selected: bool) -> void:
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(state, BRIGHT if selected else DIM)
	for score: Label in button.get_children():
		score.add_theme_color_override(&"font_color", BRIGHT if selected else DIM)
