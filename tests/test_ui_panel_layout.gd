@tool
extends McpTestSuite

const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const CATEGORY_TOOLS_PATH := "BottomBar/ToolbarGlass/MarginContainer/ToolbarRow/CategoryToolsHBox"
const BUILDING_INFO_SCENE_PATH := "res://scenes/ui/building_info_panel.tscn"
const BUILD_PANEL_SCRIPT_PATH := "res://scripts/ui/build_panel.gd"
const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu.tscn"
const SAVE_SLOTS_SCENE_PATH := "res://scenes/ui/save_slots_panel.tscn"
const SETTINGS_PANEL_SCENE_PATH := "res://scenes/ui/settings_panel.tscn"
const GAME_SCENE_PATH := "res://scenes/game_scene.tscn"
const SYSTEM_MENU_SCENE_PATH := "res://scenes/ui/system_menu_panel.tscn"


func suite_name() -> String:
	return "ui_panel_layout"


func test_side_panels_use_opposite_edges_without_overlap() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var building_info := building_info_scene.instantiate() as Control
	var objectives := hud.get_node("ObjectivesPanel") as Control
	var notification_panel := hud.get_node("NotificationPanel") as Control

	assert_true(_is_left_docked(building_info), "建筑详情面板应 dock 在屏幕左侧")
	assert_true(_is_right_docked(objectives), "新手目标面板应 dock 在屏幕右侧")
	assert_true(
		building_info.offset_right <= abs(objectives.offset_left),
		"左右侧面板宽度不应在默认布局下相遇"
	)
	assert_true(
		_is_above(objectives, notification_panel, 48.0),
		"通知面板应在新手目标面板下方，避免右侧信息互相遮挡"
	)

	hud.free()
	building_info.free()


func test_building_info_panel_exposes_management_controls() -> void:
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var building_info := building_info_scene.instantiate() as Control
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/building_info_panel.gd")

	assert_true(building_info.get_node_or_null("%ManagementSummaryLabel") != null, "建筑信息面板需要管理摘要标签")
	assert_true(building_info.get_node_or_null("%ConstructionRemainingLabel") != null, "建筑信息面板需要显示建造剩余时间")
	assert_true(panel_script.contains("func clear_selection"), "建筑信息面板应提供清除选中入口")

	assert_true(panel_script.contains("UIConfirmDialog.create"), "建筑拆除确认模态应挂载到 HUD")
	assert_true(panel_script.contains("_setup_demolish_confirm_modal"), "建筑拆除确认模态应独立挂载到 HUD")
	assert_false(building_info.get_node_or_null("DemolishConfirmModal") != null, "确认模态不应嵌套在建筑详情面板内")
	assert_true(panel_script.contains("apply_panel_action_button"), "建筑详情操作按钮应使用统一悬停高亮样式")
	assert_true(panel_script.contains("_format_management_summary"), "建筑信息面板应集中格式化状态/产能摘要")
	assert_true(
		panel_script.contains("BuildingStatusTooltipText.format_construction_remaining_time"),
		"建筑信息面板应复用统一格式化器显示建造剩余时间"
	)
	assert_true(panel_script.contains("_confirm_demolish"), "确认后才应执行拆除")

	building_info.free()


func test_building_info_panel_keeps_fixed_width_and_wraps_text() -> void:
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var building_info := building_info_scene.instantiate() as Control
	var expected_width := 320.0
	var wrapping_labels := [
		"%NameLabel",
		"%LevelLabel",
		"%ManagementSummaryLabel",
		"%ConstructionRemainingLabel",
		"%ProductionLabel",
	]
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/building_info_panel.gd")

	assert_eq(building_info.offset_right - building_info.offset_left, expected_width, "建筑详情面板宽度应固定为 320px")
	assert_eq(building_info.custom_minimum_size.x, expected_width, "建筑详情面板最小宽度应与固定宽度一致")
	assert_true(panel_script.contains("_show_after_layout_fit"), "选中建筑后应先布局再显示，避免高度闪烁")
	assert_true(panel_script.contains("_finalize_show_after_layout_fit"), "首次展示前应完成二次布局，避免撑满后再收缩")
	assert_true(panel_script.contains("_reveal_panel_after_layout"), "布局完成后再恢复可见，避免首次字体测量撑满屏幕")
	assert_true(panel_script.contains("_set_panel_presentation_visible"), "展示前应暂时忽略鼠标并隐藏绘制")
	assert_true(panel_script.contains("_apply_content_layout_width"), "建筑详情面板应固定内容区宽度以正确换行")
	assert_true(panel_script.contains("_fit_panel_height_to_contents"), "建筑详情面板只应按内容调整高度，不应改变宽度")
	assert_true(panel_script.contains("_get_max_panel_height"), "建筑详情面板高度应受底部栏限制")
	assert_true(panel_script.contains("ContentScroll"), "内容超出时应通过滚动容器承载")
	assert_false(panel_script.contains("offset_left ="), "建筑详情脚本不应动态修改左边距导致宽度变化")
	assert_false(panel_script.contains("offset_right ="), "建筑详情脚本不应动态修改右边距导致宽度变化")
	for label_path in wrapping_labels:
		var label := building_info.get_node_or_null(label_path) as Label
		assert_true(label != null, "建筑详情面板缺少动态文本标签：%s" % label_path)
		if label:
			assert_true(label.autowrap_mode != TextServer.AUTOWRAP_OFF, "%s 应自动换行，避免撑宽面板" % label_path)

	building_info.free()


