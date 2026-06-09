class_name UIAdapter
extends RefCounted
## 视口断点、安全区与 HUD/模态响应式布局

enum Breakpoint { DESKTOP, TABLET, MOBILE }

const MOBILE_ASPECT_RATIO := 0.6
const TABLET_ASPECT_RATIO := 0.8
const NARROW_WIDTH_PX := 720.0

const TOP_BAR_HEIGHT := 64.0
const BOTTOM_BAR_HEIGHT_DESKTOP := 72.0
const BOTTOM_BAR_HEIGHT_COMPACT := 60.0

const SYSTEM_MENU_HALF_WIDTH_DESKTOP := 160.0
const SYSTEM_MENU_HALF_HEIGHT_DESKTOP := 190.0
const WIDE_MODAL_HALF_WIDTH_DESKTOP := 420.0
const WIDE_MODAL_HALF_HEIGHT_DESKTOP := 300.0
const SETTINGS_MODAL_HALF_WIDTH_DESKTOP := 260.0
const SETTINGS_MODAL_HALF_HEIGHT_DESKTOP := 210.0
const MODAL_EDGE_MARGIN := 24.0
const OVERLAY_HALF_WIDTH_DESKTOP := 300.0
const OVERLAY_HALF_HEIGHT_DESKTOP := 250.0
const BUILD_PANEL_SIDE_INSET_DESKTOP := 220.0
const BUILD_PANEL_SIDE_INSET_MOBILE := 12.0
const BUILD_PANEL_TOP_DESKTOP := -420.0
const BUILD_PANEL_BOTTOM_DESKTOP := -80.0
const SIDE_PANEL_WIDTH := 320.0
const SIDE_PANEL_EDGE_INSET := 20.0
const SIDE_PANEL_TOP_OFFSET := 80.0
const BUILDING_INFO_PANEL_BOTTOM_GAP := 8.0

const CATEGORY_TOOLS_PATH := "BottomBar/ToolbarGlass/MarginContainer/ToolbarRow/CategoryToolsHBox"
const TOOLBAR_ROW_PATH := "BottomBar/ToolbarGlass/MarginContainer/ToolbarRow"
const HUD_MODAL_LAYOUTS := {
	"SystemMenuPanel": {
		"desktop_half_width": SYSTEM_MENU_HALF_WIDTH_DESKTOP,
		"desktop_half_height": SYSTEM_MENU_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.92,
	},
	"MarketPanel": {
		"desktop_half_width": WIDE_MODAL_HALF_WIDTH_DESKTOP,
		"desktop_half_height": WIDE_MODAL_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.96,
	},
	"TechTreePanel": {
		"desktop_half_width": WIDE_MODAL_HALF_WIDTH_DESKTOP,
		"desktop_half_height": WIDE_MODAL_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.96,
	},
	"MilestonePanel": {
		"desktop_half_width": WIDE_MODAL_HALF_WIDTH_DESKTOP,
		"desktop_half_height": WIDE_MODAL_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.96,
	},
	"SaveSlotsPanel": {
		"desktop_half_width": WIDE_MODAL_HALF_WIDTH_DESKTOP,
		"desktop_half_height": WIDE_MODAL_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.96,
	},
	"SettingsPanel": {
		"desktop_half_width": SETTINGS_MODAL_HALF_WIDTH_DESKTOP,
		"desktop_half_height": SETTINGS_MODAL_HALF_HEIGHT_DESKTOP,
		"mobile_width_ratio": 0.92,
	},
}


static func detect_breakpoint(viewport_size: Vector2) -> Breakpoint:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Breakpoint.DESKTOP

	if viewport_size.x < NARROW_WIDTH_PX:
		return Breakpoint.MOBILE

	var ratio := viewport_size.x / viewport_size.y
	if ratio < MOBILE_ASPECT_RATIO:
		return Breakpoint.MOBILE
	if ratio < TABLET_ASPECT_RATIO:
		return Breakpoint.TABLET
	return Breakpoint.DESKTOP


static func get_safe_area_padding() -> Vector4:
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	return Vector4(
		maxf(float(safe.position.y), 0.0),
		maxf(float(screen.x - safe.end.x), 0.0),
		maxf(float(screen.y - safe.end.y), 0.0),
		maxf(float(safe.position.x), 0.0)
	)


static func apply_hud_layout(hud: CanvasLayer) -> void:
	if hud == null:
		return

	var viewport_size := hud.get_viewport().get_visible_rect().size
	var layout_tier := detect_breakpoint(viewport_size)
	var padding := get_safe_area_padding()

	_apply_safe_area(hud, padding)
	_apply_bottom_bar(hud, layout_tier, padding)
	_apply_hud_side_panels(hud, padding)
	_apply_modal_layouts(hud, layout_tier, viewport_size, padding)
	_apply_hud_overlay_panels(hud, layout_tier, viewport_size, padding)


static func apply_game_scene_ui_layout(root: Node, viewport_size: Vector2) -> void:
	if root == null:
		return

	var layout_tier := detect_breakpoint(viewport_size)
	var padding := get_safe_area_padding()
	var build_panel := root.get_node_or_null("BuildPanel") as Control
	if build_panel:
		_apply_build_panel(build_panel, layout_tier, padding)

	var building_info := root.get_node_or_null("BuildingInfoPanel") as Control
	if building_info:
		_apply_building_info_panel(building_info, padding)


static func compute_modal_half_size(
	desktop_half_width: float,
	desktop_half_height: float,
	mobile_width_ratio: float,
	viewport_width: float,
	layout_tier: Breakpoint
) -> Vector2:
	if layout_tier == Breakpoint.DESKTOP:
		return Vector2(desktop_half_width, desktop_half_height)

	var usable_width := maxf(viewport_width - MODAL_EDGE_MARGIN * 2.0, 160.0)
	var half_width := usable_width * mobile_width_ratio * 0.5
	var height_scale := 0.88 if layout_tier == Breakpoint.MOBILE else 0.92
	return Vector2(half_width, desktop_half_height * height_scale)


