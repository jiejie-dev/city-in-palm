@tool
extends McpTestSuite


func suite_name() -> String:
	return "ui_adapter"


func test_detect_breakpoint_desktop() -> void:
	assert_eq(
		UIAdapter.detect_breakpoint(Vector2(1920, 1080)),
		UIAdapter.Breakpoint.DESKTOP,
		"宽屏应识别为桌面断点"
	)


func test_detect_breakpoint_mobile_by_width() -> void:
	assert_eq(
		UIAdapter.detect_breakpoint(Vector2(390, 844)),
		UIAdapter.Breakpoint.MOBILE,
		"窄宽度应识别为手机断点"
	)


func test_detect_breakpoint_tablet() -> void:
	assert_eq(
		UIAdapter.detect_breakpoint(Vector2(820, 1180)),
		UIAdapter.Breakpoint.TABLET,
		"中等宽高比应识别为平板断点"
	)


func test_safe_area_padding_is_non_negative() -> void:
	var padding: Vector4 = UIAdapter.get_safe_area_padding()
	assert_true(padding.x >= 0.0, "顶部安全区不应为负")
	assert_true(padding.y >= 0.0, "右侧安全区不应为负")
	assert_true(padding.z >= 0.0, "底部安全区不应为负")
	assert_true(padding.w >= 0.0, "左侧安全区不应为负")


func test_compute_modal_half_size_uses_near_full_width_on_mobile() -> void:
	var half_size: Vector2 = UIAdapter.compute_modal_half_size(
		160.0,
		190.0,
		0.92,
		400.0,
		UIAdapter.Breakpoint.MOBILE
	)
	assert_true(half_size.x > 160.0, "手机下系统菜单应比桌面更宽")
	assert_true(half_size.x <= 200.0, "手机下系统菜单应保留边距")


func test_hud_applies_ui_adapter() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("UIAdapter.apply_hud_layout"), "HUD 应调用 UIAdapter")
	assert_true(hud_script.contains("_apply_responsive_layout"), "HUD 应集中处理响应式布局")


func test_tool_button_supports_compact_mode() -> void:
	var tool_button_script := FileAccess.get_file_as_string("res://scripts/ui/ui_tool_button.gd")
	assert_true(tool_button_script.contains("func set_compact_mode"), "底栏工具按钮应支持紧凑模式")


func test_ui_adapter_supports_game_scene_layout() -> void:
	var adapter_script := FileAccess.get_file_as_string("res://scripts/ui/ui_adapter.gd")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(adapter_script.contains("_apply_building_info_panel"), "UIAdapter 应适配建筑详情面板")
	assert_true(adapter_script.contains("get_building_info_panel_max_height"), "UIAdapter 应计算建筑详情面板最大高度")
	assert_true(adapter_script.contains("refit_to_viewport"), "建筑详情面板应在布局变化后重新适配高度")
	assert_true(adapter_script.contains("_apply_hud_side_panels"), "UIAdapter 应适配 HUD 侧栏面板")
	assert_true(adapter_script.contains("_apply_hud_overlay_panels"), "UIAdapter 应适配存档/设置面板")
	assert_true(hud_script.contains("apply_game_scene_ui_layout"), "HUD 应触发游戏场景 UI 适配")


func test_building_placer_supports_enter_confirm() -> void:
	var placer_script := FileAccess.get_file_as_string("res://scripts/building/building_placer.gd")
	assert_true(placer_script.contains("KEY_ENTER"), "放置器应支持 Enter 确认建造")
	assert_true(placer_script.contains("just_enter"), "放置器应区分键盘确认与鼠标点击")
