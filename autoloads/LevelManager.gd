# Autoload singleton: owns level ordering/progression so individual levels
# never need to know what comes next or how to get there.
extends Node

## Level scenes in play order. Add a path here to add a level — no script changes needed.
@export var levels: Array[String] = [
	"res://scenes/levels/start_screen.tscn",
	"res://scenes/disco/disco_01.tscn",
	"res://scenes/disco/disco_02.tscn",
	"res://scenes/disco/disco_03.tscn",
	"res://scenes/disco/disco_slide.tscn",
	"res://scenes/disco/disco_04.tscn",
	"res://scenes/disco/disco_05.tscn",
	"res://scenes/disco/disco_06.tscn",
	"res://scenes/disco/disco_07.tscn",
	"res://scenes/disco/disco_10.tscn",
	"res://scenes/disco/disco_11.tscn",
	"res://scenes/disco/disco_12.tscn",
	"res://scenes/disco/disco_13.tscn",
	"res://scenes/disco/disco_14.tscn",
	"res://scenes/disco/disco_15.tscn",
	"res://scenes/disco/disco_16.tscn",
	"res://scenes/disco/disco_17.tscn",
	"res://scenes/disco/disco_18.tscn",
	"res://scenes/disco/disco_19.tscn",
	"res://scenes/disco/disco_20.tscn",
	"res://scenes/disco/disco_21.tscn",
	"res://scenes/disco/disco_22.tscn",
	"res://scenes/disco/disco_23.tscn",
	"res://scenes/disco/disco_24.tscn",
	"res://scenes/disco/disco_25.tscn",
	"res://scenes/levels/level_05.tscn", # TODO: testing only — move back below level_04 to restore normal order
	"res://scenes/levels/level_01.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
	"res://scenes/levels/level_04.tscn",
]

const MUSIC := preload("res://music/lost_space_signal.ogg")
## Share of its full volume, so the notes and effects stand out over it.
const MUSIC_VOLUME := 0.4

var music := AudioStreamPlayer.new()

## Developer shortcut keys, in level order: the number row from 1 to =, then [, ], \, ;, ', ,, ., /, `, Backspace, Enter, forward Delete and End
const JUMP_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_QUOTELEFT, KEY_BACKSPACE, KEY_ENTER, KEY_DELETE, KEY_END]

var current_index: int = 0
## Seconds spent on this level so far, over every try. Dying or restarting doesn't clear it;
## winning, or opening a level from the menu, does.
var level_time := 0.0

## He died in album mode, so the only way on is the first level again.
var album_over := false

var _shuffled: Array[int] = [] # this run's order in shuffle mode, as places in `levels`


func _ready() -> void:
	GameSettings.load_saved()
	_start_music()


# Lives here rather than in a level, so it plays on without a break through deaths, pauses
# and level changes. The menu starts it over. The Background Music option silences it.
func _start_music() -> void:
	music.name = "Music"
	music.stream = MUSIC
	music.bus = GameSettings.MUSIC_BUS
	music.stream.loop = true
	music.volume_linear = MUSIC_VOLUME
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	music.play()


func restart_music() -> void:
	music.play()


# Developer shortcut: Cmd+Shift+number (or Ctrl+Shift+number) jumps to that disco level, and
# the keys after 9 carry on: 0 is level 10, - is 11, = is 12, [ is 13, ] is 14, \ is 15, ; is 16, ' is 17, , is 18, . is 19, / is 20, ` is 21, Backspace is 22 and Enter is 23. The rest are spare. Not in exported release builds. macOS keeps Cmd+Shift+3/4/5 for screenshots,
# so use Ctrl for those.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not OS.is_debug_build() or key == null or not key.pressed or key.echo:
		return
	if not key.shift_pressed or not (key.meta_pressed or key.ctrl_pressed):
		return
	# Physical key, because Shift turns 1 into ! and so on.
	var number := JUMP_KEYS.find(key.physical_keycode) + 1
	if number == 0:
		return
	if number > _disco_levels().size():
		return
	get_viewport().set_input_as_handled()
	start_run(_disco_levels()[number - 1])


## Starts playing from the menu, at a level picked by its place in `levels`. In shuffle mode the
## rest follow in a new random order, and -1 makes the first one random too.
func start_run(index := -1) -> void:
	play_level(first_of_run(index))


## Decides which level a new run starts with, and in shuffle mode the order after it, without
## opening it yet. Follow with play_level().
func first_of_run(index := -1) -> int:
	if GameSettings.is_shuffling():
		_shuffle(index)
		return _shuffled[0]
	return index if index >= 0 else _disco_levels()[0]


## Goes straight to a level, by its place in `levels`.
func play_level(index: int) -> void:
	get_tree().paused = false
	current_index = index
	level_time = 0.0
	album_over = false
	get_tree().change_scene_to_file(levels[index])


## Back to the title screen.
func open_menu() -> void:
	play_level(0)


func level_completed() -> void:
	get_tree().paused = false
	current_index = _next_index()
	level_time = 0.0
	if current_index < levels.size():
		get_tree().change_scene_to_file(levels[current_index])
	else:
		get_tree().change_scene_to_file("res://scenes/levels/game_complete.tscn")


## The level before this one in the order they are being played, or 0 if there is none.
func previous_index() -> int:
	if GameSettings.is_shuffling():
		var at := _shuffled.find(current_index)
		return _shuffled[at - 1] if at > 0 else 0
	return current_index - 1


# In shuffle mode every level comes up once, then they are shuffled again.
func _next_index() -> int:
	if GameSettings.album_mode and current_index == _disco_levels()[-1]:
		return levels.size() # made it through the album
	if not GameSettings.is_shuffling():
		return current_index + 1
	if current_index not in _shuffled: # this level was opened some other way
		_shuffle(current_index)
	var next := _shuffled.find(current_index) + 1
	if next == _shuffled.size():
		_shuffle(current_index) # puts this one first, so it isn't played twice in a row
		_shuffled.append(_shuffled.pop_front())
		next = 0
	return _shuffled[next]


# A new random order, starting with `first` if there is one.
func _shuffle(first := -1) -> void:
	_shuffled = _disco_levels()
	_shuffled.shuffle()
	if first >= 0:
		_shuffled.erase(first)
		_shuffled.push_front(first)


## The number a level goes by, from its place in the order, so taking one out leaves no gap. It
## may not match the number in the file name. 0 if it isn't one of the disco levels.
func number_of(level: String) -> int:
	return _disco_levels().find(levels.find(level)) + 1


func _disco_levels() -> Array[int]:
	var found: Array[int] = []
	for i in levels.size():
		if levels[i].begins_with("res://scenes/disco/"):
			found.append(i)
	return found


func restart_level() -> void:
	if album_over:
		play_level(_disco_levels()[0])
		return
	get_tree().paused = false
	get_tree().reload_current_scene()
