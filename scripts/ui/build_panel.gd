extends PanelContainer
## 建造面板 - 建筑选择界面

var category_tabs: TabContainer = null
var building_info: VBoxContainer = null
var close_button: Button = null

var selected_building: BuildingData = null
var recommended_building_id := ""
var _feedback_formatter := PlayerFeedbackFormatter.new()


func _ready() -> void:
	_bind_nodes()
	if close_button and not close_button.pressed.is_connected(_on_close):
		close_button.pressed.connect(_on_close)
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	_populate_categories()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)


func set_recommended_building_id(building_id: String) -> void:
	recommended_building_id = building_id
	if is_inside_tree():
		_populate_categories()


## 绑定场景节点，兼容唯一名称引用失效的运行时情况
func _bind_nodes() -> void:
	if not category_tabs:
		category_tabs = get_node_or_null("MarginContainer/VBoxContainer/Content/CategoryTabs") as TabContainer
	if not building_info:
		building_info = get_node_or_null("MarginContainer/VBoxContainer/Content/BuildingInfo") as VBoxContainer
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button


## 填充建筑分类
func _populate_categories() -> void:
	_bind_nodes()
	if not category_tabs:
		push_warning("[BuildPanel] CategoryTabs node not found")
		return

	for child in category_tabs.get_children():
		category_tabs.remove_child(child)
		child.queue_free()

	var categories := [
		{"name": "住宅", "category": Constants.BuildingCategory.RESIDENTIAL},
		{"name": "商业", "category": Constants.BuildingCategory.COMMERCIAL},
		{"name": "工业", "category": Constants.BuildingCategory.INDUSTRIAL},
		{"name": "服务", "category": Constants.BuildingCategory.SERVICE},
		{"name": "基础", "category": Constants.BuildingCategory.INFRASTRUCTURE},
		{"name": "特殊", "category": Constants.BuildingCategory.SPECIAL}
	]

	var recommended_building: BuildingData = null
	var recommended_tab_index := -1
	for cat_info in categories:
		var tab := VBoxContainer.new()
		tab.name = cat_info["name"]
		var tab_index := category_tabs.get_child_count()
		category_tabs.add_child(tab)

		# 获取该分类的建筑
		var buildings := BuildingDatabase.get_buildings_by_category(cat_info["category"])

		for building in buildings:
			var btn := Button.new()
			btn.text = _format_building_button_text(building)
			btn.custom_minimum_size = Vector2(200, 40)
			_apply_recommended_button_style(btn, building)
			btn.pressed.connect(_on_building_selected.bind(building))
			tab.add_child(btn)

			if _is_recommended_building(building):
				recommended_building = building
				recommended_tab_index = tab_index

	if recommended_building:
		_select_recommended_building(recommended_building, recommended_tab_index)
	elif selected_building:
		_show_building_info(selected_building)


func _format_building_button_text(building: BuildingData) -> String:
	if _is_recommended_building(building):
		return "%s (推荐)" % building.building_name
	return building.building_name


func _apply_recommended_button_style(button: Button, building: BuildingData) -> void:
	if not _is_recommended_building(building):
		return
	button.tooltip_text = "当前目标推荐建造"
	button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.55))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.55))


func _select_recommended_building(building: BuildingData, tab_index: int) -> void:
	if category_tabs and tab_index >= 0:
		category_tabs.current_tab = tab_index
	_on_building_selected(building)


func _is_recommended_building(building: BuildingData) -> bool:
	return building != null and recommended_building_id != "" and building.id == recommended_building_id


## 选择建筑
func _on_building_selected(building: BuildingData) -> void:
	selected_building = building
	_show_building_info(building)


## 显示建筑信息
func _show_building_info(building: BuildingData) -> void:
	_bind_nodes()
	if not building_info:
		push_warning("[BuildPanel] BuildingInfo node not found")
		return

	# 清除现有信息
	for child in building_info.get_children():
		building_info.remove_child(child)
		child.queue_free()

	# 建筑名称
	var name_label := Label.new()
	name_label.text = building.building_name
	name_label.add_theme_font_size_override("font_size", 24)
	building_info.add_child(name_label)

	if _is_recommended_building(building):
		var target_label := Label.new()
		target_label.text = "当前目标推荐建造"
		target_label.add_theme_font_size_override("font_size", 14)
		target_label.modulate = Color(1.0, 0.88, 0.28)
		building_info.add_child(target_label)

	# 建筑描述
	var desc_label := Label.new()
	desc_label.text = building.description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_info.add_child(desc_label)

	# 建造成本
	var cost_label := Label.new()
	cost_label.text = "建造成本:"
	cost_label.add_theme_font_size_override("font_size", 16)
	building_info.add_child(cost_label)

	var resource_names := _get_resource_names(building.build_cost)
	for cost in building.build_cost:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0)
		var current: int = ResourceManager.get_resource_amount(resource_id)

		var cost_item := Label.new()
		cost_item.text = _feedback_formatter.format_build_cost_line(
			resource_id,
			amount,
			current,
			resource_names
		)
		cost_item.add_theme_font_size_override("font_size", 14)

		# 如果资源不足，显示红色
		if current < amount:
			cost_item.modulate = Color.RED

		building_info.add_child(cost_item)

	var missing_cost_text := _feedback_formatter.format_missing_cost(
		building.build_cost,
		_get_current_amounts(building.build_cost),
		resource_names
	)
	if missing_cost_text != "":
		var missing_label := Label.new()
		missing_label.text = missing_cost_text
		missing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing_label.add_theme_font_size_override("font_size", 14)
		missing_label.modulate = Color(1.0, 0.25, 0.2)
		building_info.add_child(missing_label)

	# 建造时间
	var time_label := Label.new()
	time_label.text = "建造时间: %.1f秒" % building.build_time
	time_label.add_theme_font_size_override("font_size", 14)
	building_info.add_child(time_label)

	# 建造按钮
	var build_btn := Button.new()
	build_btn.text = "建造"
	build_btn.custom_minimum_size = Vector2(200, 50)
	build_btn.pressed.connect(_on_build_pressed)
	building_info.add_child(build_btn)

	# 检查是否可以建造
	build_btn.disabled = not building.has_build_cost()
	if build_btn.disabled:
		build_btn.text = "资源不足"


## 资源变化时刷新当前建筑成本
func _on_resource_changed(_data = null) -> void:
	if selected_building:
		_show_building_info(selected_building)


func _get_current_amounts(build_cost: Array) -> Dictionary:
	var result: Dictionary = {}
	for cost in build_cost:
		var resource_id: String = cost.get("resource_id", "")
		result[resource_id] = ResourceManager.get_resource_amount(resource_id)
	return result


func _get_resource_names(build_cost: Array) -> Dictionary:
	var result: Dictionary = {}
	for cost in build_cost:
		var resource_id: String = cost.get("resource_id", "")
		if resource_id != "":
			result[resource_id] = _get_resource_display_name(resource_id)
	return result


func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


## 点击建造
func _on_build_pressed() -> void:
	if selected_building:
		# 开始放置建筑
		var placer := get_node_or_null("../BuildingPlacer") as BuildingPlacer
		if placer:
			placer.start_placement(selected_building.id)
		hide()


## 关闭面板
func _on_close() -> void:
	hide()
