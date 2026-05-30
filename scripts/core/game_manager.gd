extends Node
## 游戏管理器 - 控制游戏整体流程

# 游戏状态
var current_state: Constants.GameState = Constants.GameState.MAIN_MENU
var game_time: float = 0.0
var time_scale: float = 1.0

# 城市信息
var city_name: String = ""
var city_level: int = 1
var population: int = 0

# 自动存档设置
var auto_save_enabled: bool = true
var auto_save_interval: float = Constants.AUTO_SAVE_INTERVAL
var _auto_save_timer: float = 0.0


func _ready() -> void:
	Engine.max_fps = 60


func _process(delta: float) -> void:
	match current_state:
		Constants.GameState.PLAYING:
			_update_playing(delta)
		Constants.GameState.PAUSED:
			pass  # 暂停时不更新


## 游戏进行中的更新
func _update_playing(delta: float) -> void:
	game_time += delta * time_scale

	# 更新各个系统
	_update_systems(delta)

	# 自动存档
	if auto_save_enabled:
		_auto_save_timer += delta
		if _auto_save_timer >= auto_save_interval:
			_auto_save_timer = 0.0
			auto_save()


## 更新各个游戏系统
func _update_systems(_delta: float) -> void:
	# 各系统通过 _process 自行更新
	pass


## 切换游戏状态
func change_state(new_state: Constants.GameState) -> void:
	var old_state := current_state
	current_state = new_state
	print("[GameManager] State changed: %s -> %s" % [
		Constants.GameState.keys()[old_state],
		Constants.GameState.keys()[new_state]
	])

	EventSystem.publish(GameEvents.GAME_STATE_CHANGED, new_state)

	match new_state:
		Constants.GameState.PLAYING:
			Engine.time_scale = time_scale
		Constants.GameState.PAUSED:
			Engine.time_scale = 0.0
		Constants.GameState.MAIN_MENU:
			Engine.time_scale = 1.0


## 暂停游戏
func pause_game() -> void:
	if current_state == Constants.GameState.PLAYING:
		change_state(Constants.GameState.PAUSED)


## 恢复游戏
func resume_game() -> void:
	if current_state == Constants.GameState.PAUSED:
		change_state(Constants.GameState.PLAYING)


## 设置时间缩放
func set_time_scale(scale: float) -> void:
	time_scale = clampf(scale, 0.5, 3.0)
	if current_state == Constants.GameState.PLAYING:
		Engine.time_scale = time_scale


## 自动存档
func auto_save() -> void:
	print("[GameManager] Auto saving...")
	SaveSystem.auto_save()


## 开始新游戏
func start_new_game(p_city_name: String) -> void:
	print("[GameManager] Starting new game: %s" % p_city_name)
	city_name = p_city_name
	game_time = 0.0
	city_level = 1
	population = 0

	ResourceManager.initialize()
	GridManager.initialize_grid()
	change_state(Constants.GameState.PLAYING)


## 加载游戏
func load_game(save_id: String) -> void:
	print("[GameManager] Loading game: %s" % save_id)
	SaveSystem.load_game(save_id)
	change_state(Constants.GameState.PLAYING)


## 保存游戏
func save_game(save_id: String = "") -> void:
	print("[GameManager] Saving game...")
	SaveSystem.save_game(save_id)
