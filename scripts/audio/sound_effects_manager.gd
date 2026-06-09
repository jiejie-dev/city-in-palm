extends Node
## 音效管理器 - 优先使用音频资产，缺失时回退到合成提示音

const BUTTON_CLICK_PATH := "res://assets/audio/sfx/button_click.mp3"
const BUILD_SOUND_PATH := "res://assets/audio/sfx/build_confirm.mp3"
const MAX_UI_CLICK_DURATION := 2.0
const MAX_SFX_DURATION := 3.0

var _player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _ui_click_stream: AudioStream
var _build_stream: AudioStream


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "Master"
	add_child(_ui_player)

	_ui_click_stream = _load_stream(BUTTON_CLICK_PATH)
	_build_stream = _load_stream(BUILD_SOUND_PATH)


func play_build() -> void:
	if _play_stream(_build_stream, _player, MAX_SFX_DURATION, true):
		return
	_play_tone(440.0, 0.12, 0.25)


func play_upgrade() -> void:
	_play_tone(660.0, 0.18, 0.3)


func play_demolish() -> void:
	_play_tone(220.0, 0.2, 0.28)


func play_production_tick() -> void:
	_play_tone(520.0, 0.06, 0.12)


func play_trade() -> void:
	_play_tone(780.0, 0.1, 0.2)


func play_ui_click() -> void:
	if _play_stream(_ui_click_stream, _ui_player, MAX_UI_CLICK_DURATION, true):
		return
	_play_tone(880.0, 0.05, 0.18)


func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


func _play_stream(
	stream: AudioStream,
	player: AudioStreamPlayer,
	max_duration: float,
	allow_interrupt: bool = false,
) -> bool:
	if stream == null or player == null:
		return false
	var duration := stream.get_length()
	if duration <= 0.0 or duration > max_duration:
		return false
	if player.playing and not allow_interrupt:
		return false
	player.stream = stream
	player.play()
	return true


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
