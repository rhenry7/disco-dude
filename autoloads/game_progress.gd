# Which levels the player has finished and his best scores on them, remembered between sessions. Levels are known by
# their scene path, so changing the play order doesn't mix them up.
# Runs from the editor (debug builds) start with no records every time and never touch the
# saved file. Exported release builds remember them.
class_name GameProgress

const FILE := "user://progress.cfg"

static var _file: ConfigFile


static func is_completed(level: String) -> bool:
	return _saved().get_value("completed", level, false)


## Call when a level is won. Keeps the best time and the most notes, even from separate runs.
static func complete(level: String, seconds: float, notes: int, total_notes: int) -> void:
	var file := _saved()
	file.set_value("completed", level, true)
	file.set_value("time", level, minf(seconds, file.get_value("time", level, INF)))
	# If the level's notes have changed since, the old count means nothing.
	if file.get_value("total_notes", level, -1) == total_notes:
		notes = maxi(notes, file.get_value("notes", level, 0))
	file.set_value("notes", level, notes)
	file.set_value("total_notes", level, total_notes)
	if not OS.is_debug_build():
		file.save(FILE)


## The best time as "00:42", or "" if there is none yet.
static func best_time(level: String) -> String:
	var seconds: float = _saved().get_value("time", level, -1.0)
	return format_time(seconds) if seconds >= 0.0 else ""


## The most notes collected as "18/20", or "" if there is no score yet.
static func best_notes(level: String) -> String:
	if not _saved().has_section_key("notes", level):
		return ""
	return "%d/%d" % [_saved().get_value("notes", level), _saved().get_value("total_notes", level)]


static func format_time(time: float) -> String:
	var seconds := int(time)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [seconds / 60, seconds % 60]


static func _saved() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		if not OS.is_debug_build():
			_file.load(FILE) # nothing saved yet is fine, no level is finished
	return _file
