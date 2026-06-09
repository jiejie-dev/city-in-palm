extends PanelContainer
## 城市里程碑面板 — 参考天际线发展度界面

var close_button: Button = null
var summary_label: Label = null
var progress_bar: ProgressBar = null
var milestone_list: VBoxContainer = null


func _ready() -> void:
	_bind_nodes()
	if close_button and not close_button.pressed.is_connected(_on_close_pressed):
		close_button.pressed.connect(_on_close_pressed)

	EventSystem.subscribe(GameEvents.CITY_LEVEL_UP, _on_progress_changed)
	EventSystem.subscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_progress_changed)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_progress_changed)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_progress_changed)
	_refresh_display()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.CITY_LEVEL_UP, _on_progress_changed)
	EventSystem.unsubscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_progress_changed)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_progress_changed)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_progress_changed)


func open_panel() -> void:
	_bind_nodes()
	visible = true
	_refresh_display()


func _bind_nodes() -> void:
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button
	if not summary_label:
		summary_label = get_node_or_null("MarginContainer/VBoxContainer/SummaryLabel") as Label
	if not progress_bar:
		progress_bar = get_node_or_null("MarginContainer/VBoxContainer/ProgressBar") as ProgressBar
	if not milestone_list:
		milestone_list = get_node_or_null(
			"MarginContainer/VBoxContainer/Content/MilestoneScroll/MilestoneList"
		) as VBoxContainer


func _refresh_display() -> void:
	_bind_nodes()
	if not milestone_list:
		return

	var report: Dictionary = CityLevelManager.get_progress_report(GameManager.city_level)
	if summary_label:
		if report.get("is_max_level", false):
			summary_label.text = "%s（%s）| 发展度 %d | 人口 %d" % [
				report.get("current_name", ""),
				report.get("current_tier", ""),
				int(report.get("development_xp", 0)),
				GameManager.population,
			]
		else:
			summary_label.text = "%s → %s | 发展度 %d | 人口 %d" % [
				report.get("current_name", ""),
				report.get("next_name", ""),
				int(report.get("development_xp", 0)),
				GameManager.population,
			]

	if progress_bar:
		progress_bar.max_value = 100.0
		progress_bar.value = _calculate_dual_progress_percent(report)

	for child in milestone_list.get_children():
		milestone_list.remove_child(child)
		child.queue_free()

	for milestone in CityLevelManager.MILESTONES:
		if int(milestone.get("level", 0)) <= 1:
			continue
		milestone_list.add_child(_create_milestone_row(milestone))


func _calculate_dual_progress_percent(report: Dictionary) -> float:
	if report.get("is_max_level", false):
		return 100.0

	var checks: Array = report.get("checks", [])
	if checks.is_empty():
		return 0.0

	var met_count := 0
	for check in checks:
		if check is Dictionary and check.get("met", false):
			met_count += 1
	return float(met_count) / float(checks.size()) * 100.0


func _create_milestone_row(milestone: Dictionary) -> Control:
	var level: int = int(milestone.get("level", 0))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)

	var title := Label.new()
	var status_prefix := "○"
	if level < GameManager.city_level:
		status_prefix = "✓"
	elif level == GameManager.city_level:
		status_prefix = "●"

	title.text = "%s Lv.%d %s（%s）" % [
		status_prefix,
		level,
		milestone.get("name", ""),
		milestone.get("tier", ""),
	]
	row.add_child(title)

	var detail := Label.new()
	detail.text = "人口≥%d | 发展度≥%d | 奖励金币 %d" % [
		int(milestone.get("min_population", 0)),
		int(milestone.get("min_development_xp", 0)),
		int(milestone.get("reward_gold", 0)),
	]
	detail.modulate = Color(1.0, 1.0, 1.0, 0.75)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(detail)

	var unlock := Label.new()
	unlock.text = "解锁：%s" % milestone.get("unlock_summary", "")
	unlock.modulate = Color(0.82, 0.9, 1.0)
	unlock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(unlock)

	return row


func _on_progress_changed(_data = null) -> void:
	_refresh_display()


func _on_close_pressed() -> void:
	hide()
