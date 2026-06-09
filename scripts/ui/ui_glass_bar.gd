class_name UIGlassBar
extends Control
## HUD 底栏全宽毛玻璃背景：仅 BlurBackground，无叠层圆角面板

const BLUR_SHADER := preload("res://assets/shaders/modal_backdrop_blur.gdshader")
const BLUR_LOD := 2.5
const BLUR_TINT := Color(0.02, 0.03, 0.05, 0.45)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_blur_background()


func _setup_blur_background() -> void:
	if get_node_or_null("BlurBackground") != null:
		return

	var back_buffer := BackBufferCopy.new()
	back_buffer.name = "BlurBackBuffer"
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT

	var blur_rect := ColorRect.new()
	blur_rect.name = "BlurBackground"
	blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur_rect.anchor_right = 1.0
	blur_rect.anchor_bottom = 1.0
	blur_rect.grow_horizontal = Control.GROW_DIRECTION_BOTH
	blur_rect.grow_vertical = Control.GROW_DIRECTION_BOTH
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_rect.color = Color.WHITE
	if BLUR_SHADER:
		var material := ShaderMaterial.new()
		material.shader = BLUR_SHADER
		material.set_shader_parameter("lod", BLUR_LOD)
		material.set_shader_parameter("tint_color", BLUR_TINT)
		blur_rect.material = material

	add_child(back_buffer)
	add_child(blur_rect)
	_move_content_to_front()


func _move_content_to_front() -> void:
	for child in get_children():
		if child.name.begins_with("Blur"):
			continue
		move_child(child, get_child_count() - 1)
