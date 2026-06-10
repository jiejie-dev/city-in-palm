extends UIModalFrame
## 科技树面板

const ACTION_LIST_ROW_SCENE := preload("res://resources/ui/components/ui_action_list_row.tscn")

var category_tabs: TabContainer = null
var close_button: Button = null
var research_status_label: Label = null
var research_progress_bar: ProgressBar = null
var cancel_research_button: Button = null


func _ready() -> void:
	super._ready()
	_bind_nodes()
	set_modal_title("科技树")
	if category_tabs:
		UIPanelStyles.apply_tab_container_style(category_tabs)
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
	open_modal()
	_populate_categories()
	_update_research_status()


const _MODAL_CONTENT_ROOT := "ModalPanel/MarginContainer/VBoxContainer"


func _bind_nodes() -> void:
	if not category_tabs:
		category_tabs = get_node_or_null("%s/Content/CategoryTabs" % _MODAL_CONTENT_ROOT) as TabContainer
	if not close_button:
		close_button = get_node_or_null("%CloseButton") as Button
	if not research_status_label:
		research_status_label = get_node_or_null(
			"%s/ResearchSection/ResearchStatusLabel" % _MODAL_CONTENT_ROOT
		) as Label
	if not research_progress_bar:
		research_progress_bar = get_node_or_null(
			"%s/ResearchSection/ResearchProgressBar" % _MODAL_CONTENT_ROOT
		) as ProgressBar
	if not cancel_research_button:
		cancel_research_button = get_node_or_null(
			"%s/ResearchSection/CancelResearchButton" % _MODAL_CONTENT_ROOT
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
		tab.add_theme_constant_override("separation", 10)
		category_tabs.add_child(tab)

		for tech in technologies:
			tab.add_child(_create_tech_row(tech))


func _create_tech_row(tech: TechnologyData) -> Control:
	var row: UIActionListRow = ACTION_LIST_ROW_SCENE.instantiate()
	var status_text := ""
	var status_color := UIColorPalette.get_text_secondary()

	if ResearchManager.is_researched(tech.id):
		status_text = "已完成"
		status_color = UIColorPalette.get_primary_green()
	elif ResearchManager.current_research_id == tech.id:
		status_text = "研究中"
		status_color = UIColorPalette.get_warning_orange()
	elif ResearchManager.can_research(tech.id):
		status_text = "可研究 · 消耗 %.0f 点" % tech.research_cost
		status_color = UIColorPalette.get_primary_blue()
	else:
		status_text = _format_prerequisites(tech)
		status_color = UIColorPalette.get_warning_orange()

	row.setup_content(tech.display_name, tech.description, status_text, status_color)

	if ResearchManager.is_researched(tech.id):
		row.add_action("research", "已完成", UIActionListRow.ActionVariant.SECONDARY, true)
	elif ResearchManager.current_research_id == tech.id:
		row.add_action("research", "研究中", UIActionListRow.ActionVariant.SECONDARY, true)
	elif ResearchManager.can_research(tech.id):
		row.add_action("research", "研究", UIActionListRow.ActionVariant.PRIMARY)
		row.action_pressed.connect(_on_tech_row_action.bind(tech.id))
	else:
		row.add_action("research", "锁定", UIActionListRow.ActionVariant.SECONDARY, true)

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


func _on_tech_row_action(tech_id: String, _action_id: String) -> void:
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
	close_modal()
