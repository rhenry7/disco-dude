# The player's options, remembered between sessions. Use from anywhere: GameSettings.hard_mode.
class_name GameSettings

const FILE := "user://settings.cfg"
# What hard mode changes. Jumping stays the same, so every gap can still be crossed.
const HARD_SPEED := 1.4 # records and gliding discs move this much faster
const HARD_FALL := 0.65 # share of the usual time before a piano key falls

static var hard_mode := false:
	set(value):
		hard_mode = value
		_save()
## Plays the levels in a random order. LevelManager does the shuffling.
static var shuffle_mode := false:
	set(value):
		shuffle_mode = value
		_save()
static var sound := true:
	set(value):
		sound = value
		AudioServer.set_bus_mute(0, not value) # everything plays through the main bus
		_save()

static var _loading := false


## Multiply enemy speeds by this.
static func speed_scale() -> float:
	return HARD_SPEED if hard_mode else 1.0


## Multiply crumbling delays by this.
static func fall_scale() -> float:
	return HARD_FALL if hard_mode else 1.0


## Called once as the game starts.
static func load_saved() -> void:
	var file := ConfigFile.new()
	file.load(FILE) # nothing saved yet is fine, the defaults apply
	_loading = true
	hard_mode = file.get_value("options", "hard_mode", false)
	shuffle_mode = file.get_value("options", "shuffle_mode", false)
	sound = file.get_value("options", "sound", true)
	_loading = false


static func _save() -> void:
	if _loading:
		return
	var file := ConfigFile.new()
	file.set_value("options", "hard_mode", hard_mode)
	file.set_value("options", "shuffle_mode", shuffle_mode)
	file.set_value("options", "sound", sound)
	file.save(FILE)
