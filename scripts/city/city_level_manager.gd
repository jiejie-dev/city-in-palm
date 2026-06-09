extends Node
## 城市里程碑管理器 — 参考 CS1 人口门槛 + CS2 发展度（XP）双轨解锁

const MAX_CITY_LEVEL := 12

## 里程碑定义：人口门槛参考天际线1量级缩放，发展度参考天际线2主动/被动积累
const MILESTONES: Array[Dictionary] = [
	{
		"level": 1,
		"name": "微型村落",
		"tier": "村庄",
		"min_population": 0,
		"min_development_xp": 0,
		"reward_gold": 0,
		"unlock_summary": "土路、住宅、基础采集与农业",
	},
	{
		"level": 2,
		"name": "小村庄",
		"tier": "村庄",
		"min_population": 30,
		"min_development_xp": 80,
		"reward_gold": 200,
		"unlock_summary": "铁矿场、污水排放、诊所、小学、仓库",
	},
	{
		"level": 3,
		"name": "村庄",
		"tier": "村庄",
		"min_population": 60,
		"min_development_xp": 180,
		"reward_gold": 350,
		"unlock_summary": "警察消防、风力发电、木材加工、公交站",
	},
	{
		"level": 4,
		"name": "集镇",
		"tier": "小镇",
		"min_population": 100,
		"min_development_xp": 320,
		"reward_gold": 500,
		"unlock_summary": "研究所、钢铁厂、燃气发电、净水厂",
	},
	{
		"level": 5,
		"name": "小镇",
		"tier": "小镇",
		"min_population": 150,
		"min_development_xp": 500,
		"reward_gold": 700,
		"unlock_summary": "客运铁路、太阳能、家具厂、物流中心",
	},
	{
		"level": 6,
		"name": "繁荣小镇",
		"tier": "小镇",
		"min_population": 220,
		"min_development_xp": 750,
		"reward_gold": 1000,
		"unlock_summary": "医院、六车道道路、货运铁路、蓄电池站",
	},
	{
		"level": 7,
		"name": "小城市",
		"tier": "城市",
		"min_population": 300,
		"min_development_xp": 1050,
		"reward_gold": 1400,
		"unlock_summary": "港口、地热发电、交易中心、体育馆",
	},
	{
		"level": 8,
		"name": "城市",
		"tier": "城市",
		"min_population": 400,
		"min_development_xp": 1400,
		"reward_gold": 1800,
		"unlock_summary": "大学、机场、汽车厂、高级污水厂",
	},
	{
		"level": 9,
		"name": "大城市",
		"tier": "城市",
		"min_population": 520,
		"min_development_xp": 1850,
		"reward_gold": 2300,
		"unlock_summary": "芯片厂、核能前置科技建筑、地下电缆",
	},
	{
		"level": 10,
		"name": "都会",
		"tier": "大都会",
		"min_population": 660,
		"min_development_xp": 2400,
		"reward_gold": 3000,
		"unlock_summary": "核电站、全球交易所、快速路",
	},
	{
		"level": 11,
		"name": "大都市",
		"tier": "大都会",
		"min_population": 820,
		"min_development_xp": 3100,
		"reward_gold": 3800,
		"unlock_summary": "纪念建筑、高级市政与物流网络",
	},
	{
		"level": 12,
		"name": "超级都会",
		"tier": "大都会",
		"min_population": 1000,
		"min_development_xp": 4000,
		"reward_gold": 5000,
		"unlock_summary": "飞机制造厂与顶级地标建筑",
	},
]

const XP_BY_CATEGORY: Dictionary = {
	Constants.BuildingCategory.ROAD: 8,
	Constants.BuildingCategory.RESIDENTIAL: 12,
	Constants.BuildingCategory.COMMERCIAL: 10,
	Constants.BuildingCategory.INDUSTRIAL: 18,
	Constants.BuildingCategory.AGRICULTURE: 16,
	Constants.BuildingCategory.HEALTHCARE: 25,
	Constants.BuildingCategory.EDUCATION: 25,
	Constants.BuildingCategory.CIVIC: 22,
	Constants.BuildingCategory.WATER: 22,
	Constants.BuildingCategory.POWER: 24,
	Constants.BuildingCategory.TRANSPORTATION: 28,
	Constants.BuildingCategory.LOGISTICS: 14,
	Constants.BuildingCategory.PARKS: 10,
	Constants.BuildingCategory.SPECIAL: 32,
}

