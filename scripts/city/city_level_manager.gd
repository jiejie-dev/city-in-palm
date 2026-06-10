extends Node
## 城市里程碑管理器 — CS1 人口门槛 + CS2 发展度（XP）双轨，20 级里程碑

const MAX_CITY_LEVEL := 20

## 旧 12 级原型 → 新 20 级映射（存档与建筑门槛迁移）
const LEGACY_CITY_LEVEL_MAP: Dictionary = {
	1: 1,
	2: 3,
	3: 5,
	4: 7,
	5: 9,
	6: 11,
	7: 13,
	8: 15,
	9: 17,
	10: 18,
	11: 19,
	12: 20,
}

const DEVELOPMENT_XP_BUILDING_SCALE := 20
const POPULATION_GROWTH_XP_MULTIPLIER := 20
const BUILD_COST_XP_DIVISOR := 4
const LEGACY_DEVELOPMENT_XP_THRESHOLD := 50_000
const LEGACY_DEVELOPMENT_XP_SCALE := 300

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
		"min_population": 200,
		"min_development_xp": 400,
		"reward_gold": 5000,
		"unlock_summary": "诊所、小学、污水排放、铁矿",
	},
	{
		"level": 3,
		"name": "村庄",
		"tier": "村庄",
		"min_population": 500,
		"min_development_xp": 900,
		"reward_gold": 10000,
		"unlock_summary": "警察消防、仓库、木材加工",
	},
	{
		"level": 4,
		"name": "大村庄",
		"tier": "村庄",
		"min_population": 1000,
		"min_development_xp": 1600,
		"reward_gold": 15000,
		"unlock_summary": "风力发电、公交站、牧场渔场",
	},
	{
		"level": 5,
		"name": "小镇",
		"tier": "小镇",
		"min_population": 2000,
		"min_development_xp": 2800,
		"reward_gold": 25000,
		"unlock_summary": "燃气发电、净水厂、食品市场",
	},
	{
		"level": 6,
		"name": "兴起小镇",
		"tier": "小镇",
		"min_population": 3500,
		"min_development_xp": 4500,
		"reward_gold": 35000,
		"unlock_summary": "研究所、钢铁厂、石板路",
	},
	{
		"level": 7,
		"name": "繁忙小镇",
		"tier": "小镇",
		"min_population": 5500,
		"min_development_xp": 7000,
		"reward_gold": 50000,
		"unlock_summary": "警察局、消防局、客运铁路",
	},
	{
		"level": 8,
		"name": "大镇",
		"tier": "小镇",
		"min_population": 8000,
		"min_development_xp": 10500,
		"reward_gold": 70000,
		"unlock_summary": "医院前置、六车道、物流中心",
	},
	{
		"level": 9,
		"name": "繁荣小镇",
		"tier": "小镇",
		"min_population": 12000,
		"min_development_xp": 15000,
		"reward_gold": 90000,
		"unlock_summary": "太阳能、家具厂、中学",
	},
	{
		"level": 10,
		"name": "小城市",
		"tier": "城市",
		"min_population": 18000,
		"min_development_xp": 22000,
		"reward_gold": 120000,
		"unlock_summary": "公寓楼、化工厂、港口前置",
	},
	{
		"level": 11,
		"name": "城市",
		"tier": "城市",
		"min_population": 26000,
		"min_development_xp": 32000,
		"reward_gold": 160000,
		"unlock_summary": "大学前置、机场前置、汽车厂",
	},
	{
		"level": 12,
		"name": "大城市",
		"tier": "城市",
		"min_population": 38000,
		"min_development_xp": 48000,
		"reward_gold": 220000,
		"unlock_summary": "芯片厂、地热、货运铁路",
	},
	{
		"level": 13,
		"name": "特大城",
		"tier": "城市",
		"min_population": 55000,
		"min_development_xp": 70000,
		"reward_gold": 300000,
		"unlock_summary": "高级污水、地下电缆、体育馆",
	},
	{
		"level": 14,
		"name": "巨大城市",
		"tier": "城市",
		"min_population": 80000,
		"min_development_xp": 105000,
		"reward_gold": 400000,
		"unlock_summary": "核电站前置、全球交易所前置",
	},
	{
		"level": 15,
		"name": "都会",
		"tier": "大都会",
		"min_population": 120000,
		"min_development_xp": 160000,
		"reward_gold": 550000,
		"unlock_summary": "快速路、地标建筑、高密度商业",
	},
	{
		"level": 16,
		"name": "繁荣都会",
		"tier": "大都会",
		"min_population": 180000,
		"min_development_xp": 240000,
		"reward_gold": 750000,
		"unlock_summary": "综合枢纽、高级市政",
	},
	{
		"level": 17,
		"name": "兴盛都会",
		"tier": "大都会",
		"min_population": 270000,
		"min_development_xp": 360000,
		"reward_gold": 1000000,
		"unlock_summary": "飞机制造前置、纪念建筑",
	},
	{
		"level": 18,
		"name": "广袤都会",
		"tier": "大都会",
		"min_population": 400000,
		"min_development_xp": 520000,
		"reward_gold": 1300000,
		"unlock_summary": "超大规模物流、政策槽位扩展",
	},
	{
		"level": 19,
		"name": "巨型都会",
		"tier": "大都会",
		"min_population": 600000,
		"min_development_xp": 800000,
		"reward_gold": 1800000,
		"unlock_summary": "顶级地标、跨区贸易加成",
	},
	{
		"level": 20,
		"name": "超级都市",
		"tier": "超级都市",
		"min_population": 1000000,
		"min_development_xp": 1200000,
		"reward_gold": 2500000,
		"unlock_summary": "终局内容：巨型都市圈、最高级生产链",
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


static func migrate_legacy_city_level(level: int) -> int:
	if level <= 0:
		return 1
	if level > MAX_CITY_LEVEL:
		return MAX_CITY_LEVEL
	if LEGACY_CITY_LEVEL_MAP.has(level):
		return int(LEGACY_CITY_LEVEL_MAP[level])
	return level


static func migrate_legacy_building_level(level: int) -> int:
	return migrate_legacy_city_level(level)


static func migrate_legacy_development_xp(xp: int) -> int:
	if xp <= 0:
		return 0
	if xp >= LEGACY_DEVELOPMENT_XP_THRESHOLD:
		return xp
	return xp * LEGACY_DEVELOPMENT_XP_SCALE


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


func get_next_level_progress_ratio(current_level: int) -> float:
	var next_level := get_next_level(current_level)
	if next_level < 0:
		return 1.0

	var current_milestone := get_milestone(current_level)
	var next_milestone := get_milestone(next_level)
	if current_milestone.is_empty() or next_milestone.is_empty():
		return 0.0

	var population := GameManager.population
	var pop_floor := int(current_milestone.get("min_population", 0))
	var pop_target := int(next_milestone.get("min_population", 0))
	var pop_ratio := 1.0
	if pop_target > pop_floor:
		pop_ratio = clampf(float(population - pop_floor) / float(pop_target - pop_floor), 0.0, 1.0)

	var xp_floor := int(current_milestone.get("min_development_xp", 0))
	var xp_target := int(next_milestone.get("min_development_xp", 0))
	var xp_ratio := 1.0
	if xp_target > xp_floor:
		xp_ratio = clampf(float(development_xp - xp_floor) / float(xp_target - xp_floor), 0.0, 1.0)

	return minf(pop_ratio, xp_ratio)


func format_hud_status_tooltip(current_level: int) -> String:
	var city_name := GameManager.city_name if GameManager.city_name != "" else "未命名城市"
	var report := get_progress_report(current_level)
	var lines: PackedStringArray = []
	lines.append(city_name)
	lines.append(
		"Lv.%d %s（%s）" % [
			current_level,
			report.get("current_name", ""),
			report.get("current_tier", ""),
		]
	)

	var pop_required := int(get_milestone(current_level).get("min_population", 0))
	var xp_required := int(get_milestone(current_level).get("min_development_xp", 0))
	if not report.get("is_max_level", false):
		var next_milestone := get_milestone(int(report.get("next_level", -1)))
		pop_required = int(next_milestone.get("min_population", pop_required))
		xp_required = int(next_milestone.get("min_development_xp", xp_required))

	lines.append("人口 %d / %d" % [GameManager.population, pop_required])
	lines.append("发展度 %d / %d" % [development_xp, xp_required])
	lines.append("建筑 %d" % BuildingManager.get_building_count())

	if report.get("is_max_level", false):
		lines.append("已达最高里程碑")
		return "\n".join(lines)

	lines.append("")
	lines.append("下一级：%s（%s）" % [report.get("next_name", ""), report.get("next_tier", "")])

	var unlock_summary: String = str(report.get("unlock_summary", ""))
	if unlock_summary != "":
		lines.append("解锁预览：%s" % unlock_summary)

	return "\n".join(lines)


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


## 根据当前人口与发展度，返回实际可达的最高里程碑等级（双条件缺一不可）
func get_highest_qualified_level() -> int:
	var snapshot := _collect_city_snapshot()
	var highest := 1
	for milestone in MILESTONES:
		var level := int(milestone.get("level", 0))
		if level <= 0:
			continue
		var min_pop := int(milestone.get("min_population", 0))
		var min_xp := int(milestone.get("min_development_xp", 0))
		if snapshot.population >= min_pop and development_xp >= min_xp:
			highest = level
		else:
			break
	return highest


func try_advance_city_level(current_level: int) -> int:
	return maxi(current_level, get_highest_qualified_level())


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
	add_development_xp(growth_amount * POPULATION_GROWTH_XP_MULTIPLIER, "population_growth")


func on_daily_passive_tick() -> void:
	var passive := maxi(1, int(GameManager.population))
	add_development_xp(passive, "daily_passive")


func sync_and_try_advance() -> void:
	var previous_level := GameManager.city_level
	var qualified_level := get_highest_qualified_level()
	if qualified_level == previous_level:
		return

	if qualified_level < previous_level:
		GameManager.city_level = qualified_level
		print(
			"[CityLevelManager] Milestone clamped: Lv.%d -> Lv.%d (requirements not met)" % [
				previous_level,
				qualified_level,
			]
		)
		EventSystem.publish(GameEvents.CITY_LEVEL_UP, {
			"previous_level": previous_level,
			"city_level": qualified_level,
			"milestone_name": get_milestone_name(qualified_level),
			"milestone_tier": get_milestone_tier(qualified_level),
			"report": get_progress_report(qualified_level),
			"is_clamped": true,
		})
		return

	for level in range(previous_level + 1, qualified_level + 1):
		_grant_milestone_reward(evaluate_level(level))

	GameManager.city_level = qualified_level
	print(
		"[CityLevelManager] Milestone reached: Lv.%d %s" % [
			qualified_level,
			get_milestone_name(qualified_level),
		]
	)
	EventSystem.publish(GameEvents.CITY_LEVEL_UP, {
		"previous_level": previous_level,
		"city_level": qualified_level,
		"milestone_name": get_milestone_name(qualified_level),
		"milestone_tier": get_milestone_tier(qualified_level),
		"report": get_progress_report(qualified_level),
	})


func get_save_data() -> Dictionary:
	return {"development_xp": development_xp}


func load_from_dict(data: Dictionary) -> void:
	development_xp = migrate_legacy_development_xp(int(data.get("development_xp", 0)))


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
	return base * DEVELOPMENT_XP_BUILDING_SCALE + int(cost_bonus / BUILD_COST_XP_DIVISOR)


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
