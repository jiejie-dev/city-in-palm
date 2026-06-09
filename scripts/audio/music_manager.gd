extends Node
## 背景音乐管理器 - 主菜单 / 日间 / 夜间 BGM 切换

const MAIN_MENU_THEME_PATH := "res://assets/audio/music/main_menu_theme.mp3"
const GAMEPLAY_THEME_PATH := "res://assets/audio/music/gameplay_theme.mp3"
const NIGHT_THEME_PATH := "res://assets/audio/music/night_theme.mp3"

const NIGHT_START_HOUR := 18.0
const NIGHT_END_HOUR := 6.0

var _player: AudioStreamPlayer
var _current_theme_path: String = ""
var _gameplay_active: bool = false
var _last_day_night_bucket: String = ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)


func _process(_delta: float) -> void:
	if not _gameplay_active:
		return
	if GameManager.current_state != Constants.GameState.PLAYING:
		return

	var bucket := _get_day_night_bucket()
	if bucket == _last_day_night_bucket:
		return

	_last_day_night_bucket = bucket
	if bucket == "night":
		_play_theme(NIGHT_THEME_PATH)
	else:
		_play_theme(GAMEPLAY_THEME_PATH)


func play_main_menu() -> void:
	_gameplay_active = false
	_last_day_night_bucket = ""
	_play_theme(MAIN_MENU_THEME_PATH)


func play_gameplay() -> void:
	_gameplay_active = true
	_last_day_night_bucket = ""
	_refresh_gameplay_theme()


func stop() -> void:
	_gameplay_active = false
	_last_day_night_bucket = ""
	_current_theme_path = ""
	if _player:
		_player.stop()


func _refresh_gameplay_theme() -> void:
	var bucket := _get_day_night_bucket()
	_last_day_night_bucket = bucket
	if bucket == "night":
		_play_theme(NIGHT_THEME_PATH)
	else:
		_play_theme(GAMEPLAY_THEME_PATH)


func _get_day_night_bucket() -> String:
	var hour := fmod(GameManager.game_time / 60.0, 24.0)
	if hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR:
		return "night"
	return "day"


func _play_theme(path: String) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if _current_theme_path == path and _player.playing:
		return

	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return

	_enable_loop(stream)
	_current_theme_path = path
	_player.stream = stream
	_player.play()


func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
