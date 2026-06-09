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
	var target := panel.position
	panel.position.y += offset_px
	panel.modulate.a = 0.0
	var tween := panel.create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "position", target, duration)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	return tween
