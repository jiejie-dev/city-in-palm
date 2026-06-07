@tool
extends McpTestSuite

const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const BUILDING_INFO_SCENE_PATH := "res://scenes/ui/building_info_panel.tscn"


func suite_name() -> String:
	return "ui_panel_layout"


func test_right_side_panels_stack_without_overlap() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var building_info := building_info_scene.instantiate() as Control
	var objectives := hud.get_node("ObjectivesPanel") as Control
	var notification_panel := hud.get_node("NotificationPanel") as Control

	assert_true(_is_above(objectives, building_info, 20.0), "新手目标面板应在建筑信息面板上方并留出间距")
	assert_true(_is_above(building_info, notification_panel, 20.0), "通知面板应在建筑信息面板下方，避免右侧信息互相遮挡")

	hud.free()
	building_info.free()


func test_hud_exposes_visible_save_button() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_button := hud.get_node_or_null("BottomBar/SaveButton") as Button

	assert_true(save_button != null, "HUD 底部应提供可见保存按钮")
	if save_button:
		assert_eq(save_button.text, "保存", "保存按钮文案应清楚直接")
	assert_true(hud.has_method("save_current_game"), "HUD 需要可测试的保存入口")

	hud.free()


func test_hud_save_button_writes_autosave_slot() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(
		hud_script.contains('SaveSystem.save_game("autosave")'),
		"HUD 保存按钮应写入 autosave，确保主菜单继续游戏可读取"
	)


func _is_above(upper: Control, lower: Control, gap: float) -> bool:
	return upper.offset_bottom + gap <= lower.offset_top