func test_hud_exposes_system_menu_without_duplicate_save_button() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_button := hud.get_node_or_null("BottomBar/SaveButton") as Button
	var menu_button := hud.get_node_or_null("%MenuButton") as Button

	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(save_button == null, "底部工具栏不应重复显示保存按钮，保存入口应放在系统菜单中")
	assert_true(hud_script.contains("func save_current_game"), "HUD 需要可测试的保存入口")
	assert_true(menu_button != null, "HUD 底部应提供系统菜单按钮")

	hud.free()


func test_hud_uses_skylines_style_main_layout() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var build_panel_scene: PackedScene = load("res://scenes/ui/build_panel.tscn")
	var hud := hud_scene.instantiate()
	var build_panel := build_panel_scene.instantiate() as Control
	var top_bar := hud.get_node_or_null("TopBar") as Control
	var bottom_bar := hud.get_node_or_null("BottomBar") as Control
	var expected_tools := {
		"RoadToolButton": "道路",
		"TransportationToolButton": "交通",
		"ResidentialToolButton": "住宅",
		"CommercialToolButton": "商业",
		"IndustrialToolButton": "工业",
		"AgricultureToolButton": "农业",
		"HealthcareToolButton": "医疗",
		"EducationToolButton": "教育",
		"CivicToolButton": "市政",
		"WaterToolButton": "水利",
		"PowerToolButton": "电力",
		"LogisticsToolButton": "物流",
		"ParksToolButton": "公园",
		"SpecialToolButton": "特殊",
	}

	assert_true(top_bar != null, "HUD 需要顶部城市经营指标栏")
	assert_true(hud.get_node_or_null("TopBar/MarginContainer/HBoxContainer/CityStatusPill") != null, "顶部栏左侧需要城市名/预算胶囊区")
	assert_true(hud.get_node_or_null("TopBar/MarginContainer/HBoxContainer/CityMetricsPill") != null, "顶部栏中间需要人口/资源/服务概览区")
	assert_true(hud.get_node_or_null("TopBar/MarginContainer/HBoxContainer/TimeControlPill") != null, "顶部栏右侧需要时间与速度控制区")
	assert_true(bottom_bar != null, "HUD 底部需要常驻工具带")
	assert_true(hud.get_node_or_null("BottomBar/ToolbarGlass") != null, "底部工具带应使用统一毛玻璃背景容器")
	var glass_bar_script := FileAccess.get_file_as_string("res://scripts/ui/ui_glass_bar.gd")
	assert_true(glass_bar_script.contains("BlurBackground"), "底栏应使用全宽模糊背景")
	assert_false(glass_bar_script.contains("GlassOverlay"), "底栏不应再叠加深色圆角 GlassOverlay")
	assert_eq(bottom_bar.offset_left, 0.0, "底栏背景应横向铺满屏幕")
	assert_eq(bottom_bar.offset_right, 0.0, "底栏背景应横向铺满屏幕")
	for button_name in expected_tools.keys():
		var button := hud.get_node_or_null("%s/%s" % [CATEGORY_TOOLS_PATH, button_name]) as Button
		assert_true(button != null, "底部工具带需要%s入口" % expected_tools[button_name])
		if button:
			var label_text := button.text
			if button.get("caption_text") != null and str(button.get("caption_text")) != "":
				label_text = str(button.get("caption_text"))
			elif button.tooltip_text != "":
				label_text = button.tooltip_text
			assert_true(label_text.contains(expected_tools[button_name]), "%s入口文案应清晰" % expected_tools[button_name])
	assert_true(hud.get_node_or_null("BottomBar/ZoneToolButton") == null, "当前系统没有独立分区玩法，不应显示含义不清的分区按钮")
	assert_true(hud.get_node_or_null("BottomBar/SaveButton") == null, "保存入口应仅保留在系统菜单中")

	assert_eq(build_panel.anchor_top, 1.0, "建造面板应从底部展开，而不是居中弹窗")
	assert_eq(build_panel.anchor_bottom, 1.0, "建造面板应贴近底部工具带")
	assert_true(build_panel.offset_top < -250.0, "建造面板需要有足够高度展示二级工具与建筑卡片")
	assert_true(build_panel.offset_bottom <= -80.0, "建造面板底部应避开常驻工具带")

	hud.free()
	build_panel.free()


func test_hud_removes_left_bottom_production_panel() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud.get_node_or_null("ProductionPanel") == null, "左下角不应再显示独立生产面板")
	assert_true(hud.get_node_or_null("ProductionPanel/MarginContainer/VBoxContainer/ProductionList") == null, "HUD 不应再维护全局生产列表")
	assert_false(hud_script.contains("production_list"), "HUD 脚本不应再绑定生产列表节点")
	assert_false(hud_script.contains("func _update_production_display"), "生产状态应合并到右侧建筑详情，不应再由 HUD 刷新左下角面板")

	hud.free()


