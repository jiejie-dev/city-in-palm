extends PanelContainer
## 建造面板 - 建筑选择界面

var category_tabs: TabContainer = null
var building_info: VBoxContainer = null
var close_button: Button = null

var selected_building: BuildingData = null
var recommended_building_id := ""
var _feedback_formatter := PlayerFeedbackFormatter.new()


const TECH_DISPLAY_NAMES := {
	"blast_furnace": "高炉技术",
	"irrigation": "灌溉技术",
	"greenhouse_technology": "温室技术",
	"public_health": "公共卫生",
	"recycling": "回收技术",
	"rail_transport": "铁路运输",
	"freight_rail": "货运铁路",
	"port_engineering": "港口工程",
	"aviation_transport": "航空运输",
	"efficient_boiler": "高效锅炉",
	"gas_turbine": "燃气轮机",
	"hydraulic_engineering": "水利工程",
	"dam_engineering": "大坝工程",
	"offshore_wind_power": "海上风电",
	"geothermal_survey": "地热勘探",
	"nuclear_engineering": "核能工程",
	"grid_storage": "电网储能",
	"traffic_engineering": "交通工程",
}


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

	var recommended_building: BuildingData = null
	var recommended_tab_index := -1
	for cat_info in get_category_definitions():
		var tab := VBoxContainer.new()
		tab.name = cat_info["name"]
		tab.add_theme_constant_override("separation", 8)
		var tab_index := category_tabs.get_child_count()
		category_tabs.add_child(tab)

		var category: Constants.BuildingCategory = cat_info["category"]
		if _is_category_locked(cat_info):
			_add_locked_category_hint(tab, cat_info)
			continue

		var subcategories := get_subcategories_for_category(category)
		if subcategories.is_empty():
			var recommended := _add_building_buttons(
				tab,
				BuildingDatabase.get_buildings_by_category(category),
				tab_index
			)
			if recommended.has("building"):
				recommended_building = recommended["building"]
				recommended_tab_index = recommended["tab_index"]
		else:
			for subcategory in subcategories:
				var heading := Label.new()
				heading.text = subcategory
				heading.add_theme_font_size_override("font_size", 16)
				tab.add_child(heading)

				var recommended := _add_building_buttons(
					tab,
					BuildingDatabase.get_buildings_by_category_and_subcategory(category, subcategory),
					tab_index
				)
				if recommended.has("building"):
					recommended_building = recommended["building"]
					recommended_tab_index = recommended["tab_index"]

	if recommended_building:
		_select_recommended_building(recommended_building, recommended_tab_index)
	elif selected_building:
		_show_building_info(selected_building)


func get_category_definitions() -> Array:
	return [
		{"name": "道路", "category": Constants.BuildingCategory.ROAD, "min_city_level": 1},
		{"name": "交通", "category": Constants.BuildingCategory.TRANSPORTATION, "min_city_level": 3},
		{"name": "住宅", "category": Constants.BuildingCategory.RESIDENTIAL, "min_city_level": 1},
		{"name": "商业", "category": Constants.BuildingCategory.COMMERCIAL, "min_city_level": 1},
		{"name": "工业", "category": Constants.BuildingCategory.INDUSTRIAL, "min_city_level": 1},
		{"name": "农业", "category": Constants.BuildingCategory.AGRICULTURE, "min_city_level": 1},
		{"name": "医疗", "category": Constants.BuildingCategory.HEALTHCARE, "min_city_level": 2},
		{"name": "教育", "category": Constants.BuildingCategory.EDUCATION, "min_city_level": 2},
		{"name": "市政", "category": Constants.BuildingCategory.CIVIC, "min_city_level": 2},
		{"name": "水利", "category": Constants.BuildingCategory.WATER, "min_city_level": 1},
		{"name": "电力", "category": Constants.BuildingCategory.POWER, "min_city_level": 2},
		{"name": "物流", "category": Constants.BuildingCategory.LOGISTICS, "min_city_level": 2},
		{"name": "公园", "category": Constants.BuildingCategory.PARKS, "min_city_level": 1},
		{"name": "特殊", "category": Constants.BuildingCategory.SPECIAL, "min_city_level": 1},
	]


