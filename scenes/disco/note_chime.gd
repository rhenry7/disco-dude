# Plays the pickup melody: notes grabbed in a row climb G, A, C, D, then again an
# octave up. Pause for a moment and the phrase starts over from G. Also plays the piano
# chord when he reaches Daisy.
extends Node
class_name NoteChime

const SAMPLE := preload("res://scenes/disco/fx/note_g4.wav") # a G4; the rest are pitch-shifted from it
const CHORD := preload("res://scenes/disco/fx/chord_c_major.wav") # what G, A, C, D resolves to
const CRASH := preload("res://scenes/disco/fx/shatter.wav")
const PHRASE: Array[int] = [0, 2, 5, 7, 12, 14, 17, 19] # semitones above G4
const RESET_AFTER := 1.5 # seconds
const VOICES := 6 # so a new note doesn't cut off the last one ringing

var _players: Array[AudioStreamPlayer] = []
var _step := 0
var _voice := 0
var _since_last := 0.0


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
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


func _ring_out(stream: AudioStream, volume_db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	# Lives outside the level, so it carries on while the next one loads.
	get_tree().root.add_child(player)
	player.play()


func _process(delta: float) -> void:
	_since_last += delta


## Plays the next note of the phrase and returns its semitone offset from G4.
func play_next() -> int:
	if _since_last > RESET_AFTER:
		_step = 0
	_since_last = 0.0
	var semitone := PHRASE[_step % PHRASE.size()]
	_step += 1
	var player := _players[_voice]
	_voice = (_voice + 1) % VOICES
	player.pitch_scale = pow(2.0, semitone / 12.0)
	player.play()
	return semitone