var development_xp: int = 0


func _ready() -> void:
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_game_started)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_game_started)


func _on_game_loaded(_data = null) -> void:
	sync_and_try_advance()


func _on_game_started(_data = null) -> void:
	sync_and_try_advance()


func reset() -> void:
	development_xp = 0


func get_milestone(level: int) -> Dictionary:
	for milestone in MILESTONES:
		if int(milestone.get("level", 0)) == level:
			return milestone
	return {}


func get_milestone_name(level: int) -> String:
	var milestone := get_milestone(level)
	return str(milestone.get("name", "Lv.%d" % level))


func get_milestone_tier(level: int) -> String:
	var milestone := get_milestone(level)
	return str(milestone.get("tier", ""))


func get_requirements(level: int) -> Dictionary:
	return get_milestone(level)


func get_next_level(current_level: int) -> int:
	if current_level >= MAX_CITY_LEVEL:
		return -1
	return current_level + 1


func evaluate_level(level: int) -> Dictionary:
	var milestone := get_milestone(level)
	if milestone.is_empty():
		return {"level": level, "can_upgrade": false, "description": "", "checks": []}

	var snapshot := _collect_city_snapshot()
	var checks: Array = []
	var can_upgrade := true

	var min_pop := int(milestone.get("min_population", 0))
	checks.append(_make_check(
		"人口 %d / %d" % [snapshot.population, min_pop],
		snapshot.population >= min_pop
	))
	if not checks[-1]["met"]:
		can_upgrade = false

	var min_xp := int(milestone.get("min_development_xp", 0))
	checks.append(_make_check(
		"发展度 %d / %d" % [development_xp, min_xp],
		development_xp >= min_xp
	))
	if not checks[-1]["met"]:
		can_upgrade = false

	return {
		"level": level,
		"can_upgrade": can_upgrade,
		"name": milestone.get("name", ""),
		"tier": milestone.get("tier", ""),
		"description": _format_milestone_description(milestone),
		"unlock_summary": milestone.get("unlock_summary", ""),
		"reward_gold": int(milestone.get("reward_gold", 0)),
		"checks": checks,
	}


func get_progress_report(current_level: int) -> Dictionary:
	var current_milestone := get_milestone(current_level)
	var next_level := get_next_level(current_level)
	if next_level < 0:
		return {
			"current_level": current_level,
			"current_name": current_milestone.get("name", ""),
			"current_tier": current_milestone.get("tier", ""),
			"next_level": -1,
			"is_max_level": true,
			"can_upgrade": false,
			"development_xp": development_xp,
			"description": "已达最高里程碑",
			"checks": [],
		}

	var evaluation := evaluate_level(next_level)
	var next_milestone := get_milestone(next_level)
	return {
		"current_level": current_level,
		"current_name": current_milestone.get("name", ""),
		"current_tier": current_milestone.get("tier", ""),
		"next_level": next_level,
		"next_name": next_milestone.get("name", ""),
		"next_tier": next_milestone.get("tier", ""),
		"is_max_level": false,
		"can_upgrade": evaluation.get("can_upgrade", false),
		"development_xp": development_xp,
		"description": evaluation.get("description", ""),
		"unlock_summary": evaluation.get("unlock_summary", ""),
		"reward_gold": evaluation.get("reward_gold", 0),
		"checks": evaluation.get("checks", []),
	}


func try_advance_city_level(current_level: int) -> int:
	var level := current_level
	while true:
		var next_level := get_next_level(level)
		if next_level < 0:
			break
		var evaluation := evaluate_level(next_level)
		if not evaluation.get("can_upgrade", false):
			break
		level = next_level
		_grant_milestone_reward(evaluation)
	return level


func format_progress_text(report: Dictionary) -> String:
	if report.get("is_max_level", false):
		return "里程碑：%s（%s）\n已达最高等级" % [
			report.get("current_name", ""),
			report.get("current_tier", ""),
		]

	var lines: PackedStringArray = []
	lines.append(
		"里程碑：%s → %s" % [
			report.get("current_name", ""),
			report.get("next_name", ""),
		]
	)
	lines.append("阶段：%s → %s" % [report.get("current_tier", ""), report.get("next_tier", "")])

	var description: String = str(report.get("description", ""))
	if description != "":
		lines.append(description)

	for check in report.get("checks", []):
		if not check is Dictionary:
			continue
		var prefix := "✓" if check.get("met", false) else "○"
		lines.append("%s %s" % [prefix, str(check.get("label", ""))])

	var unlock_summary: String = str(report.get("unlock_summary", ""))
	if unlock_summary != "":
		lines.append("解锁预览：%s" % unlock_summary)

	var reward_gold: int = int(report.get("reward_gold", 0))
	if reward_gold > 0:
		lines.append("达成奖励：金币 %d" % reward_gold)

	if report.get("can_upgrade", false):
		lines.append("条件已满足，城市将自动晋升")

	return "\n".join(lines)


