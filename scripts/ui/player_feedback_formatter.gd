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
	var missing_parts: Array[String] = []
	var input: Array = step.get("input", [])

	for item in input:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		var current: int = current_amounts.get(resource_id, 0)
		var missing: int = amount - current
		if missing > 0:
			missing_parts.append("%s还差 %d" % [_get_resource_name(resource_id, resource_names), missing])

	if missing_parts.is_empty():
		return ""

	return "缺少：%s" % "，".join(missing_parts)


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
		return "%s 生产暂停：资源不足" % building_name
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


func _get_resource_name(resource_id: String, resource_names: Dictionary) -> String:
	return resource_names.get(resource_id, resource_id)


func _format_seconds(seconds: float) -> String:
	if is_equal_approx(seconds, roundf(seconds)):
		return "%d秒" % roundi(seconds)
	return "%.1f秒" % seconds
