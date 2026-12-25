# Minimal HUD: note count, level number, progress line towards Daisy, restart.
extends CanvasLayer
class_name DiscoHUD

var _total := 0

@onready var notes_label: Label = $Root/Notes
@onready var level_label: Label = $Root/Level
@onready var progress: Control = $Root/Progress
@onready var restart_button: Button = $Root/Restart


func _ready() -> void:
	restart_button.pressed.connect(LevelManager.restart_level)


func setup(level_number: int, total_notes: int) -> void:
	_total = total_notes
	level_label.text = "LEVEL %d" % level_number
	set_notes(0)
	# The controls are only a reminder at the very start; then they get out of the way.
	var hint: Label = $Root/Hint
	hint.visible = level_number == 1
	create_tween().tween_property(hint, "modulate:a", 0.0, 0.8).set_delay(5.0)


func set_notes(count: int) -> void:
	notes_label.text = "NOTES %d/%d" % [count, _total]


func set_progress(ratio: float) -> void:
	progress.ratio = ratio


func fade_out() -> void:
	create_tween().tween_property($Root, "modulate:a", 0.0, 0.5)