func test_build_panel_can_open_specific_category_from_toolbar() -> void:
	var build_panel_scene: PackedScene = load("res://scenes/ui/build_panel.tscn")
	var build_panel := build_panel_scene.instantiate() as Control
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var category_tabs := build_panel.get_node_or_null("%CategoryTabs") as UIChromeTabContainer

	assert_true(panel_script != null, "建造面板脚本必须能重新加载")
	if panel_script:
		build_panel.set_script(panel_script)
	assert_true(build_panel.has_method("open_category"), "建造面板需要按底部工具栏分类打开")
	assert_true(category_tabs != null, "建造面板需要可切换的分类标签")
	if not build_panel.has_method("open_category") or category_tabs == null:
		build_panel.free()
		return

	build_panel.call("open_category", Constants.BuildingCategory.WATER)

	assert_true(build_panel.visible, "点击水利工具后应显示建造面板")
	assert_true(category_tabs.get_tab_count() > 1, "有子分类的工具面板应把子分类显示为标签页")
	assert_eq(category_tabs.get_tab_title(0), "取水", "水利工具打开后第一个标签应是子分类而不是水利大类")
	assert_false(_tab_titles_include(category_tabs, "水利"), "工具面板不应再显示当前大分类标签")

	build_panel.free()


func test_build_panel_reopens_at_correct_position_after_esc_close() -> void:
	var build_panel_scene: PackedScene = load("res://scenes/ui/build_panel.tscn")
	var build_panel := build_panel_scene.instantiate() as Control
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)

	assert_true(panel_script != null, "建造面板脚本必须能重新加载")
	if panel_script:
		build_panel.set_script(panel_script)
	assert_true(build_panel.has_method("open_category"), "建造面板需要按底部工具栏分类打开")
	assert_true(build_panel.has_method("close_panel"), "建造面板需要统一关闭入口以重置动画状态")
	if not build_panel.has_method("open_category") or not build_panel.has_method("close_panel"):
		build_panel.free()
		return

	var rest_offset_top := build_panel.offset_top
	var rest_offset_bottom := build_panel.offset_bottom

	build_panel.call("open_category", Constants.BuildingCategory.RESIDENTIAL)
	build_panel.call("close_panel")

	assert_false(build_panel.visible, "ESC 关闭后建造面板应隐藏")
	assert_eq(build_panel.offset_top, rest_offset_top, "关闭后应恢复建造面板顶部偏移")
	assert_eq(build_panel.offset_bottom, rest_offset_bottom, "关闭后应恢复建造面板底部偏移")
	assert_eq(build_panel.modulate.a, 1.0, "关闭后应恢复建造面板不透明度")

	build_panel.call("open_category", Constants.BuildingCategory.RESIDENTIAL)

	assert_true(build_panel.visible, "再次点击分类按钮后建造面板应重新显示")
	assert_eq(build_panel.offset_top, rest_offset_top + 24.0, "再次打开时建造面板应从正确起始位置开始上滑动画")
	assert_eq(build_panel.offset_bottom, rest_offset_bottom + 24.0, "再次打开时建造面板底部偏移应与顶部同步")

	build_panel.free()


func test_locked_toolbar_categories_show_buildings_instead_of_category_lock_hint() -> void:
	var build_panel_scene: PackedScene = load("res://scenes/ui/build_panel.tscn")
	var build_panel := build_panel_scene.instantiate() as Control
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var category_tabs := build_panel.get_node_or_null("%CategoryTabs") as UIChromeTabContainer

	assert_true(panel_script != null, "建造面板脚本必须能重新加载")
	if panel_script:
		build_panel.set_script(panel_script)
	assert_true(build_panel.has_method("open_category"), "建造面板需要按底部工具栏分类打开")
	assert_true(category_tabs != null, "建造面板需要可切换的分类标签")
	if not build_panel.has_method("open_category") or category_tabs == null:
		build_panel.free()
		return

	build_panel.call("open_category", Constants.BuildingCategory.LOGISTICS)

	assert_false(_node_tree_text_contains(category_tabs, "物流分类将在城市等级2解锁"), "工具面板不应使用大分类锁定提示替代建筑列表")
	assert_true(_node_tree_has_button(category_tabs), "未达城市等级的工具分类也应展示可预览的建筑/设施按钮")

	build_panel.free()


func test_build_panel_preserves_subcategory_tab_on_refresh() -> void:
	var panel_script := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)

	assert_true(panel_script.contains("_active_subcategory_tab"), "建造面板需要记录当前子分类标签索引")
	assert_true(panel_script.contains("func _on_subcategory_tab_changed"), "建造面板需要监听用户切换标签")
	assert_true(panel_script.contains("func _restore_active_tab"), "刷新面板内容后应恢复用户选中的标签")
	assert_true(panel_script.contains("_on_resource_changed"), "资源变化会触发面板刷新")
	assert_true(
		panel_script.contains("_refresh_building_card_details"),
		"资源刷新应就地更新卡片详情，避免重建导致悬停态丢失"
	)


func test_build_panel_uses_square_grid_building_buttons() -> void:
	var panel_script := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)

	assert_true(panel_script.contains("GridContainer.new()"), "建筑项目应放在网格容器中展示")
	assert_true(panel_script.contains("grid.columns"), "建筑项目网格需要设置列数")
	assert_true(panel_script.contains("BUILDING_CARD_SCENE"), "建筑项目应使用 BuildingCard 组件")
	assert_true(panel_script.contains("UIBuildingCard"), "建筑卡片应使用 UIBuildingCard 类型")
	assert_false(panel_script.contains("Vector2(220, 44)"), "建筑项目不应再使用横向填满的长条按钮")


