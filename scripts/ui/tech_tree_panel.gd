extends PanelContainer
## 科技树面板

var category_tabs: TabContainer = null
var close_button: Button = null
var research_status_label: Label = null
var research_progress_bar: ProgressBar = null
var cancel_research_button: Button = null


func _ready() -> void:
	_bind_nodes()
	if close_button and not close_button.pressed.is_connected(_on_close_pressed):
		close_button.pressed.connect(_on_close_pressed)
	if cancel_research_button and not cancel_research_button.pressed.is_connected(_on_cancel_research_pressed):
		cancel_research_button.pressed.connect(_on_cancel_research_pressed)

	EventSystem.subscribe(GameEvents.TECH_RESEARCHED, _on_tech_state_changed)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_tech_state_changed)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_tech_state_changed)
	_populate_categories()
	_update_research_status()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.TECH_RESEARCHED, _on_tech_state_changed)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_tech_state_changed)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_tech_state_changed)


func _process(_delta: float) -> void:
	if visible:
		_update_research_status()


func open_panel() -> void:
	_bind_nodes()
	visible = true
	_populate_categories()
	_update_research_status()


func _bind_nodes() -> void:
	if not category_tabs:
		category_tabs = get_node_or_null("MarginContainer/VBoxContainer/Content/CategoryTabs") as TabContainer
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button
	if not research_status_label:
		research_status_label = get_node_or_null(
			"MarginContainer/VBoxContainer/ResearchSection/ResearchStatusLabel"
		) as Label
	if not research_progress_bar:
		research_progress_bar = get_node_or_null(
			"MarginContainer/VBoxContainer/ResearchSection/ResearchProgressBar"
		) as ProgressBar
	if not cancel_research_button:
		cancel_research_button = get_node_or_null(
			"MarginContainer/VBoxContainer/ResearchSection/CancelResearchButton"
		) as Button


func _populate_categories() -> void:
	_bind_nodes()
	if not category_tabs:
		return

	for child in category_tabs.get_children():
		category_tabs.remove_child(child)
		child.queue_free()

	for category in TechnologyData.TechCategory.values():
		var technologies := TechDatabase.get_technologies_by_category(category)
		if technologies.is_empty():
			continue

		var tab := VBoxContainer.new()
		tab.name = TechnologyData.category_display_name(category)
		tab.add_theme_constant_override("separation", 8)
		category_tabs.add_child(tab)

		for tech in technologies:
			tab.add_child(_create_tech_row(tech))


func _create_tech_row(tech: TechnologyData) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var title := Label.new()
	title.text = tech.display_name
	title.add_theme_font_size_override("font_size", 16)
	info.add_child(title)

	var desc := Label.new()
	desc.text = tech.description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.modulate = Color(1.0, 1.0, 1.0, 0.75)
	info.add_child(desc)

	var status := Label.new()
	if ResearchManager.is_researched(tech.id):
		status.text = "已完成"
		status.modulate = Color(0.45, 0.95, 0.55)
	elif ResearchManager.current_research_id == tech.id:
		status.text = "研究中"
		status.modulate = Color(0.95, 0.82, 0.25)
	elif ResearchManager.can_research(tech.id):
		status.text = "可研究 · 消耗 %.0f 点" % tech.research_cost
	else:
		status.text = _format_prerequisites(tech)
		status.modulate = Color(1.0, 0.65, 0.35)
	info.add_child(status)

	row.add_child(info)

	var action := Button.new()
	action.custom_minimum_size = Vector2(96, 0)
	if ResearchManager.is_researched(tech.id):
		action.text = "已完成"
		action.disabled = true
	elif ResearchManager.current_research_id == tech.id:
		action.text = "研究中"
		action.disabled = true
	elif ResearchManager.can_research(tech.id):
		action.text = "研究"
		action.pressed.connect(_on_start_research_pressed.bind(tech.id))
	else:
		action.text = "锁定"
		action.disabled = true

	row.add_child(action)
	return row


func _format_prerequisites(tech: TechnologyData) -> String:
	if tech.prerequisites.is_empty():
		return "尚未解锁"
	var names: PackedStringArray = []
	for prereq_id in tech.prerequisites:
		var prereq := TechDatabase.get_technology(prereq_id)
		if prereq:
			names.append(prereq.display_name)
		else:
			names.append(prereq_id)
	return "需要: %s" % " + ".join(names)


func _update_research_status() -> void:
	_bind_nodes()
	if not research_status_label or not research_progress_bar:
		return

	if ResearchManager.current_research_id == "":
		research_status_label.text = "当前未进行科研"
		research_progress_bar.value = 0.0
		if cancel_research_button:
			cancel_research_button.visible = false
		return

	var tech := TechDatabase.get_technology(ResearchManager.current_research_id)
	if tech == null:
		research_status_label.text = "当前未进行科研"
		research_progress_bar.value = 0.0
		if cancel_research_button:
			cancel_research_button.visible = false
		return

	research_status_label.text = "正在研究：%s（%.0f / %.0f）" % [
		tech.display_name,
		ResearchManager.research_progress,
		tech.research_cost,
	]
	research_progress_bar.max_value = tech.research_cost
	research_progress_bar.value = ResearchManager.research_progress
	if cancel_research_button:
		cancel_research_button.visible = true


func _on_start_research_pressed(tech_id: String) -> void:
	if ResearchManager.start_research(tech_id):
		_populate_categories()
		_update_research_status()


func _on_cancel_research_pressed() -> void:
	ResearchManager.cancel_research()
	_populate_categories()
	_update_research_status()


func _on_tech_state_changed(_data = null) -> void:
	if is_inside_tree():
		_populate_categories()
		_update_research_status()


func _on_close_pressed() -> void:
	hide()
