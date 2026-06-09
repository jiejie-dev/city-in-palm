@tool
extends McpTestSuite

const GAME_SCENE_SCRIPT_PATH := "res://scripts/game_scene.gd"
const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const HUD_SCRIPT_PATH := "res://scripts/ui/hud.gd"
const BULLDOZER_TOOL_SCRIPT_PATH := "res://scripts/building/bulldozer_tool.gd"
const CONFIRM_MODAL_SCENE := "res://resources/ui/components/ui_confirm_modal.tscn"
const BUILDING_PLACER_SCRIPT_PATH := "res://scripts/building/building_placer.gd"


func suite_name() -> String:
	return "bulldozer_tool"


func test_b_key_enters_bulldozer_mode_instead_of_toggling_build_panel() -> void:
	var game_scene_script: Script = ResourceLoader.load(
		GAME_SCENE_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var bulldozer_tool_script: Script = ResourceLoader.load(
		BULLDOZER_TOOL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)

	assert_true(bulldozer_tool_script != null, "需要新增独立推土机工具脚本")
	if bulldozer_tool_script == null:
		return

	var game_scene: Node = game_scene_script.new()
	var build_panel := Control.new()
	var building_placer := BuildingPlacer.new()
	var bulldozer_tool: Node = bulldozer_tool_script.new()
	build_panel.visible = true
	building_placer.is_placing = false

	game_scene.set("build_panel", build_panel)
	game_scene.set("building_placer", building_placer)
	game_scene.set("bulldozer_tool", bulldozer_tool)

	var event := InputEventKey.new()
	event.keycode = KEY_B
	event.pressed = true
	game_scene.call("_handle_shortcuts", event)

	assert_true(
		bool(bulldozer_tool.get("is_bulldozer_mode")),
		"B 键应进入推土机模式"
	)
	assert_false(build_panel.visible, "B 键不应继续弹出或保留建造面板")

	game_scene.free()
	build_panel.free()
	building_placer.free()
	bulldozer_tool.free()


func test_hud_exposes_bulldozer_button_request() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var hud_script_resource: Script = ResourceLoader.load(
		HUD_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var hud_script_text := FileAccess.get_file_as_string(HUD_SCRIPT_PATH)
	if hud_script_resource:
		hud.set_script(hud_script_resource)

	assert_true(hud.get_node_or_null("%BulldozerToolButton") != null, "底部工具栏需要推土机按钮")
	assert_true(hud.has_signal("bulldozer_requested"), "HUD 应向游戏场景发出推土机请求")
	assert_true(hud_script_text.contains("BulldozerToolButton"), "HUD 脚本应绑定推土机按钮")
	assert_true(hud_script_text.contains("bulldozer_requested.emit()"), "点击推土机按钮应发出请求")

	hud.free()


func test_bulldozer_tool_requires_confirmation_before_demolition() -> void:
	var bulldozer_tool_script: Script = ResourceLoader.load(
		BULLDOZER_TOOL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(bulldozer_tool_script != null, "需要新增独立推土机工具脚本")
	if bulldozer_tool_script == null:
		return

	var script_text := FileAccess.get_file_as_string(BULLDOZER_TOOL_SCRIPT_PATH)
	var tool: Node = bulldozer_tool_script.new()
	var dialog := load(CONFIRM_MODAL_SCENE).instantiate() as UIConfirmModal
	var building := BuildingInstance.new()
	building.id = "building-under-test"
	building.config_id = "house"

	tool.set("confirm_dialog", dialog)

	assert_true(tool.has_method("enter_mode"), "推土机工具需要进入模式入口")
	assert_true(tool.has_method("select_instances_for_demolition"), "推土机工具需要支持单选或框选结果")
	assert_true(tool.has_method("_confirm_demolish_selection"), "确认后才执行拆除")
	assert_true(
		script_text.contains("UICursorManager.enter_bulldozer_mode")
		or script_text.contains("UICursorManager.apply_bulldozer_cursor"),
		"进入推土机模式需要改变鼠标指针"
	)
	assert_true(script_text.contains("BuildingManager.demolish_building"), "确认后应调用建筑管理器拆除")

	if tool.has_method("select_instances_for_demolition"):
		tool.call("enter_mode")
		tool.call("select_instances_for_demolition", [building])
		assert_true(dialog.visible, "选中建筑后应弹出拆除确认对话框")
		assert_false(bool(tool.get("is_bulldozer_mode")), "弹出确认对话框后应退出推土机模式")
		assert_true(
			tool.get("pending_demolish_ids").has("building-under-test"),
			"确认前应只缓存待拆除目标"
		)

	tool.free()
	dialog.free()


func test_bulldozer_mode_suppresses_regular_building_selection() -> void:
	var placer_script_text := FileAccess.get_file_as_string(BUILDING_PLACER_SCRIPT_PATH)

	assert_true(
		placer_script_text.contains("_is_bulldozer_mode_active"),
		"推土机模式下点击建筑不应继续打开普通建筑信息面板"
	)
	assert_true(
		placer_script_text.contains("GameEvents.BUILDING_SELECTED") and placer_script_text.contains("return"),
		"普通选择事件应在推土机模式下被短路"
	)


func test_building_placer_shows_hover_tooltip_for_world_buildings() -> void:
	var placer_script_text := FileAccess.get_file_as_string(BUILDING_PLACER_SCRIPT_PATH)

	assert_true(
		placer_script_text.contains("UIBuildingHoverTooltip"),
		"世界建筑悬停应显示 tooltip 浮层"
	)
	assert_true(
		placer_script_text.contains("_refresh_building_hover_tooltip"),
		"世界建筑悬停应刷新 tooltip 浮层"
	)
	var tooltip_script_text := FileAccess.get_file_as_string(
		"res://scripts/ui/ui_building_hover_tooltip.gd"
	)
	assert_true(
		tooltip_script_text.contains("BuildingStatusTooltipText.format_hover"),
		"建筑悬停 tooltip 应复用详情面板同款状态文案"
	)
	assert_true(
		ResourceLoader.exists("res://resources/ui/components/ui_building_hover_tooltip.tscn"),
		"建筑悬停 tooltip 场景应存在"
	)