func test_build_panel_building_buttons_hover_preview_and_click_build() -> void:
	var panel_script := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)

	assert_true(panel_script.contains("set_detail_tooltip"), "鼠标悬停建筑按钮时应通过浮层显示详情和资源消耗")
	assert_true(panel_script.contains("_format_building_detail_tooltip(building)"), "建造面板需要集中生成悬停浮层详情")
	assert_true(panel_script.contains("mouse_entered.connect(_on_building_hovered.bind(building))"), "鼠标悬停建筑按钮时应记录当前预览建筑")
	assert_true(panel_script.contains("card_pressed.connect(_on_building_build_requested.bind(building))"), "点击建筑卡片应直接开始建造")
	assert_true(panel_script.contains("clear_category_tool_selection"), "选择建筑开始放置后应清除底栏分类按钮选中状态")
	assert_true(panel_script.contains("func _on_building_hovered"), "建造面板需要悬停预览入口")
	assert_true(panel_script.contains("func _on_building_build_requested"), "建造面板需要点击即建造入口")
	assert_false(panel_script.contains("build_btn.pressed.connect(_on_build_pressed)"), "右侧详情不应再要求二次点击建造按钮")
	assert_false(panel_script.contains("_show_building_info"), "建筑详情不应再填充右侧详情栏")


func test_build_panel_uses_hover_tooltip_without_right_detail_column() -> void:
	var build_panel_scene: PackedScene = load("res://scenes/ui/build_panel.tscn")
	var build_panel := build_panel_scene.instantiate() as Control
	var panel_script := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)

	assert_true(build_panel.get_node_or_null("%CategoryTabs") != null, "建造面板仍需要建筑分类标签")
	assert_true(build_panel.get_node_or_null("%BuildingInfo") == null, "建造面板不应再保留右侧建筑详情栏")
	assert_true(panel_script.contains("func _format_building_detail_tooltip"), "建造面板需要集中生成悬停浮层详情")
	assert_true(panel_script.contains("建造成本:"), "悬停浮层应包含建造成本")
	assert_true(panel_script.contains("建造时间:"), "悬停浮层应包含建造时间")
	assert_false(panel_script.contains("Content/BuildingInfo"), "脚本不应再绑定右侧详情节点")

	build_panel.free()


func test_hud_tool_buttons_open_mapped_build_categories() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("RoadToolButton"), "HUD 应绑定道路工具按钮")
	assert_true(hud_script.contains("TransportationToolButton"), "HUD 应绑定交通工具按钮")
	assert_true(hud_script.contains("ResidentialToolButton"), "HUD 应绑定住宅工具按钮")
	assert_true(hud_script.contains("CommercialToolButton"), "HUD 应绑定商业工具按钮")
	assert_true(hud_script.contains("IndustrialToolButton"), "HUD 应绑定工业工具按钮")
	assert_true(hud_script.contains("AgricultureToolButton"), "HUD 应绑定农业工具按钮")
	assert_true(hud_script.contains("HealthcareToolButton"), "HUD 应绑定医疗工具按钮")
	assert_true(hud_script.contains("EducationToolButton"), "HUD 应绑定教育工具按钮")
	assert_true(hud_script.contains("CivicToolButton"), "HUD 应绑定市政工具按钮")
	assert_true(hud_script.contains("PowerToolButton"), "HUD 应绑定电力工具按钮")
	assert_true(hud_script.contains("WaterToolButton"), "HUD 应绑定水利工具按钮")
	assert_true(hud_script.contains("LogisticsToolButton"), "HUD 应绑定物流工具按钮")
	assert_true(hud_script.contains("ParksToolButton"), "HUD 应绑定公园工具按钮")
	assert_true(hud_script.contains("SpecialToolButton"), "HUD 应绑定特殊工具按钮")
	assert_true(hud_script.contains("CategoryToolsHBox"), "HUD 分类工具应放在底部工具行中")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.ROAD)"), "道路按钮应打开道路分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.TRANSPORTATION)"), "交通按钮应打开交通分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.RESIDENTIAL)"), "住宅按钮应打开住宅分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.COMMERCIAL)"), "商业按钮应打开商业分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.INDUSTRIAL)"), "工业按钮应打开工业分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.AGRICULTURE)"), "农业按钮应打开农业分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.HEALTHCARE)"), "医疗按钮应打开医疗分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.EDUCATION)"), "教育按钮应打开教育分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.CIVIC)"), "市政按钮应打开市政分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.POWER)"), "电力按钮应打开电力分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.WATER)"), "水利按钮应打开水利分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.LOGISTICS)"), "物流按钮应打开物流分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.PARKS)"), "公园按钮应打开公园分类")
	assert_true(hud_script.contains("_on_category_tool_pressed.bind(Constants.BuildingCategory.SPECIAL)"), "特殊按钮应打开特殊分类")
	assert_true(hud_script.contains("open_category"), "HUD 应调用建造面板的分类打开入口")
	assert_true(hud_script.contains("_should_toggle_off_build_panel"), "HUD 应支持再次点击已选分类时关闭建造面板")
	assert_true(hud_script.contains("_close_build_panel"), "HUD 应统一关闭建造面板并清除分类选中")
	assert_true(hud_script.contains("clear_category_tool_selection()"), "HUD 关闭建造面板时应清除底栏分类选中")
	assert_true(hud_script.contains("_clear_building_selection()"), "HUD 打开建造分类前应清除建筑选中")
	assert_true(hud_script.contains("clear_building_selection"), "HUD 应通过游戏场景清除建筑详情面板")
	assert_false(hud_script.contains("build_panel.visible = should_show"), "HUD 不应继续打开包含全部分类的旧建造面板")
	assert_false(hud_script.contains("BottomBar/ZoneToolButton"), "HUD 不应绑定含义不清的分区按钮")
	assert_false(hud_script.contains("BottomBar/SaveButton"), "HUD 底部不应绑定重复的保存按钮")