static func _apply_safe_area(hud: CanvasLayer, padding: Vector4) -> void:
	var top_bar := hud.get_node_or_null("TopBar") as Control
	if top_bar:
		top_bar.offset_top = padding.x
		top_bar.offset_bottom = padding.x + TOP_BAR_HEIGHT

	var bottom_bar := hud.get_node_or_null("BottomBar") as Control
	if bottom_bar:
		bottom_bar.offset_left = 0.0
		bottom_bar.offset_right = 0.0

	var production_banner := hud.get_node_or_null("ProductionBanner") as Control
	if production_banner:
		production_banner.offset_top = padding.x + TOP_BAR_HEIGHT


static func _apply_bottom_bar(hud: CanvasLayer, layout_tier: Breakpoint, padding: Vector4) -> void:
	var bottom_bar := hud.get_node_or_null("BottomBar") as Control
	if bottom_bar == null:
		return

	var compact := layout_tier == Breakpoint.MOBILE
	var bar_height := BOTTOM_BAR_HEIGHT_COMPACT if compact else BOTTOM_BAR_HEIGHT_DESKTOP
	bottom_bar.offset_top = -bar_height - padding.z

	var tools_hbox := hud.get_node_or_null(CATEGORY_TOOLS_PATH)
	if tools_hbox:
		for child in tools_hbox.get_children():
			if child is UIToolButton:
				(child as UIToolButton).set_compact_mode(compact)

	for utility_button_name in ["BulldozerToolButton", "MenuButton"]:
		var utility_button := hud.get_node_or_null(
			"%s/%s" % [TOOLBAR_ROW_PATH, utility_button_name]
		)
		if utility_button is UIIconButton:
			(utility_button as UIIconButton).set_compact_mode(compact)


static func _apply_modal_layouts(
	hud: CanvasLayer,
	layout_tier: Breakpoint,
	viewport_size: Vector2,
	padding: Vector4
) -> void:
	var usable_width := maxf(viewport_size.x - padding.w - padding.y, 160.0)

	for modal_name in HUD_MODAL_LAYOUTS.keys():
		var modal := hud.get_node_or_null(modal_name) as Control
		if modal == null:
			continue

		var layout: Dictionary = HUD_MODAL_LAYOUTS[modal_name]
		var half_size := compute_modal_half_size(
			layout.get("desktop_half_width", SYSTEM_MENU_HALF_WIDTH_DESKTOP),
			layout.get("desktop_half_height", SYSTEM_MENU_HALF_HEIGHT_DESKTOP),
			layout.get("mobile_width_ratio", 0.92),
			usable_width,
			layout_tier
		)

		var panel := modal.get_node_or_null("ModalPanel") as Control
		if panel == null:
			continue

		panel.offset_left = -half_size.x
		panel.offset_right = half_size.x
		panel.offset_top = -half_size.y
		panel.offset_bottom = half_size.y


static func _apply_hud_overlay_panels(
	hud: CanvasLayer,
	layout_tier: Breakpoint,
	viewport_size: Vector2,
	padding: Vector4
) -> void:
	pass


static func _apply_hud_side_panels(hud: CanvasLayer, padding: Vector4) -> void:
	var objectives := hud.get_node_or_null("ObjectivesPanel") as Control
	if objectives:
		var right_edge := SIDE_PANEL_EDGE_INSET + padding.y
		objectives.offset_left = -(SIDE_PANEL_EDGE_INSET + SIDE_PANEL_WIDTH + padding.y)
		objectives.offset_right = -right_edge
		objectives.offset_top = SIDE_PANEL_TOP_OFFSET + padding.x

	var notification_panel := hud.get_node_or_null("NotificationPanel") as Control
	if notification_panel:
		notification_panel.offset_left = -(300.0 + padding.y)
		notification_panel.offset_right = -(SIDE_PANEL_EDGE_INSET + padding.y)


static func get_building_info_panel_max_height(
	panel_top: float,
	viewport_size: Vector2,
	padding: Vector4,
	layout_tier: Breakpoint
) -> float:
	var compact := layout_tier != Breakpoint.DESKTOP
	var bar_height := BOTTOM_BAR_HEIGHT_COMPACT if compact else BOTTOM_BAR_HEIGHT_DESKTOP
	var max_bottom := viewport_size.y - bar_height - padding.z - BUILDING_INFO_PANEL_BOTTOM_GAP
	return maxf(120.0, max_bottom - panel_top)


static func _apply_building_info_panel(panel: Control, padding: Vector4) -> void:
	var left := SIDE_PANEL_EDGE_INSET + padding.w
	panel.offset_left = left
	panel.offset_right = left + SIDE_PANEL_WIDTH
	panel.offset_top = SIDE_PANEL_TOP_OFFSET + padding.x
	if panel.has_method("refit_to_viewport"):
		panel.call("refit_to_viewport")


static func _apply_build_panel(build_panel: Control, layout_tier: Breakpoint, padding: Vector4) -> void:
	var side_inset := BUILD_PANEL_SIDE_INSET_MOBILE if layout_tier == Breakpoint.MOBILE else BUILD_PANEL_SIDE_INSET_DESKTOP
	build_panel.offset_left = side_inset + padding.w
	build_panel.offset_right = -side_inset - padding.y
	build_panel.offset_top = BUILD_PANEL_TOP_DESKTOP
	build_panel.offset_bottom = BUILD_PANEL_BOTTOM_DESKTOP - padding.z
