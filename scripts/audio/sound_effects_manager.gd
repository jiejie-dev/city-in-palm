extends Node
## 程序化音效管理器 - 无外部音频资产时使用合成提示音

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)


func play_build() -> void:
	_play_tone(440.0, 0.12, 0.25)


func play_upgrade() -> void:
	_play_tone(660.0, 0.18, 0.3)


func play_demolish() -> void:
	_play_tone(220.0, 0.2, 0.28)


func play_production_tick() -> void:
	_play_tone(520.0, 0.06, 0.12)


func play_trade() -> void:
	_play_tone(780.0, 0.1, 0.2)


func _play_tone(frequency: float, duration: float, volume: float) -> void:
	if _player == null:
		return
	if _player.playing:
		return

	var stream := _create_tone_stream(frequency, duration)
	_player.stream = stream
	_player.volume_db = linear_to_db(volume)
	_player.play()


func _create_tone_stream(frequency: float, duration: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var frame_count := maxi(1, int(sample_rate * duration))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false

	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for frame in frame_count:
		var t := float(frame) / float(sample_rate)
		var envelope := 1.0 - (float(frame) / float(frame_count))
		var sample := sin(TAU * frequency * t) * envelope
		var value := int(clampf(sample * 32767.0, -32767.0, 32767.0))
		data[frame * 2] = value & 0xFF
		data[frame * 2 + 1] = (value >> 8) & 0xFF

	stream.data = data
	return stream