func test_hud_resource_bar_includes_all_v01_resources() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var expected_resource_ids := [
		ResourceData.Ids.GOLD,
		ResourceData.Ids.WOOD,
		ResourceData.Ids.STONE,
		ResourceData.Ids.IRON_ORE,
		ResourceData.Ids.FOOD,
		ResourceData.Ids.WATER,
		ResourceData.Ids.ENERGY,
		ResourceData.Ids.COAL,
	]

	assert_true(
		hud_script.contains("ResourceData.Ids.HUD_BASIC_RESOURCE_IDS"),
		"资源栏应使用统一的基础资源列表"
	)
	assert_true(hud_script.contains("_get_resource_display_name"), "资源栏应从配置读取显示名")
	for resource_id in expected_resource_ids:
		assert_true(
			ResourceData.Ids.HUD_BASIC_RESOURCE_IDS.has(resource_id),
			"HUD 基础资源列表需要包含：%s" % resource_id
		)


func test_hud_save_button_opens_slots_with_autosave_fallback() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("open_for_save"), "HUD 保存按钮应打开存档槽面板")
	assert_true(hud_script.contains('SaveSystem.save_game("autosave")'), "面板缺失时应保留 autosave 兜底")


func test_hud_exposes_tutorial_state_for_save_system() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("func get_tutorial_save_data()"), "HUD 需要向 SaveSystem 暴露新手目标存档数据")
	assert_true(hud_script.contains("GameEvents.GAME_SAVING"), "HUD 需要在写入存档前同步保存目标")
	assert_true(hud_script.contains("_tutorial_objectives.to_dict()"), "HUD 存档数据应来自新手目标追踪器")


func test_hud_objectives_panel_shows_stage_and_reward_guidance() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud.get_node_or_null("%ObjectiveStageLabel") != null, "新手目标面板需要当前阶段标题")
	assert_true(hud.get_node_or_null("%ObjectiveRewardLabel") != null, "新手目标面板需要奖励提示")
	assert_true(hud.get_node_or_null("%ObjectivesProgressBar") != null, "新手目标面板需要进度条")
	assert_true(hud_script.contains("get_current_stage_title"), "HUD 应显示当前阶段标题")
	assert_true(hud_script.contains("get_current_reward_text"), "HUD 应显示当前目标奖励")
	assert_true(hud_script.contains("reward_text"), "目标完成通知应包含奖励反馈")

	hud.free()


func test_build_panel_accepts_tutorial_recommendation() -> void:
	var panel_script_text := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(panel_script != null, "建造面板脚本必须能成功加载")
	if panel_script == null:
		return
	var panel = panel_script.new()
	var stone_cottage := BuildingData.new()
	var farm := BuildingData.new()

	stone_cottage.id = "stone_cottage"
	stone_cottage.building_name = "石砌小屋"
	farm.id = "farm"
	farm.building_name = "农场"

	assert_true(panel.has_method("set_recommended_building_id"), "建造面板需要接收当前目标推荐建筑")
	assert_true(panel.has_method("_format_building_button_text"), "建造按钮文案需要标记推荐项")
	assert_true(panel_script_text.contains("_select_recommended_building"), "建造面板打开后应自动选中推荐建筑")
	assert_true(hud_script.contains("get_current_target_building_id"), "HUD 打开建造面板时应读取当前目标建筑")
	assert_true(hud_script.contains("set_recommended_building_id"), "HUD 应把推荐建筑传给建造面板")
	if not panel.has_method("set_recommended_building_id") or not panel.has_method("_format_building_button_text"):
		panel.free()
		return

	panel.call("set_recommended_building_id", "stone_cottage")
	assert_true(panel.call("_format_building_button_text", stone_cottage).contains("推荐"), "当前目标建筑按钮应显示推荐标记")
	assert_eq(panel.call("_format_building_button_text", farm), "农场", "非推荐建筑不应被额外标记")

	panel.free()