func add_development_xp(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	development_xp += amount
	EventSystem.publish(GameEvents.DEVELOPMENT_XP_CHANGED, {
		"amount": amount,
		"reason": reason,
		"development_xp": development_xp,
	})
	sync_and_try_advance()


func on_population_grew(growth_amount: int) -> void:
	if growth_amount <= 0:
		return
	add_development_xp(growth_amount * 2, "population_growth")


func on_daily_passive_tick() -> void:
	var passive := maxi(1, int(GameManager.population))
	add_development_xp(passive, "daily_passive")


func sync_and_try_advance() -> void:
	var previous_level := GameManager.city_level
	var new_level: int = try_advance_city_level(previous_level)
	if new_level <= previous_level:
		return

	GameManager.city_level = new_level
	print(
		"[CityLevelManager] Milestone reached: Lv.%d %s" % [
			new_level,
			get_milestone_name(new_level),
		]
	)
	EventSystem.publish(GameEvents.CITY_LEVEL_UP, {
		"previous_level": previous_level,
		"city_level": new_level,
		"milestone_name": get_milestone_name(new_level),
		"milestone_tier": get_milestone_tier(new_level),
		"report": get_progress_report(new_level),
	})


func get_save_data() -> Dictionary:
	return {"development_xp": development_xp}


func load_from_dict(data: Dictionary) -> void:
	development_xp = int(data.get("development_xp", 0))


## 旧存档无发展度字段时，根据已建成建筑估算发展度
func recalculate_from_existing_city() -> void:
	development_xp = 0
	for building in BuildingManager.get_all_buildings().values():
		if not _is_building_instance(building) or not building.is_active:
			continue
		var config := BuildingDatabase.get_building_config(building.config_id)
		if not config:
			continue
		development_xp += _get_building_completion_xp(config)
		if int(building.level) > 1:
			var base_xp := _get_building_completion_xp(config)
			development_xp += maxi(4, int(base_xp * 0.4)) * (int(building.level) - 1)


func on_building_completed(instance = null) -> void:
	if not _is_building_instance(instance):
		return
	if not instance.is_active:
		return
	var config := BuildingDatabase.get_building_config(instance.config_id)
	if not config:
		return
	add_development_xp(_get_building_completion_xp(config), "building_completed")


func on_building_upgraded(instance = null) -> void:
	if not _is_building_instance(instance):
		return
	var config := BuildingDatabase.get_building_config(instance.config_id)
	if not config:
		return
	var base_xp := _get_building_completion_xp(config)
	add_development_xp(maxi(4, int(base_xp * 0.4)), "building_upgraded")


func _get_building_completion_xp(config: BuildingData) -> int:
	var base: int = int(XP_BY_CATEGORY.get(config.category, 12))
	var cost_bonus := 0
	for cost in config.build_cost:
		cost_bonus += int(cost.get("amount", 0))
	return base + int(cost_bonus / 20)


func _grant_milestone_reward(evaluation: Dictionary) -> void:
	var reward: int = int(evaluation.get("reward_gold", 0))
	if reward > 0:
		ResourceManager.add_resource(ResourceData.Ids.GOLD, reward)


func _format_milestone_description(milestone: Dictionary) -> String:
	return "人口≥%d 且 发展度≥%d" % [
		int(milestone.get("min_population", 0)),
		int(milestone.get("min_development_xp", 0)),
	]


func _collect_city_snapshot() -> Dictionary:
	return {"population": GameManager.population}


func _make_check(label: String, met: bool) -> Dictionary:
	return {"label": label, "met": met}


func _is_building_instance(instance) -> bool:
	if instance == null:
		return false
	if instance is BuildingInstance:
		return true
	return instance.get("config_id") != null and str(instance.get("config_id", "")) != ""
