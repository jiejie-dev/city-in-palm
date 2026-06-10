class_name UIAnimations
extends RefCounted


static func fade_in(node: CanvasItem, duration: float = 0.25) -> Tween:
	node.modulate.a = 0.0
	var tween := node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(node, "modulate:a", 1.0, duration)
	return tween


static func fade_out(node: CanvasItem, duration: float = 0.22) -> Tween:
	var tween := node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(node, "modulate:a", 0.0, duration)
	return tween


static func slide_up(panel: Control, offset_px: float = 24.0, duration: float = 0.25) -> Tween:
	var target_top := panel.offset_top
	var target_bottom := panel.offset_bottom
	panel.offset_top = target_top + offset_px
	panel.offset_bottom = target_bottom + offset_px
	panel.modulate.a = 0.0
	var tween := panel.create_tween()
	tween.set_parallel(true)
	tween.set_ignore_time_scale(true)
	tween.tween_property(panel, "offset_top", target_top, duration)
	tween.tween_property(panel, "offset_bottom", target_bottom, duration)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	return tween


static func reset_slide(panel: Control, rest_offset_top: float, rest_offset_bottom: float) -> void:
	var tween := panel.create_tween()
	tween.kill()
	panel.offset_top = rest_offset_top
	panel.offset_bottom = rest_offset_bottom
	panel.modulate.a = 1.0