func test_build_panel_exposes_city_service_categories_and_subcategories() -> void:
	var panel_script_text := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(panel_script != null, "建造面板脚本必须能成功加载")
	assert_true(panel_script_text.contains("func get_category_definitions()"), "建造面板需要暴露一级分类定义，供 UI 与测试共享")
	assert_true(panel_script_text.contains("func get_subcategories_for_category"), "建造面板需要按一级分类提供二级标签")
	assert_true(panel_script_text.contains("func _format_unlock_requirement"), "建造面板需要集中格式化锁定条件")
	assert_true(panel_script_text.contains("Constants.BuildingCategory.ROAD"), "建造面板需要包含道路分类")
	assert_true(panel_script_text.contains("Constants.BuildingCategory.POWER"), "建造面板需要包含电力分类")
	assert_true(panel_script_text.find('"道路"') < panel_script_text.find('"交通"'), "道路分类应排在交通前")
	assert_true(panel_script_text.find('"交通"') < panel_script_text.find('"住宅"'), "交通分类应排在住宅前")
	assert_true(panel_script_text.find('"住宅"') < panel_script_text.find('"商业"'), "住宅分类应排在商业前")
	assert_true(panel_script_text.find('"工业"') < panel_script_text.find('"农业"'), "工业分类应排在农业前")
	assert_true(panel_script_text.find('"市政"') < panel_script_text.find('"水利"'), "市政分类应排在水利前")
	assert_true(panel_script_text.find('"水利"') < panel_script_text.find('"电力"'), "水利分类应排在电力前")
	assert_true(panel_script_text.contains('return ["低密住宅", "中密住宅", "高密住宅", "高级住宅"]'), "住宅分类需要按密度档位拆分二级标签")
	assert_true(panel_script_text.contains('return ["零售", "市场", "商场", "交易中心"]'), "商业分类需要按文档二级标签展示")
	assert_true(panel_script_text.contains('return ["火力发电", "水力发电", "天然气发电", "风力发电", "太阳能发电", "地热发电", "核能发电", "输配电与储能"]'), "电力分类需要按能源类型拆分二级标签")
	assert_true(panel_script_text.contains('"需要%s" % " + ".join(requirements)'), "未解锁建筑应展示城市等级和科技要求")
	assert_true(panel_script_text.contains('"nuclear_engineering": "核能工程"'), "核能工程科技需要中文解锁文案")


func test_hud_notifications_use_toast_component() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("TOAST_SCENE"), "HUD 通知应使用 Toast 组件")
	assert_true(hud_script.contains("MAX_TOASTS"), "HUD 应限制同时显示的通知数量")
	assert_true(ResourceLoader.exists("res://resources/ui/components/ui_toast.tscn"), "Toast 场景应存在")
	assert_false(
		hud_script.contains("PRODUCTION_STATUS_CHANGED"),
		"生产暂停/恢复不应再通过 HUD Toast 或 Banner 提示"
	)


func test_main_menu_shows_autosave_summary() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var save_info_label := main_menu.get_node_or_null("%SaveInfoLabel") as Label
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")

	assert_true(save_info_label != null, "主菜单需要展示自动存档摘要")
	assert_true(main_menu_script.contains("SaveSystem.get_save_info(\"autosave\")"), "主菜单应读取 autosave 摘要")
	assert_true(main_menu_script.contains("SaveSystem.format_save_summary"), "主菜单应使用统一的存档摘要格式")

	main_menu.free()


