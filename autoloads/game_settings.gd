# The player's options, remembered between sessions. Use from anywhere: GameSettings.album_mode.
class_name GameSettings

const FILE := "user://settings.cfg"
# What album mode speeds up. Jumping stays the same, so every gap can still be crossed.
const HARD_SPEED := 1.4 # records and gliding discs move this much faster
const HARD_FALL := 0.65 # share of the usual time before a piano key falls
# Audio channels. Every sound player has to be on one of these, or its option won't silence it.
const MUSIC_BUS := &"Music"
const FX_BUS := &"SoundFX"

## Survivor mode: the levels in order, harder, and dying sends him back to the first one.
static var album_mode := false:
	set(value):
		album_mode = value
		_save()
## The player's choice to play the levels in a random order. Album mode overrules it, so ask
## is_shuffling() instead. LevelManager does the shuffling.
static var shuffle_mode := false:
	set(value):
		shuffle_mode = value
		_save()
static var music := true:
	set(value):
		music = value
		_mute(MUSIC_BUS, not value)
		_save()
## Everything that isn't the background music, including the notes he picks up.
static var sound_fx := true:
	set(value):
		sound_fx = value
		_mute(FX_BUS, not value)
		_save()

static var _loading := false


static func is_shuffling() -> bool:
	return shuffle_mode and not album_mode


## Multiply enemy speeds by this.
static func speed_scale() -> float:
	return HARD_SPEED if album_mode else 1.0


## Multiply crumbling delays by this.
static func fall_scale() -> float:
	return HARD_FALL if album_mode else 1.0


## Called once as the game starts.
static func load_saved() -> void:
	var file := ConfigFile.new()
	file.load(FILE) # nothing saved yet is fine, the defaults apply
	_loading = true
	album_mode = file.get_value("options", "album_mode", file.get_value("options", "hard_mode", false)) # its old name
	shuffle_mode = file.get_value("options", "shuffle_mode", false)
	var sound: bool = file.get_value("options", "sound", true) # from when one option did both
	music = file.get_value("options", "music", sound)
	sound_fx = file.get_value("options", "sound_fx", sound)
	_loading = false


static func _mute(bus: StringName, muted: bool) -> void:
	if AudioServer.get_bus_index(bus) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), muted)


static func _save() -> void:
	if _loading:
		return
	var file := ConfigFile.new()
	file.set_value("options", "album_mode", album_mode)
	file.set_value("options", "shuffle_mode", shuffle_mode)
	file.set_value("options", "music", music)
	file.set_value("options", "sound_fx", sound_fx)
	file.save(FILE)