func get_subcategories_for_category(category: int) -> Array:
	match category:
		Constants.BuildingCategory.POWER:
			return ["火力发电", "水力发电", "天然气发电", "风力发电", "太阳能发电", "地热发电", "核能发电", "输配电与储能"]
		Constants.BuildingCategory.WATER:
			return ["取水", "净水", "排污", "污水处理", "独立管线"]
		Constants.BuildingCategory.ROAD:
			return ["小型道路", "中型道路", "大型道路", "快速路", "特殊道路"]
		Constants.BuildingCategory.TRANSPORTATION:
			return ["公共交通", "铁路", "港口", "航空", "综合枢纽"]
		Constants.BuildingCategory.INDUSTRIAL:
			return ["资源采集", "加工制造", "高级制造", "污染控制"]
		Constants.BuildingCategory.AGRICULTURE:
			return ["农场", "畜牧", "渔业", "温室", "农业加工"]
		Constants.BuildingCategory.CIVIC:
			return ["行政", "警察", "消防", "垃圾处理"]
		Constants.BuildingCategory.LOGISTICS:
			return ["仓储", "配送", "货运站", "资源中转"]
		Constants.BuildingCategory.PARKS:
			return ["公园", "广场", "体育", "文化娱乐"]
		_:
			return BuildingDatabase.get_subcategories_for_category(category)


func _add_building_buttons(
	tab: VBoxContainer,
	buildings: Array,
	tab_index: int
) -> Dictionary:
	var result := {}
	for building in buildings:
		var btn := Button.new()
		btn.text = _format_building_button_text(building)
		btn.custom_minimum_size = Vector2(220, 44)
		btn.tooltip_text = _format_building_tooltip(building)
		btn.pressed.connect(_on_building_selected.bind(building))
		_apply_building_button_style(btn, building)
		_apply_recommended_button_style(btn, building)
		tab.add_child(btn)

		if _is_recommended_building(building):
			result = {
				"building": building,
				"tab_index": tab_index,
			}
	return result


func _format_building_button_text(building: BuildingData) -> String:
	var text := building.building_name
	if not _is_building_unlocked(building):
		text = "🔒 %s\n%s" % [building.building_name, _format_unlock_requirement(building)]
	if _is_recommended_building(building):
		return "%s (推荐)" % text
	return text


func _format_building_tooltip(building: BuildingData) -> String:
	var lines := [building.description]
	if building.subcategory != "":
		lines.append("分类：%s" % building.subcategory)
	if not _is_building_unlocked(building):
		lines.append(_format_unlock_requirement(building))
	return "\n".join(lines)


func _apply_building_button_style(button: Button, building: BuildingData) -> void:
	if _is_building_unlocked(building):
		return
	button.modulate = Color(0.72, 0.72, 0.72)
	button.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))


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

	if building.subcategory != "":
		var category_label := Label.new()
		category_label.text = "分类: %s" % building.subcategory
		category_label.add_theme_font_size_override("font_size", 14)
		building_info.add_child(category_label)

	var unlock_text := _format_unlock_requirement(building)
	if unlock_text != "":
		var unlock_label := Label.new()
		unlock_label.text = unlock_text
		unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		unlock_label.add_theme_font_size_override("font_size", 14)
		if not _is_building_unlocked(building):
			unlock_label.modulate = Color(1.0, 0.75, 0.25)
		building_info.add_child(unlock_label)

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
	build_btn.disabled = not _is_building_unlocked(building) or not building.has_build_cost()
	if not _is_building_unlocked(building):
		build_btn.text = "未解锁"
	elif build_btn.disabled:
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


func _is_category_locked(category_info: Dictionary) -> bool:
	return _get_city_level() < int(category_info.get("min_city_level", 1))


func _add_locked_category_hint(tab: VBoxContainer, category_info: Dictionary) -> void:
	var hint := Label.new()
	hint.text = "%s分类将在城市等级%d解锁" % [
		category_info.get("name", "该"),
		int(category_info.get("min_city_level", 1)),
	]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(1.0, 0.75, 0.25)
	tab.add_child(hint)


func _is_building_unlocked(building: BuildingData) -> bool:
	if building.required_city_level > _get_city_level():
		return false
	for tech in building.required_technologies:
		if not _get_researched_techs().has(tech):
			return false
	return true


func _format_unlock_requirement(building: BuildingData) -> String:
	var requirements := []
	if building.required_city_level > _get_city_level():
		requirements.append("城市等级%d" % building.required_city_level)

	for tech in building.required_technologies:
		if not _get_researched_techs().has(tech):
			requirements.append(_get_technology_display_name(tech))

	if requirements.is_empty():
		return ""
	return "需要%s" % " + ".join(requirements)


func _get_technology_display_name(tech_id: String) -> String:
	return TECH_DISPLAY_NAMES.get(tech_id, tech_id)


func _get_city_level() -> int:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("GameManager"):
		var game_manager: Node = Engine.get_main_loop().root.get_node("GameManager")
		return int(game_manager.get("city_level"))
	return 1


func _get_researched_techs() -> Array:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("GameManager"):
		var game_manager: Node = Engine.get_main_loop().root.get_node("GameManager")
		var value = game_manager.get("researched_techs")
		if value is Array:
			return value
	return []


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
