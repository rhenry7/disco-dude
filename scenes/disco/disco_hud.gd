# Minimal HUD: note count, level number, progress bar towards Daisy with a timer beside it
# and music-player controls below, restart.
extends CanvasLayer
class_name DiscoHUD

## Seconds spent on the level, not counting pauses. Carries on from earlier tries.
var time: float:
	get:
		return LevelManager.level_time

var _total := 0
var _timing := true

@onready var notes_label: Label = $Root/Notes
@onready var level_label: Label = $Root/Level
@onready var progress: Control = $Root/Progress
@onready var time_label: Label = $Root/Time
@onready var controls: Control = $Root/Controls
@onready var restart_button: Button = $Root/Restart
@onready var menu_button: Button = $Root/Menu


func _ready() -> void:
	restart_button.pressed.connect(LevelManager.restart_level)
	menu_button.pressed.connect(LevelManager.open_menu)


func _process(delta: float) -> void:
	if _timing:
		LevelManager.level_time += delta
		time_label.text = GameProgress.format_time(time)


## Leaves the time standing, when he dies or reaches Daisy.
func stop_timer() -> void:
	_timing = false


func setup(level_number: int, total_notes: int, hint_text := "") -> void:
	_total = total_notes
	level_label.text = "Level %d" % level_number
	set_notes(0)
	# Only a reminder as the level starts; then it gets out of the way.
	var hint: Label = $Root/Hint
	hint.visible = hint_text != ""
	hint.text = hint_text # set on each level, as "Hint" in the Inspector
	create_tween().tween_property(hint, "modulate:a", 0.0, 0.8).set_delay(5.0)


func set_notes(count: int) -> void:
	notes_label.text = "Notes %d/%d" % [count, _total]


func set_progress(ratio: float) -> void:
	progress.ratio = ratio


# Everything goes but the time, so the player can see how long the level took.
func fade_out() -> void:
	controls.disable()
	restart_button.disabled = true
	menu_button.disabled = true
	var tween := create_tween().set_parallel()
	for item: Control in $Root.get_children():
		if item != time_label:
			tween.tween_property(item, "modulate:a", 0.0, 0.5)
