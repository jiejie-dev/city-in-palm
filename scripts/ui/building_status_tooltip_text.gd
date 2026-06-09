class_name BuildingStatusTooltipText
extends RefCounted
## 建筑状态与生产摘要文本，供详情面板与世界悬停提示复用。

static var _feedback_formatter: PlayerFeedbackFormatter


static func _get_formatter() -> PlayerFeedbackFormatter:
	if _feedback_formatter == null:
		_feedback_formatter = PlayerFeedbackFormatter.new()
	return _feedback_formatter


static func format_hover(instance: BuildingInstance) -> String:
	if instance == null:
		return ""

	var config := _get_building_config(instance.config_id)
	if config == null:
		return instance.config_id

	var lines: Array[String] = [config.building_name]
	if instance.is_under_construction:
		lines.append("建造中: %d%%" % int(instance.construction_progress * 100.0))
		var remaining_text := format_construction_remaining_time(instance, config)
		if remaining_text != "":
			lines.append(remaining_text)
		return "\n".join(lines)

	var production_text := format_production_summary(instance, config)
	if production_text != "":
		lines.append(production_text)
	return "\n".join(lines)


static func format_production_summary(instance: BuildingInstance, config: BuildingData = null) -> String:
	if instance == null:
		return ""

	if config == null:
		config = _get_building_config(instance.config_id)
	if config == null:
		return ""

	var chains := _get_active_chains_for_building(instance.id)
	if chains.is_empty():
		if config.output_resources.size() > 0:
			return "等待生产..."
		return "无生产"

	var chain: ProductionChainInstance = chains[0]
	var chain_config: ProductionChain = _get_production_chain_config(chain.config_id)
	if chain_config == null:
		return ""

	var status_report := ProductionManager.build_chain_status_report(chain)
	if bool(status_report.get("is_paused", chain.is_paused)):
		return format_paused_production_label(config.building_name, chain_config, chain, status_report)
	return format_active_production_label(config.building_name, chain_config, chain, status_report)


static func format_construction_remaining_time(instance: BuildingInstance, config: BuildingData = null) -> String:
	if instance == null or not instance.is_under_construction:
		return ""

	if config == null:
		config = _get_building_config(instance.config_id)

	var build_time := config.build_time if config else 0.0
	if build_time <= 0.0:
		return ""

	var remaining_progress := 1.0 - clampf(instance.construction_progress, 0.0, 1.0)
	var build_speed := 1.0
	if not Engine.is_editor_hint():
		var tile := GridManager.get_tile_at(instance.position)
		if tile and tile.build_speed_bonus > 0.0:
			build_speed = tile.build_speed_bonus

	var remaining_seconds := (remaining_progress * build_time) / build_speed
	return "剩余: %s" % _format_seconds_ceiled(remaining_seconds)


static func format_paused_production_label(
	building_name: String,
	chain_config: ProductionChain,
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var step := chain.get_current_step(chain_config)
	var resource_names := _get_resource_names_from_step(step)
	var utility_text := _get_formatter().format_production_blocked_reasons(
		status_report.get("blocked_reasons", [])
	)
	var missing_text := _get_formatter().format_missing_production_inputs(
		step,
		_get_current_amounts_from_step(step),
		resource_names
	)
	var reason_text := utility_text if utility_text != "" else missing_text
	var status := "暂停 - 资源不足" if reason_text == "" else "暂停 - %s" % reason_text
	var output_summary := _get_formatter().format_step_output(step, chain.efficiency, resource_names)
	var efficiency_summary := _format_production_efficiency_summary(chain, status_report)

	if output_summary == "":
		return "%s：%s %s%s" % [building_name, chain_config.chain_name, status, efficiency_summary]

	return "%s：%s %s | %s%s" % [
		building_name,
		chain_config.chain_name,
		status,
		output_summary,
		efficiency_summary,
	]


static func format_active_production_label(
	building_name: String,
	chain_config: ProductionChain,
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var step := chain.get_current_step(chain_config)
	var line := _get_formatter().format_production_line(
		building_name,
		chain_config.chain_name,
		chain.progress,
		false,
		step,
		chain.efficiency,
		_get_resource_names_from_step(step)
	)
	return "%s%s" % [line, _format_production_efficiency_summary(chain, status_report)]


static func _format_production_efficiency_summary(
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var service_multiplier := float(status_report.get("service_efficiency_multiplier", 1.0))
	var parts: Array[String] = ["效率: %d%%" % roundi(chain.efficiency * 100.0)]
	if not is_equal_approx(service_multiplier, 1.0):
		parts.append("服务效率: %d%%" % roundi(service_multiplier * 100.0))
	return " | %s" % " | ".join(parts)


static func _get_active_chains_for_building(building_id: String) -> Array:
	if Engine.is_editor_hint():
		return []
	return ProductionManager.get_active_chains_for_building(building_id)


static func _get_production_chain_config(chain_id: String) -> ProductionChain:
	if Engine.is_editor_hint():
		return null
	return ProductionManager.get_all_chain_configs().get(chain_id)


static func _get_resource_names_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in ["input", "output"]:
		var items: Array = step.get(key, [])
		for item in items:
			var resource_id: String = item.get("resource_id", "")
			if resource_id != "":
				result[resource_id] = _get_resource_display_name(resource_id)
	return result


static func _get_current_amounts_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])
	for item in input:
		var resource_id: String = item.get("resource_id", "")
		if resource_id == "":
			continue
		result[resource_id] = 0 if Engine.is_editor_hint() else ResourceManager.get_resource_amount(resource_id)
	return result


static func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


static func _get_building_config(config_id: String) -> BuildingData:
	if not Engine.is_editor_hint():
		var config := BuildingDatabase.get_building_config(config_id)
		if config:
			return config

	var resource_path := "res://resources/buildings/%s.tres" % config_id
	if ResourceLoader.exists(resource_path):
		var resource = load(resource_path)
		if resource is BuildingData:
			return resource
	return null


static func _format_seconds_ceiled(seconds: float) -> String:
	if seconds <= 0.0:
		return "0秒"
	return "%d秒" % ceili(seconds)
