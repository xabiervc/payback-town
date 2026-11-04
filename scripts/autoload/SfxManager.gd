extends Node
## Lightweight procedural sounds for Payback Town.
## Synthesizes tones, chords, and arpeggios at runtime with zero external audio assets.

const SAMPLE_RATE := 22050
var players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in range(4):
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)


func play_spawn() -> void:
	_play_tone(440.0, 0.08, 0)


## Ascending pitch shift based on active merge combo (creates the classic addictive arcade feel).
func play_merge(combo: int = 1) -> void:
	var semitones: int = mini(maxi(0, combo - 1), 7)
	var factor: float = pow(2.0, float(semitones) / 12.0)
	_play_chord([523.25 * factor, 659.25 * factor, 783.99 * factor], 0.18)


func play_reward() -> void:
	_play_chord([659.25, 783.99, 987.77], 0.22)


func play_payback() -> void:
	_play_chord([392.0, 329.63, 261.63], 0.20)


## Triumphant 4-note chord for Golden Acorn harvest or high-tier achievements.
func play_collect() -> void:
	_play_chord([523.25, 659.25, 783.99, 1046.50], 0.35)


## Playful comic descent when rival hits back with a prank notice.
func play_prank() -> void:
	_play_chord([329.63, 277.18, 220.0, 164.81], 0.26)


## Rapid cheerful fanfare on discovery or milestone.
func play_fanfare() -> void:
	_play_chord([587.33, 739.99, 880.0, 1174.66], 0.30)


func _play_chord(frequencies: Array, duration: float) -> void:
	for i in range(frequencies.size()):
		_play_tone(float(frequencies[i]), duration, i % players.size())


func _play_tone(frequency: float, duration: float, player_index: int) -> void:
	if players.is_empty():
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var envelope := 1.0 - (float(i) / float(sample_count))
		var sample := sin(TAU * frequency * float(i) / float(SAMPLE_RATE)) * envelope * 0.16
		data.encode_s16(i * 2, int(sample * 32767.0))
	wav.data = data
	players[player_index].stream = wav
	players[player_index].play()
