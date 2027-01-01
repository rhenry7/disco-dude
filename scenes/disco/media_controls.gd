# Rewind, pause and forward, under the progress bar. Keeps working while the game is paused.
# Rewind acts as on a music player: it restarts the level, or goes to the previous one if
# this one has only just started. Forward only works on levels he has finished before, and never in album mode.
extends Control

const PREVIOUS_WITHIN := 2.0 # seconds from the start of the level

var _since_start := 0.0
var _enabled := true

@onready var rewind: MediaButton = $Rewind
@onready var pause: MediaButton = $Pause
@onready var forward: MediaButton = $Forward


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	rewind.pressed.connect(_on_rewind_pressed)
	pause.toggled.connect(_on_pause_toggled)
	forward.pressed.connect(LevelManager.level_completed)
	forward.disabled = GameSettings.album_mode or not GameProgress.is_completed(LevelManager.levels[LevelManager.current_index])


func _process(delta: float) -> void:
	if not get_tree().paused:
		_since_start += delta


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_M:
		LevelManager.open_menu()
	elif not _enabled:
		return
	elif key.keycode == KEY_P:
		pause.button_pressed = not pause.button_pressed
	elif key.keycode == KEY_R and get_tree().paused: # the level is asleep and can't hear it
		LevelManager.restart_level()


## For the ending, when the level is already won, and for a death in album mode.
func disable() -> void:
	_enabled = false
	for button: MediaButton in [rewind, pause, forward]:
		button.disabled = true


func _on_pause_toggled(paused: bool) -> void:
	get_tree().paused = paused


func _on_rewind_pressed() -> void:
	var previous := LevelManager.previous_index()
	if _since_start < PREVIOUS_WITHIN and previous > 0: # 0 is the title screen
		LevelManager.play_level(previous)
	else:
		LevelManager.restart_level()
