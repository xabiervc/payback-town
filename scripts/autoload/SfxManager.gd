extends Node
## Lightweight procedural sounds. No external audio files are required for the demo.

const SAMPLE_RATE := 22050
var players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in range(3):
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)


func play_spawn() -> void:
	_play_tone(440.0, 0.08, 0)


func play_merge() -> void:
	_play_chord([523.0, 659.0, 784.0], 0.18)


func play_reward() -> void:
	_play_chord([659.0, 784.0, 988.0], 0.22)


func play_payback() -> void:
	_play_chord([392.0, 330.0, 262.0], 0.20)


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
