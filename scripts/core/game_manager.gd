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
var max_population: int = 0

# 人口增长
var _population_timer: float = 0.0
var population_growth_interval: float = 30.0  ## 人口增长检查间隔（秒）
var population_per_house: int = 10  ## 每栋住宅提供的人口上限

# 自动存档设置
var auto_save_enabled: bool = true
var auto_save_interval: float = Constants.AUTO_SAVE_INTERVAL
var _auto_save_timer: float = 0.0

# 维护费系统
var _last_maintenance_day: int = -1  ## 上次扣除维护费的游戏日


func _ready() -> void:
	Engine.max_fps = 60
	EventSystem.subscribe(GameEvents.BUILDING_PLACED, _on_building_changed)
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_building_changed)
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed_for_city_level)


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

	# 人口增长
	_population_timer += delta
	if _population_timer >= population_growth_interval:
		_population_timer = 0.0
		_grow_population()

	# 维护费检查（每个游戏日）
	var current_day: int = int(game_time / Constants.DAY_DURATION)
	if current_day > _last_maintenance_day:
		_last_maintenance_day = current_day
		_collect_maintenance()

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
	max_population = 0
	_population_timer = 0.0
	_auto_save_timer = 0.0
	_last_maintenance_day = -1

	SaveSystem.clear_last_loaded_save_data()
	BuildingManager.reset()
	ProductionManager.reset()
	ResearchManager.reset()
	CityLevelManager.reset()
	MarketManager.reset()
	ResourceManager.initialize()
	GridManager.initialize_grid()
	change_state(Constants.GameState.PLAYING)
	EventSystem.publish(GameEvents.GAME_STARTED, {
		"city_name": city_name
	})
	_clear_current_scene_buildings()


## 加载游戏
func load_game(save_id: String) -> bool:
	print("[GameManager] Loading game: %s" % save_id)
	if SaveSystem.load_game(save_id):
		change_state(Constants.GameState.PLAYING)
		return true
	return false


func _clear_current_scene_buildings() -> void:
	var current_scene := get_tree().current_scene
	if not current_scene:
		return
	var placer := current_scene.get_node_or_null("BuildingPlacer")
	if placer and placer.has_method("clear_building_objects"):
		placer.call("clear_building_objects")


## 保存游戏
func save_game(save_id: String = "") -> void:
	print("[GameManager] Saving game...")
	SaveSystem.save_game(save_id)


## 人口增长
func _grow_population() -> void:
	if population < max_population:
		var growth: int = maxi(1, max_population / 10)
		var previous_population := population
		population = mini(population + growth, max_population)
		var actual_growth := population - previous_population
		print("[GameManager] Population grew to %d / %d" % [population, max_population])
		CityLevelManager.on_population_grew(actual_growth)
	else:
		# 人口已满时仍需检查里程碑（发展度可能后来才达标）
		CityLevelManager.sync_and_try_advance()


## 建筑变更回调 - 更新人口上限
func _on_building_changed(_data = null) -> void:
	_recalculate_max_population()
	CityLevelManager.sync_and_try_advance()


func _on_building_completed_for_city_level(_data = null) -> void:
	_recalculate_max_population()


## 重新计算人口上限
func _recalculate_max_population() -> void:
	var new_max: int = 0
	var all_buildings := BuildingManager.get_all_buildings()
	for building_id in all_buildings:
		var instance: BuildingInstance = all_buildings[building_id]
		var config := BuildingDatabase.get_building_config(instance.config_id)
		if config and config.category == Constants.BuildingCategory.RESIDENTIAL:
			new_max += population_per_house
	max_population = new_max
	# 确保当前人口不超过上限
	population = mini(population, max_population)


## 收取维护费
func _collect_maintenance() -> void:
	var total_cost: float = 0.0
	var all_buildings := BuildingManager.get_all_buildings()

	for building_id in all_buildings:
		var instance: BuildingInstance = all_buildings[building_id]
		if not instance.is_active:
			continue
		var config := BuildingDatabase.get_building_config(instance.config_id)
		if config and config.maintenance_cost > 0:
			total_cost += config.maintenance_cost

	CityLevelManager.on_daily_passive_tick()
	# on_daily_passive_tick 经 add_development_xp 已触发晋升检查

	if total_cost <= 0:
		return

	var gold_available: int = ResourceManager.get_resource_amount(ResourceData.Ids.GOLD)
	if gold_available >= int(total_cost):
		ResourceManager.remove_resource(ResourceData.Ids.GOLD, int(total_cost))
		print("[GameManager] Maintenance paid: %d gold" % int(total_cost))
	else:
		# 金币不足，停止所有生产建筑
		ResourceManager.remove_resource(ResourceData.Ids.GOLD, gold_available)
		print("[GameManager] Not enough gold for maintenance! Buildings halted.")
		_halt_production_buildings()


## 停止所有生产建筑
func _halt_production_buildings() -> void:
	var all_buildings := BuildingManager.get_all_buildings()
	for building_id in all_buildings:
		var instance: BuildingInstance = all_buildings[building_id]
		if instance.is_active:
			var chains := ProductionManager.get_active_chains_for_building(instance.id)
			for chain in chains:
				chain.is_paused = true
				chain.is_active = false
