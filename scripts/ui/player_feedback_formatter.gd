class_name PlayerFeedbackFormatter
extends RefCounted
## 玩家可见反馈文本格式化器


func format_missing_cost(
	build_cost: Array,
	current_amounts: Dictionary,
	resource_names: Dictionary = {}
) -> String:
	var missing_parts: Array[String] = []

	for cost in build_cost:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0)
		var current: int = current_amounts.get(resource_id, 0)
		var missing: int = amount - current
		if missing > 0:
			missing_parts.append("%s还差 %d" % [_get_resource_name(resource_id, resource_names), missing])

	if missing_parts.is_empty():
		return ""

	return "资源不足：%s" % "，".join(missing_parts)


func format_build_cost_line(
	resource_id: String,
	amount: int,
	current_amount: int,
	resource_names: Dictionary = {}
) -> String:
	return "  %s: %d (拥有: %d)" % [
		_get_resource_name(resource_id, resource_names),
		amount,
		current_amount,
	]


func format_production_line(
	building_name: String,
	chain_name: String,
	progress: float,
	is_paused: bool,
	step: Dictionary,
	efficiency: float = 1.0,
	resource_names: Dictionary = {}
) -> String:
	var status := "暂停 - 资源不足" if is_paused else "%d%%" % roundi(clampf(progress, 0.0, 1.0) * 100.0)
	var output_summary := format_step_output(step, efficiency, resource_names)

	if output_summary == "":
		return "%s：%s %s" % [building_name, chain_name, status]

	return "%s：%s %s | %s" % [building_name, chain_name, status, output_summary]


func format_missing_production_inputs(
	step: Dictionary,
	current_amounts: Dictionary,
	resource_names: Dictionary = {}
) -> String:
	return format_missing_inputs_report(
		_build_missing_inputs_from_step(step, current_amounts),
		resource_names
	)


func format_missing_inputs_report(
	missing_inputs: Dictionary,
	resource_names: Dictionary = {}
) -> String:
	var missing_parts: Array[String] = []

	for resource_id in missing_inputs:
		var entry: Dictionary = missing_inputs[resource_id]
		var missing: int = int(entry.get("missing", 0))
		if missing > 0:
			missing_parts.append(
				"%s还差 %d" % [_get_resource_name(str(resource_id), resource_names), missing]
			)

	if missing_parts.is_empty():
		return ""

	return "缺少：%s" % "，".join(missing_parts)


func format_production_pause_reason(
	status_report: Dictionary,
	step: Dictionary = {},
	current_amounts: Dictionary = {},
	resource_names: Dictionary = {}
) -> String:
	var utility_text := format_production_blocked_reasons(status_report.get("blocked_reasons", []))
	if utility_text != "":
		return utility_text

	var missing_text := format_missing_inputs_report(status_report.get("missing_inputs", {}), resource_names)
	if missing_text != "":
		return missing_text

	if not step.is_empty():
		missing_text = format_missing_production_inputs(step, current_amounts, resource_names)
		if missing_text != "":
			return missing_text

	return _format_fallback_production_pause_reason(status_report)


func format_production_blocked_reasons(blocked_reasons: Array) -> String:
	var visible_reasons: Array[String] = []
	for reason in blocked_reasons:
		var reason_text := str(reason)
		if reason_text != "" and not visible_reasons.has(reason_text):
			visible_reasons.append(reason_text)

	if visible_reasons.is_empty():
		return ""

	return "缺少市政服务：%s" % "，".join(visible_reasons)


func format_production_status_notification(
	building_name: String,
	status: String,
	reason: String = ""
) -> String:
	if status == "paused":
		if reason != "":
			return "%s 生产暂停：%s" % [building_name, reason]
		return "%s 生产暂停：等待生产条件恢复" % building_name
	if status == "active" or status == "running":
		return "%s 生产已恢复" % building_name
	return ""


func format_step_output(
	step: Dictionary,
	efficiency: float = 1.0,
	resource_names: Dictionary = {}
) -> String:
	var output: Array = step.get("output", [])
	if output.is_empty():
		return ""

	var production_time: float = step.get("production_time", 1.0)
	var time_text := _format_seconds(production_time)
	var parts: Array[String] = []

	for item in output:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		var produced_amount: int = roundi(amount * efficiency)
		parts.append("+%d %s/%s" % [
			produced_amount,
			_get_resource_name(resource_id, resource_names),
			time_text,
		])

	return "，".join(parts)


func format_building_completed(building_name: String) -> String:
	return "%s 建造完成" % building_name


func format_building_started(building_name: String, build_time: float) -> String:
	if build_time <= 0.0:
		return "已开始建造：%s" % building_name
	return "已开始建造：%s\n预计 %s完成" % [
		building_name,
		_format_seconds(build_time),
	]


func _build_missing_inputs_from_step(step: Dictionary, current_amounts: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])

	for item in input:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		if resource_id == "" or amount <= 0:
			continue

		var current: int = current_amounts.get(resource_id, 0)
		var missing := amount - current
		if missing > 0:
			result[resource_id] = {
				"required": amount,
				"current": current,
				"missing": missing,
			}

	return result


func _format_fallback_production_pause_reason(status_report: Dictionary) -> String:
	var utility_status: Dictionary = status_report.get("utility_status", {})
	var utility_reasons: Array = utility_status.get("blocked_reasons", [])
	var utility_text := format_production_blocked_reasons(utility_reasons)
	if utility_text != "":
		return utility_text

	if not bool(utility_status.get("has_power", true)):
		return "缺少市政服务：道路网络未连接发电设施"
	if not bool(utility_status.get("has_water", true)):
		return "缺少市政服务：道路网络未连接水利设施"
	if not bool(utility_status.get("has_road", true)):
		return "缺少市政服务：建筑未连接道路"

	return "等待生产条件恢复"


func _get_resource_name(resource_id: String, resource_names: Dictionary) -> String:
	return resource_names.get(resource_id, resource_id)


func _format_seconds(seconds: float) -> String:
	if is_equal_approx(seconds, roundf(seconds)):
		return "%d秒" % roundi(seconds)
	return "%.1f秒" % seconds
