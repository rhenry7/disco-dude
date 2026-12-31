# Plays the pickup melody: notes grabbed in a row climb G, A, C, D, then again an
# octave up. Pause for a moment and the phrase starts over from G. A level can have its
# own tune instead (`melody` in the Inspector), which waits for him however long he takes. Also plays the piano
# chord when he reaches Daisy, a rising scale for moving through the TrackList, and a soft chord
# built on the same note when a level is picked there.
extends Node
class_name NoteChime

const SAMPLE := preload("res://scenes/disco/fx/note_g4.wav") # a G4; the rest are pitch-shifted from it
const CHORD := preload("res://scenes/disco/fx/chord_c_major.wav") # what G, A, C, D resolves to
const CRASH := preload("res://scenes/disco/fx/shatter.wav")
# One for each note of SCALE, which is the fifth of its chord: Fmaj9, Gmaj9, Am9, Bbmaj9, Cmaj9, Dm9, Em9.
const LEVEL_CHORDS: Array[AudioStream] = [
	preload("res://scenes/disco/fx/level_chord_c.wav"),
	preload("res://scenes/disco/fx/level_chord_d.wav"),
	preload("res://scenes/disco/fx/level_chord_e.wav"),
	preload("res://scenes/disco/fx/level_chord_f.wav"),
	preload("res://scenes/disco/fx/level_chord_g.wav"),
	preload("res://scenes/disco/fx/level_chord_a.wav"),
	preload("res://scenes/disco/fx/level_chord_b.wav"),
]
const PHRASE: Array[int] = [0, 2, 5, 7, 12, 14, 17, 19] # semitones above G4
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11] # C major: semitones above each C
const SCALE_START := -19 # the C an octave and a half below G4, so 20 steps end on a high A
const RESET_AFTER := 1.5 # seconds
const LETTERS := {"C": -7, "D": -5, "E": -3, "F": -2, "G": 0, "A": 2, "B": 4} # semitones from G4, in octave 4
const VOICES := 6 # so a new note doesn't cut off the last one ringing

var _players: Array[AudioStreamPlayer] = []
var _step := 0
var _tune: Array[int] = PHRASE
var _own_tune := false
var _voice := 0
var _since_last := 0.0


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = GameSettings.FX_BUS
		player.stream = SAMPLE
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)


## The happy ending: one C major piano chord.
func play_chord() -> void:
	_ring_out(CHORD, -3.0)


## The unhappy one: glass smashing and a slam on the piano keys.
func play_crash() -> void:
	_ring_out(CRASH, -4.0)


func _ring_out(stream: AudioStream, volume_db: float, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.bus = GameSettings.FX_BUS
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	# Lives outside the level, so it carries on while the next one loads.
	get_tree().root.add_child(player)
	player.play()


## Sets the tune, one pickup for each note: "Ab4 Bb4 C#5". Middle C is C4. Blank = the usual one.
func set_melody(melody: String) -> void:
	var tune: Array[int] = []
	for word in melody.split(" ", false):
		if not LETTERS.has(word[0]) or not word[-1].is_valid_int():
			push_warning("Melody: can't read '%s'. Write notes like Ab4 or C#5." % word)
			continue
		var accidentals := word.count("#") - word.count("b")
		tune.append(LETTERS[word[0]] + accidentals + 12 * (word[-1].to_int() - 4))
	_own_tune = not tune.is_empty()
	_tune = tune if _own_tune else PHRASE
	_step = 0


func _process(delta: float) -> void:
	_since_last += delta


## Makes this the next note of the tune, counting from 0.
func skip_to(step: int) -> void:
	_step = step


## Plays the next note of the phrase and returns its semitone offset from G4.
func play_next() -> int:
	if _since_last > RESET_AFTER and not _own_tune:
		_step = 0
	_since_last = 0.0
	var semitone := _tune[_step % _tune.size()]
	_step += 1
	_strike(semitone)
	return semitone


## Plays one step of a C major scale, counting up from 0. Every 7 steps is an octave.
func play_scale(step: int) -> void:
	_strike(_scale_note(step))


## A slow, gentle chord that goes with that step of the scale, with the step's own note on top.
## It rings on while the level opens.
func play_level_chord(step: int) -> void:
	_ring_out(LEVEL_CHORDS[step % LEVEL_CHORDS.size()], -2.0)
	_ring_out(SAMPLE, -16.0, pow(2.0, _scale_note(step) / 12.0))


## An option being switched: one C5.
func play_switch() -> void:
	_strike(5)


func _scale_note(step: int) -> int:
	@warning_ignore("integer_division")
	var octave := step / SCALE.size()
	return SCALE_START + 12 * octave + SCALE[step % SCALE.size()]


func _strike(semitone: int) -> void:
	var player := _players[_voice]
	_voice = (_voice + 1) % VOICES
	player.pitch_scale = pow(2.0, semitone / 12.0)
	player.play()
