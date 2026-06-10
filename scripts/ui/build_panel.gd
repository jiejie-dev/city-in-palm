extends PanelContainer
## 建造面板 - 建筑选择界面

var category_tabs: UIChromeTabContainer = null
var close_button: Button = null

var selected_building: BuildingData = null
var recommended_building_id := ""
var _current_category_filter := -1
var _active_subcategory_tab := 0
var _slide_rest_offset_top := 0.0
var _slide_rest_offset_bottom := 0.0
var _feedback_formatter := PlayerFeedbackFormatter.new()


const BUILDING_CARD_SCENE := preload("res://resources/ui/components/ui_building_card.tscn")

const TECH_DISPLAY_NAMES := {
	"basic_mining": "基础采矿",
	"deep_mining": "深层采矿",
	"basic_power_grid": "基础电网",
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
	UIPanelStyles.apply_panel_style(self)
	if close_button and not close_button.pressed.is_connected(_on_close):
		close_button.pressed.connect(_on_close)
	if category_tabs and not category_tabs.tab_changed.is_connected(_on_subcategory_tab_changed):
		category_tabs.tab_changed.connect(_on_subcategory_tab_changed)
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.subscribe(GameEvents.CITY_LEVEL_UP, _on_city_level_up)
	EventSystem.subscribe(GameEvents.TECH_RESEARCHED, _on_tech_researched)
	_populate_categories()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.unsubscribe(GameEvents.CITY_LEVEL_UP, _on_city_level_up)
	EventSystem.unsubscribe(GameEvents.TECH_RESEARCHED, _on_tech_researched)


func set_recommended_building_id(building_id: String) -> void:
	if recommended_building_id == building_id:
		return
	recommended_building_id = building_id
	if is_inside_tree():
		_populate_categories(false, _current_category_filter)


func open_category(category: int) -> void:
	_bind_nodes()
	_capture_slide_rest_offsets()
	_reset_slide_state()
	visible = true
	selected_building = null
	_current_category_filter = category
	_active_subcategory_tab = 0
	_populate_categories(recommended_building_id != "", category)
	UIAnimations.slide_up(self)


func close_panel() -> void:
	_reset_slide_state()
	hide()


func _capture_slide_rest_offsets() -> void:
	_slide_rest_offset_top = offset_top
	_slide_rest_offset_bottom = offset_bottom


func _reset_slide_state() -> void:
	UIAnimations.reset_slide(self, _slide_rest_offset_top, _slide_rest_offset_bottom)


## 绑定场景节点，兼容唯一名称引用失效的运行时情况
func _bind_nodes() -> void:
	if not category_tabs:
		category_tabs = get_node_or_null("MarginContainer/VBoxContainer/Content/CategoryTabs") as UIChromeTabContainer
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button


func _on_subcategory_tab_changed(index: int) -> void:
	_active_subcategory_tab = index


## 填充建筑分类
func _populate_categories(select_recommended: bool = true, category_filter: int = -1) -> void:
	_bind_nodes()
	if not category_tabs:
		push_warning("[BuildPanel] CategoryTabs node not found")
		return

	var preserved_tab := _active_subcategory_tab
	category_tabs.clear_tabs()

	if category_filter >= 0:
		_populate_filtered_category(category_filter, select_recommended)
	else:
		_populate_all_categories(select_recommended)

	_restore_active_tab(preserved_tab, select_recommended)


func _populate_all_categories(select_recommended: bool) -> void:
	var recommended_building: BuildingData = null
	var recommended_tab_index := -1
	for cat_info in get_category_definitions():
		var tab_content := _make_tab_scroll()
		var tab_index := category_tabs.add_icon_tab(
			cat_info["name"],
			UIIconRegistry.get_category_icon(cat_info["category"]),
			tab_content
		)

		var category: Constants.BuildingCategory = cat_info["category"]
		if _is_category_locked(cat_info):
			_add_locked_category_hint(tab_content.get_child(0) as VBoxContainer, cat_info)
			continue

		var subcategories := get_subcategories_for_category(category)
		if subcategories.is_empty():
			var recommended := _add_building_buttons(
				tab_content.get_child(0) as VBoxContainer,
				BuildingDatabase.get_buildings_by_category(category),
				tab_index
			)
			if recommended.has("building"):
				recommended_building = recommended["building"]
				recommended_tab_index = recommended["tab_index"]
		else:
			for subcategory in subcategories:
				_add_subcategory_section(tab_content.get_child(0) as VBoxContainer, category, subcategory, tab_index)

	if select_recommended and recommended_building:
		_select_recommended_building(recommended_building, recommended_tab_index)


func _populate_filtered_category(category: int, select_recommended: bool = false) -> void:
	var recommended_building: BuildingData = null
	var recommended_tab_index := -1
	var subcategories := get_subcategories_for_category(category)
	if subcategories.is_empty():
		var tab_content := _make_tab_scroll()
		var tab_index := category_tabs.add_icon_tab(
			"全部",
			UIIconRegistry.get_category_icon(category),
			tab_content
		)
		var recommended := _add_building_buttons(
			tab_content.get_child(0) as VBoxContainer,
			BuildingDatabase.get_buildings_by_category(category),
			tab_index
		)
		if recommended.has("building"):
			recommended_building = recommended["building"]
			recommended_tab_index = recommended["tab_index"]
		if select_recommended and recommended_building:
			_select_recommended_building(recommended_building, recommended_tab_index)
		return

	var added_tab := false
	for subcategory in subcategories:
		var buildings := BuildingDatabase.get_buildings_by_category_and_subcategory(category, subcategory)
		if buildings.is_empty():
			continue
		var recommended := _add_category_building_tab(subcategory, buildings, category)
		if recommended.has("building"):
			recommended_building = recommended["building"]
			recommended_tab_index = recommended["tab_index"]
		added_tab = true

	if not added_tab:
		var tab_content := _make_tab_scroll()
		var tab_index := category_tabs.add_icon_tab(
			"全部",
			UIIconRegistry.get_category_icon(category),
			tab_content
		)
		var recommended := _add_building_buttons(
			tab_content.get_child(0) as VBoxContainer,
			BuildingDatabase.get_buildings_by_category(category),
			tab_index
		)
		if recommended.has("building"):
			recommended_building = recommended["building"]
			recommended_tab_index = recommended["tab_index"]

	if select_recommended and recommended_building:
		_select_recommended_building(recommended_building, recommended_tab_index)


func _add_category_building_tab(
	tab_name: String,
	buildings: Array,
	category: int = -1
) -> Dictionary:
	if not category_tabs:
		return {}
	var tab_content := _make_tab_scroll()
	var icon := UIIconRegistry.get_subcategory_icon(tab_name)
	if icon == null and category >= 0:
		icon = UIIconRegistry.get_category_icon(category)
	var tab_index := category_tabs.add_icon_tab(tab_name, icon, tab_content)
	return _add_building_buttons(tab_content.get_child(0) as VBoxContainer, buildings, tab_index)


func _make_tab_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	return scroll


func _add_subcategory_section(
	tab: VBoxContainer,
	category: int,
	subcategory: String,
	tab_index: int
) -> Dictionary:
	var heading := Label.new()
	heading.text = subcategory
	heading.add_theme_font_size_override("font_size", 14)
	heading.modulate = Color(0.75, 0.78, 0.85)
	tab.add_child(heading)
	return _add_building_buttons(
		tab,
		BuildingDatabase.get_buildings_by_category_and_subcategory(category, subcategory),
		tab_index
	)


func _restore_active_tab(preserved_tab: int, select_recommended: bool) -> void:
	if not category_tabs or category_tabs.get_tab_count() == 0:
		return
	if select_recommended:
		return
	var restored := clampi(preserved_tab, 0, category_tabs.get_tab_count() - 1)
	category_tabs.current_tab = restored
	_active_subcategory_tab = restored


func _select_category_tab(category: int) -> void:
	_bind_nodes()
	if not category_tabs:
		return
	var definitions := get_category_definitions()
	for i in range(definitions.size()):
		if int(definitions[i].get("category", -1)) == category:
			category_tabs.current_tab = i
			_active_subcategory_tab = i
			return


func get_category_definitions() -> Array:
	return [
		{"name": "道路", "category": Constants.BuildingCategory.ROAD, "min_city_level": 1},
		{"name": "交通", "category": Constants.BuildingCategory.TRANSPORTATION, "min_city_level": 5},
		{"name": "住宅", "category": Constants.BuildingCategory.RESIDENTIAL, "min_city_level": 1},
		{"name": "商业", "category": Constants.BuildingCategory.COMMERCIAL, "min_city_level": 1},
		{"name": "工业", "category": Constants.BuildingCategory.INDUSTRIAL, "min_city_level": 1},
		{"name": "农业", "category": Constants.BuildingCategory.AGRICULTURE, "min_city_level": 1},
		{"name": "医疗", "category": Constants.BuildingCategory.HEALTHCARE, "min_city_level": 3},
		{"name": "教育", "category": Constants.BuildingCategory.EDUCATION, "min_city_level": 3},
		{"name": "市政", "category": Constants.BuildingCategory.CIVIC, "min_city_level": 3},
		{"name": "水利", "category": Constants.BuildingCategory.WATER, "min_city_level": 1},
		{"name": "电力", "category": Constants.BuildingCategory.POWER, "min_city_level": 3},
		{"name": "物流", "category": Constants.BuildingCategory.LOGISTICS, "min_city_level": 3},
		{"name": "公园", "category": Constants.BuildingCategory.PARKS, "min_city_level": 1},
		{"name": "特殊", "category": Constants.BuildingCategory.SPECIAL, "min_city_level": 1},
	]


func get_subcategories_for_category(category: int) -> Array:
	match category:
		Constants.BuildingCategory.RESIDENTIAL:
			return ["低密住宅", "中密住宅", "高密住宅", "高级住宅"]
		Constants.BuildingCategory.COMMERCIAL:
			return ["零售", "市场", "商场", "交易中心"]
		Constants.BuildingCategory.HEALTHCARE:
			return ["诊所", "医院", "急救中心", "公共卫生"]
		Constants.BuildingCategory.EDUCATION:
			return ["小学", "中学", "大学", "研究所"]
		Constants.BuildingCategory.POWER:
			return ["火力发电", "水力发电", "天然气发电", "风力发电", "太阳能发电", "地热发电", "核能发电", "输配电与储能"]
		Constants.BuildingCategory.WATER:
			return ["取水", "净水", "排污", "污水处理", "独立管线"]
		Constants.BuildingCategory.ROAD:
			return ["小型道路", "中型道路", "大型道路", "快速路", "特殊道路"]
		Constants.BuildingCategory.TRANSPORTATION:
			return ["公交", "客运铁路", "货运铁路", "港口", "机场", "枢纽"]
		Constants.BuildingCategory.INDUSTRIAL:
			return ["资源采集", "加工制造", "高级制造", "污染控制"]
		Constants.BuildingCategory.AGRICULTURE:
			return ["农场", "畜牧", "渔业", "温室", "农业加工"]
		Constants.BuildingCategory.CIVIC:
			return ["行政", "警察", "消防", "垃圾处理", "行政服务"]
		Constants.BuildingCategory.LOGISTICS:
			return ["仓库", "物流中心", "货运站", "配送中心"]
		Constants.BuildingCategory.PARKS:
			return ["公园", "体育馆", "广场", "文化设施"]
		Constants.BuildingCategory.SPECIAL:
			return ["地标", "纪念建筑", "剧情建筑"]
		_:
			return BuildingDatabase.get_subcategories_for_category(category)


func _add_building_buttons(
	tab: VBoxContainer,
	buildings: Array,
	tab_index: int
) -> Dictionary:
	var result := {}
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	tab.add_child(grid)
	for building in buildings:
		var card: UIBuildingCard = BUILDING_CARD_SCENE.instantiate()
		card.setup_from_building_data(
			building,
			_is_building_unlocked(building),
			_is_recommended_building(building)
		)
		var tooltip := _format_building_detail_tooltip(building)
		if _is_recommended_building(building):
			tooltip = "%s\n当前目标推荐建造" % tooltip
		card.set_detail_tooltip(tooltip)
		card.mouse_entered.connect(_on_building_hovered.bind(building))
		card.card_pressed.connect(_on_building_build_requested.bind(building))
		grid.add_child(card)

		if _is_recommended_building(building):
			result = {
				"building": building,
				"tab_index": tab_index,
			}
	return result


func _refresh_building_card_details() -> void:
	_bind_nodes()
	if not category_tabs:
		return
	_walk_building_cards(category_tabs, _refresh_building_card)


func _refresh_building_card(card: UIBuildingCard) -> void:
	var building := BuildingDatabase.get_building_config(card.get_building_id())
	if building == null:
		return
	var unlocked := _is_building_unlocked(building)
	var recommended := _is_recommended_building(building)
	card.setup_from_building_data(building, unlocked, recommended)
	var tooltip := _format_building_detail_tooltip(building)
	if recommended:
		tooltip = "%s\n当前目标推荐建造" % tooltip
	card.set_detail_tooltip(tooltip)


func _walk_building_cards(node: Node, callback: Callable) -> void:
	if node is UIBuildingCard:
		callback.call(node)
		return
	for child in node.get_children():
		_walk_building_cards(child, callback)


func _format_building_button_text(building: BuildingData) -> String:
	var text := building.building_name
	if not _is_building_unlocked(building):
		text = "🔒 %s\n%s" % [building.building_name, _format_unlock_requirement(building)]
	if _is_recommended_building(building):
		return "%s (推荐)" % text
	return text


func _format_building_detail_tooltip(building: BuildingData) -> String:
	var lines := [building.building_name]
	if building.description != "":
		lines.append(building.description)
	if building.subcategory != "":
		lines.append("分类：%s" % building.subcategory)
	if not _is_building_unlocked(building):
		lines.append(_format_unlock_requirement(building))
	lines.append("")
	lines.append("建造成本:")
	var resource_names := _get_resource_names(building.build_cost)
	if building.build_cost.is_empty():
		lines.append("无")
	else:
		for cost in building.build_cost:
			var resource_id: String = cost.get("resource_id", "")
			var amount: int = cost.get("amount", 0)
			var current: int = ResourceManager.get_resource_amount(resource_id)
			lines.append(_feedback_formatter.format_build_cost_line(
				resource_id,
				amount,
				current,
				resource_names
			))
	var missing_cost_text := _feedback_formatter.format_missing_cost(
		building.build_cost,
		_get_current_amounts(building.build_cost),
		resource_names
	)
	if missing_cost_text != "":
		lines.append(missing_cost_text)
	lines.append("建造时间: %.1f秒" % building.build_time)
	if _can_request_build(building):
		lines.append("点击建筑按钮直接开始建造")
	else:
		lines.append("暂不可建造：查看解锁条件或资源缺口")
	return "\n".join(lines)


func _select_recommended_building(building: BuildingData, tab_index: int) -> void:
	if category_tabs and tab_index >= 0:
		category_tabs.current_tab = tab_index
		_active_subcategory_tab = tab_index
	selected_building = building


func _is_recommended_building(building: BuildingData) -> bool:
	return building != null and recommended_building_id != "" and building.id == recommended_building_id


## 选择建筑
func _on_building_selected(building: BuildingData) -> void:
	selected_building = building


func _on_building_hovered(building: BuildingData) -> void:
	selected_building = building


func _on_building_build_requested(building: BuildingData) -> void:
	selected_building = building
	if not _can_request_build(building):
		return
	_on_build_pressed()


func _can_request_build(building: BuildingData) -> bool:
	return _is_building_unlocked(building) and building.has_build_cost()


## 资源变化时刷新建筑卡片详情，避免重建导致悬停态丢失
func _on_resource_changed(_data = null) -> void:
	if visible:
		_refresh_building_card_details()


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
	return BuildingDatabase.is_building_unlocked(
		building,
		_get_city_level(),
		_get_researched_techs()
	)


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
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("ResearchManager"):
		return ResearchManager.researched_techs.duplicate()
	return []


func _on_city_level_up(_data = null) -> void:
	if visible:
		_populate_categories(false, _current_category_filter)


func _on_tech_researched(_data = null) -> void:
	if visible:
		_populate_categories(false, _current_category_filter)


## 点击建造
func _on_build_pressed() -> void:
	if selected_building:
		# 开始放置建筑
		var placer := get_node_or_null("../BuildingPlacer") as BuildingPlacer
		if placer:
			placer.start_placement(selected_building.id)
		close_panel()
		_clear_hud_category_tool_selection()


func _clear_hud_category_tool_selection() -> void:
	var hud := get_node_or_null("../HUD")
	if hud and hud.has_method("clear_category_tool_selection"):
		hud.call("clear_category_tool_selection")


## 关闭面板
func _on_close() -> void:
	close_panel()
