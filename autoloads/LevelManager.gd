# Autoload singleton: owns level ordering/progression so individual levels
# never need to know what comes next or how to get there.
extends Node

## Level scenes in play order. Add a path here to add a level — no script changes needed.
@export var levels: Array[String] = [
	"res://scenes/levels/start_screen.tscn",
	"res://scenes/disco/disco_01.tscn",
	"res://scenes/disco/disco_02.tscn",
	"res://scenes/disco/disco_03.tscn",
	"res://scenes/disco/disco_04.tscn",
	"res://scenes/disco/disco_05.tscn",
	"res://scenes/disco/disco_06.tscn",
	"res://scenes/disco/disco_07.tscn",
	"res://scenes/disco/disco_08.tscn",
	"res://scenes/disco/disco_09.tscn",
	"res://scenes/disco/disco_10.tscn",
	"res://scenes/levels/level_05.tscn", # TODO: testing only — move back below level_04 to restore normal order
	"res://scenes/levels/level_01.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
	"res://scenes/levels/level_04.tscn",
]

var current_index: int = 0


# Developer shortcut: Cmd+Shift+number (or Ctrl+Shift+number) jumps to that disco level, and
# 0 is level 10. Not in exported release builds. macOS keeps Cmd+Shift+3/4/5 for screenshots,
# so use Ctrl for those.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not OS.is_debug_build() or key == null or not key.pressed or key.echo:
		return
	if not key.shift_pressed or not (key.meta_pressed or key.ctrl_pressed):
		return
	# Physical key, because Shift turns 1 into ! and so on.
	var number := key.physical_keycode - KEY_0
	if number < 0 or number > 9:
		return
	var index := levels.find("res://scenes/disco/disco_%02d.tscn" % (number if number else 10))
	if index < 0:
		return
	get_viewport().set_input_as_handled()
	get_tree().paused = false
	current_index = index
	get_tree().change_scene_to_file(levels[index])


func level_completed() -> void:
	get_tree().paused = false
	current_index += 1
	if current_index < levels.size():
		get_tree().change_scene_to_file(levels[current_index])
	else:
		get_tree().change_scene_to_file("res://scenes/levels/game_complete.tscn")


func restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
