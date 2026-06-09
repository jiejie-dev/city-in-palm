extends Node
## 科研管理器 - 科技研究与效果应用

var researched_techs: Array[String] = []
var current_research_id: String = ""
var research_progress: float = 0.0
var research_speed: float = 1.0

const RESEARCH_LAB_SPEED_BONUS := 0.5


func _ready() -> void:
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.unsubscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)


func reset() -> void:
	researched_techs.clear()
	current_research_id = ""
	research_progress = 0.0
	research_speed = 1.0


func _process(delta: float) -> void:
	if GameManager.current_state != Constants.GameState.PLAYING:
		return
	if current_research_id == "":
		return

	var tech := TechDatabase.get_technology(current_research_id)
	if tech == null:
		current_research_id = ""
		research_progress = 0.0
		return

	research_progress += _get_effective_research_speed() * delta
	if research_progress >= tech.research_cost:
		_complete_research(tech)


func can_research(tech_id: String) -> bool:
	if researched_techs.has(tech_id):
		return false
	var tech := TechDatabase.get_technology(tech_id)
	if tech == null:
		return false
	for prereq in tech.prerequisites:
		if not researched_techs.has(prereq):
			return false
	return true


func start_research(tech_id: String) -> bool:
	if not can_research(tech_id):
		return false
	current_research_id = tech_id
	research_progress = 0.0
	return true


func cancel_research() -> void:
	current_research_id = ""
	research_progress = 0.0


func is_researched(tech_id: String) -> bool:
	return researched_techs.has(tech_id)


func get_effect_bonus(effect_key: String) -> float:
	var total := 0.0
	for tech_id in researched_techs:
		var tech := TechDatabase.get_technology(tech_id)
		if tech and tech.effects.has(effect_key):
			total += float(tech.effects[effect_key])
	return total


func get_production_efficiency_multiplier(category_hint: String = "") -> float:
	var multiplier := 1.0
	multiplier += get_effect_bonus("production_efficiency")
	multiplier += get_effect_bonus("manufacturing_efficiency")
	multiplier += get_effect_bonus("mining_efficiency")
	multiplier += get_effect_bonus("farm_yield")
	if category_hint == "资源采集":
		multiplier += get_effect_bonus("mining_efficiency")
	elif category_hint == "加工制造" or category_hint == "高级制造":
		multiplier += get_effect_bonus("manufacturing_efficiency")
	elif category_hint == "农场":
		multiplier += get_effect_bonus("farm_yield")
	return maxf(multiplier, 0.1)


func get_research_save_data() -> Dictionary:
	return {
		"researched_techs": researched_techs.duplicate(),
		"current_research_id": current_research_id,
		"research_progress": research_progress,
	}


func load_from_dict(data: Dictionary) -> void:
	researched_techs = []
	for tech_id in data.get("researched_techs", []):
		researched_techs.append(str(tech_id))
	current_research_id = str(data.get("current_research_id", ""))
	research_progress = float(data.get("research_progress", 0.0))


func _complete_research(tech: TechnologyData) -> void:
	if researched_techs.has(tech.id):
		current_research_id = ""
		research_progress = 0.0
		return

	researched_techs.append(tech.id)
	current_research_id = ""
	research_progress = 0.0

	EventSystem.publish(GameEvents.TECH_RESEARCHED, {
		"tech_id": tech.id,
		"display_name": tech.display_name,
	})
	EventSystem.publish(GameEvents.TECH_UNLOCKED, {
		"tech_id": tech.id,
		"unlocks_buildings": tech.unlocks_buildings,
	})


func _get_effective_research_speed() -> float:
	return research_speed + _get_research_lab_bonus()


func _get_research_lab_bonus() -> float:
	var lab_count := 0
	for building in BuildingManager.get_all_buildings().values():
		if not building.is_active:
			continue
		if building.config_id == "research_lab":
			lab_count += 1
	return float(lab_count) * RESEARCH_LAB_SPEED_BONUS


func _on_building_completed(_data = null) -> void:
	pass


func _on_building_removed(_data = null) -> void:
	pass