func test_save_slots_panel_exposes_reusable_slot_controls() -> void:
	assert_true(ResourceLoader.exists(SAVE_SLOTS_SCENE_PATH), "需要可复用的存档槽面板场景")
	if not ResourceLoader.exists(SAVE_SLOTS_SCENE_PATH):
		return

	var panel_scene: PackedScene = ResourceLoader.load(
		SAVE_SLOTS_SCENE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel := panel_scene.instantiate()
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/save_slots_panel.gd")

	assert_true(panel.has_method("open_for_load"), "存档槽面板需要读取模式入口")
	assert_true(panel.has_method("open_for_save"), "存档槽面板需要保存模式入口")
	assert_true(panel_script.contains("func refresh_slot_summaries()"), "保存后需要刷新槽位摘要")
	assert_true(panel.get_node_or_null("%SlotList") != null, "存档槽面板需要槽位列表")
	assert_true(panel.get_node_or_null("%CloseButton") != null, "存档槽面板需要关闭按钮")
	assert_true(panel.get_node_or_null("%DetailLabel") != null, "存档槽面板需要右侧详情区域")
	assert_true(panel.get_node_or_null("%SaveNameEdit") != null, "保存模式需要可编辑存档名称")
	assert_true(panel.get_node_or_null("%ActionButton") != null, "存档槽面板需要保存/读取按钮")
	assert_true(panel.get_node_or_null("%OverwriteConfirmModal") != null, "覆盖已有存档前需要确认")
	assert_true(panel_script.contains("extends UIModalFrame"), "存档槽面板应使用统一模态框样式")

	panel.free()


func test_save_slots_panel_renders_standard_slots() -> void:
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/save_slots_panel.gd")

	assert_true(panel_script.contains('call("get_standard_save_slots")'), "面板应按标准槽列表渲染")
	assert_true(panel_script.contains('row.disabled = _mode == "load" and not has_save'), "读取模式下空槽应不可点击")
	assert_true(panel_script.contains('call("save_exists", _selected_save_id)'), "保存到已有槽前应检查覆盖")
	assert_true(panel_script.contains("_show_overwrite_confirm"), "已有存档覆盖应进入确认流程")
	assert_true(panel_script.contains("_perform_save"), "保存按钮确认后才应写入存档")
	assert_true(panel_script.contains("format_save_detail_lines"), "选中槽位后应展示右侧存档详情")


func test_main_menu_mounts_save_slots_panel_for_loading() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var save_slots_panel := main_menu.get_node_or_null("%SaveSlotsPanel")
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")

	assert_true(save_slots_panel != null, "主菜单需要挂载存档槽面板")
	assert_true(main_menu_script.contains("_on_continue_game"), "继续游戏应直接读取 autosave 并开始")
	assert_true(main_menu_script.contains("_on_load_save"), "载入存档应打开存档槽模态框")
	assert_true(main_menu_script.contains("open_for_load"), "载入存档应打开读取槽界面")
	assert_true(main_menu_script.contains("load_requested"), "主菜单应订阅存档面板的读取请求")
	assert_true(main_menu_script.contains("GameManager.load_game"), "主菜单读取槽位后应进入游戏")
	assert_true(main_menu_script.contains("读取失败"), "读取失败时应给玩家明确提示")
	assert_true(main_menu.get_node_or_null("%ContinueGameButton") != null, "主菜单需要继续游戏按钮")
	assert_true(main_menu.get_node_or_null("%LoadSaveButton") != null, "主菜单需要载入存档按钮")

	main_menu.free()


func test_main_menu_reports_loading_state_before_slot_load() -> void:
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	var loading_index := main_menu_script.find("save_info_label.text = \"读取中")
	var load_index := main_menu_script.find("GameManager.load_game(save_id)")

	assert_true(loading_index >= 0, "主菜单选择存档后应先显示读取中状态")
	assert_true(load_index > loading_index, "主菜单读取存档前应先刷新读取状态文案")


func test_hud_shows_city_summary_and_loaded_feedback() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var city_status_badge := hud.get_node_or_null("%CityStatusBadge")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(city_status_badge != null, "HUD 顶部需要展示城市等级徽章")
	assert_true(hud_script.contains("已载入"), "读档进入游戏后需要给玩家明确提示")
	assert_true(hud_script.contains("_update_city_summary_display"), "HUD 应集中刷新城市状态徽章")

	hud.free()


func test_hud_load_slot_reports_loading_state() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var load_func_index := hud_script.find("func _load_selected_slot")
	var loading_index := hud_script.find("show_notification(\"读取中", load_func_index)
	var load_index := hud_script.find("SaveSystem.load_game(save_id)", load_func_index)

	assert_true(load_func_index >= 0, "HUD 需要集中处理读取槽位")
	assert_true(loading_index > load_func_index, "HUD 读档时应先显示读取中通知")
	assert_true(load_index > loading_index, "HUD 执行读档前应先刷新读取状态通知")


func test_hud_mounts_save_slots_panel_for_saving() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_slots_panel := hud.get_node_or_null("%SaveSlotsPanel")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(save_slots_panel != null, "HUD 需要挂载存档槽面板")
	assert_true(hud_script.contains("open_for_save"), "保存按钮应打开保存槽界面")
	assert_true(hud_script.contains("SaveSystem.save_game"), "HUD 选择槽位后应执行保存")
	assert_true(hud_script.contains("refresh_slot_summaries"), "保存成功后应刷新槽位摘要")

	hud.free()


func test_hud_return_main_menu_requires_confirmation() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var system_menu_scene: PackedScene = load(SYSTEM_MENU_SCENE_PATH)
	var system_menu := system_menu_scene.instantiate()
	var confirm_modal := system_menu.get_node_or_null("%ReturnMainMenuConfirmModal") as UIConfirmModal
	var system_menu_script := FileAccess.get_file_as_string("res://scripts/ui/system_menu_panel.gd")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud.get_node_or_null("%ReturnMainMenuConfirmModal") == null, "确认模态应挂在系统菜单下")
	assert_true(confirm_modal != null, "返回主菜单前需要确认模态")
	assert_true(system_menu_script.contains("_on_return_main_menu_pressed"), "返回主菜单按钮应先打开确认模态")
	assert_true(system_menu_script.contains("return_main_menu_confirm_dialog.confirmed.connect(_on_return_confirmed)"), "确认后才应真正返回主菜单")
	assert_true(system_menu_script.contains("open_confirm"), "确认模态应通过 open_confirm 展示")
	assert_true(system_menu_script.contains("change_scene_to_file(\"res://scenes/main_menu.tscn\")"), "确认后仍应切换到主菜单场景")
	assert_true(hud_script.contains("open_system_menu"), "HUD 应通过系统菜单模态提供返回主菜单入口")

	hud.free()
	system_menu.free()


func test_hud_shows_building_placement_hint() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var placement_hint: Node = hud.get_node_or_null("%PlacementHintLabel")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var events_script := FileAccess.get_file_as_string("res://scripts/utils/game_events.gd")

	assert_true(placement_hint != null, "HUD 需要显示建造放置悬停提示")
	assert_true(events_script.contains("BUILDING_PLACEMENT_FEEDBACK"), "需要建造放置反馈事件")
	assert_true(hud_script.contains("GameEvents.BUILDING_PLACEMENT_FEEDBACK"), "HUD 应订阅建造放置反馈")
	assert_true(hud_script.contains("_on_placement_feedback"), "HUD 应集中更新放置提示")

	hud.free()


func test_hud_shows_building_started_notification() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("GameEvents.BUILDING_PLACED"), "HUD 应订阅建造开始事件")
	assert_true(hud_script.contains("_on_building_placed"), "HUD 应集中处理建造开始通知")
	assert_true(hud_script.contains("format_building_started"), "HUD 建造开始通知应使用统一格式化器")


func test_hud_placement_hint_mentions_recommended_tile() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var placement_hint: Node = hud.get_node_or_null("PlacementHintLabel")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(placement_hint != null, "HUD 需要显示推荐放置地块")
	assert_true(hud_script.contains("recommended_grid_position"), "HUD 放置提示应读取推荐地块字段")
	if placement_hint == null:
		hud.free()
		return

	hud.call("_on_placement_feedback", {
		"is_placing": true,
		"building_name": "石砌小屋",
		"grid_position": Vector2i.ZERO,
		"can_place": false,
		"reason": "将鼠标移到地图上",
		"recommended_grid_position": Vector2i(6, 6),
	})

	assert_true(placement_hint.visible, "放置中应显示 HUD 提示")
	var hint_text: String = placement_hint.get("text")
	assert_true(hint_text.contains("推荐地块"), "HUD 放置提示应包含推荐地块文案")
	assert_true(hint_text.contains("6,6"), "HUD 放置提示应显示推荐地块坐标")

	hud.free()


func test_game_scene_exposes_system_menu_modal() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var system_menu := hud.get_node_or_null("SystemMenuPanel") as Control
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var system_menu_script := FileAccess.get_file_as_string("res://scripts/ui/system_menu_panel.gd")

	assert_true(system_menu != null, "HUD 需要挂载系统菜单模态")
	assert_true(system_menu.has_method("open_modal"), "系统菜单应继承模态框能力")
	assert_true(system_menu.get_node_or_null("Backdrop/BackBufferCopy") != null, "系统菜单遮罩应有 BackBufferCopy")
	assert_true(system_menu.get_node_or_null("%ResumeButton") != null, "系统菜单需要继续游戏按钮")
	assert_true(system_menu.get_node_or_null("%MenuSaveButton") != null, "系统菜单需要保存入口")
	assert_true(system_menu.get_node_or_null("%MenuLoadButton") != null, "系统菜单需要读取入口")
	assert_true(system_menu.get_node_or_null("%ReturnMainMenuButton") != null, "系统菜单需要返回主菜单入口")
	assert_true(system_menu.get_node_or_null("%MenuSettingsButton") != null, "系统菜单需要可用设置入口")
	assert_true(hud_script.contains("_get_system_menu"), "HUD 应通过子节点打开系统菜单")
	assert_true(hud_script.contains("open_save_slots_from_menu"), "HUD 应为系统菜单提供存档入口")
	assert_true(system_menu_script.contains("change_scene_to_file(\"res://scenes/main_menu.tscn\")"), "返回主菜单应切换到主菜单场景")
	assert_true(system_menu_script.contains("open_settings_panel"), "系统菜单设置按钮应打开设置面板")

	hud.free()


func test_settings_panel_exposes_player_controls() -> void:
	assert_true(ResourceLoader.exists(SETTINGS_PANEL_SCENE_PATH), "需要可复用的设置面板场景")
	if not ResourceLoader.exists(SETTINGS_PANEL_SCENE_PATH):
		return

	var panel_scene: PackedScene = ResourceLoader.load(
		SETTINGS_PANEL_SCENE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel := panel_scene.instantiate()
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")

	assert_true(panel_script.contains("func open_settings_panel()"), "设置面板需要打开入口")
	assert_true(panel.get_node_or_null("%MasterVolumeSlider") != null, "设置面板需要音量滑块")
	assert_true(panel.get_node_or_null("%CameraDragSlider") != null, "设置面板需要镜头拖动灵敏度滑块")
	assert_true(panel.get_node_or_null("%CameraZoomSlider") != null, "设置面板需要镜头缩放速度滑块")
	assert_true(panel.get_node_or_null("%AutoSaveToggle") != null, "设置面板需要自动保存开关")
	assert_true(panel.get_node_or_null("%CloseButton") != null, "设置面板需要关闭按钮")

	panel.free()


func test_main_menu_and_hud_mount_settings_panel() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var hud := hud_scene.instantiate()
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(main_menu.get_node_or_null("%SettingsPanel") != null, "主菜单需要挂载设置面板")
	assert_true(hud.get_node_or_null("%SettingsPanel") != null, "HUD 需要挂载设置面板")
	assert_true(main_menu_script.contains("open_settings_panel"), "主菜单设置按钮应打开设置面板")
	assert_true(hud_script.contains("open_settings_panel"), "HUD 设置按钮应打开设置面板")

	main_menu.free()
	hud.free()


func _is_above(upper: Control, lower: Control, gap: float) -> bool:
	return upper.offset_bottom + gap <= lower.offset_top


func _is_left_docked(panel: Control) -> bool:
	return panel.anchor_left <= 0.01 and panel.anchor_right <= 0.01


func _is_right_docked(panel: Control) -> bool:
	return panel.anchor_left >= 0.99 and panel.anchor_right >= 0.99


func _tab_titles_include(tabs: UIChromeTabContainer, title: String) -> bool:
	for i in range(tabs.get_tab_count()):
		if tabs.get_tab_title(i) == title:
			return true
	return false


func _node_tree_text_contains(node: Node, text: String) -> bool:
	if node is Label and (node as Label).text.contains(text):
		return true
	if node is Button and (node as Button).text.contains(text):
		return true
	for child in node.get_children():
		if _node_tree_text_contains(child, text):
			return true
	return false


func _node_tree_has_button(node: Node) -> bool:
	if node is Button:
		return true
	if node.get_script() != null and str(node.get_script().resource_path).ends_with("ui_building_card.gd"):
		return true
	for child in node.get_children():
		if _node_tree_has_button(child):
			return true
	return false
