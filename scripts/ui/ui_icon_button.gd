class_name UIIconButton
extends Button
## 圆角正方形图标按钮：HUD 工具、顶栏入口、关闭等统一样式

enum ButtonVariant { DEFAULT, DANGER, SELECTED, CLOSE }

@export var button_variant: ButtonVariant = ButtonVariant.DEFAULT
@export var compact: bool = false

const CLOSE_ICON := "✕"
const CLOSE_TOOLTIP := "关闭"
const ICON_GLYPH_OFFSET := Vector2(1.0, -1.5)
const ICON_TEXTURE_INSET := 9
const DEFAULT_GLYPH_COLOR := Color(0.96, 0.97, 1.0, 1.0)

var _icon_texture: Texture2D = null

const HIGHLIGHT_HOVER := Color(1, 1, 1, 0.14)
const HIGHLIGHT_PRESSED := Color(1, 1, 1, 0.22)
const HIGHLIGHT_SELECTED := Color(1, 1, 1, 0.10)
const SELECTED_RING_COLOR := Color(0.9, 0.75, 0.25, 0.95)
const SELECTED_RING_WIDTH := 2.0

var _use_close_size: bool = false


func _ready() -> void:
	flat = false
	focus_mode = FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enforce_square_size()
	_ensure_disc_layer()
	_ensure_icon_glyph()
	_ensure_icon_texture()
	_sync_icon_display()
	_apply_styles()
	mouse_entered.connect(_on_interaction_state_changed)
	mouse_exited.connect(_on_interaction_state_changed)
	button_down.connect(_on_interaction_state_changed)
	button_up.connect(_on_interaction_state_changed)


func configure(icon_text: String, tooltip: String = "", icon_texture: Texture2D = null) -> void:
	text = icon_text
	_icon_texture = icon_texture
	if tooltip != "":
		tooltip_text = tooltip
	_enforce_square_size()
	_ensure_icon_glyph()
	_ensure_icon_texture()
	_sync_icon_display()
	_apply_styles()


func configure_texture(icon_texture: Texture2D, tooltip: String = "") -> void:
	configure("", tooltip, icon_texture)


func configure_as_close(tooltip: String = CLOSE_TOOLTIP) -> void:
	_use_close_size = true
	button_variant = ButtonVariant.CLOSE
	configure(CLOSE_ICON, tooltip)


func set_compact_mode(enabled: bool) -> void:
	compact = enabled
	_enforce_square_size()
	_apply_styles()


func set_button_variant(variant: ButtonVariant) -> void:
	button_variant = variant
	_apply_styles()
	_queue_disc_redraw()


func render_disc_on(canvas: Control) -> void:
	var center := canvas.size * 0.5
	var radius := minf(canvas.size.x, canvas.size.y) * 0.5
	var fill := _get_disc_fill_color()
	if fill.a > 0.0:
		canvas.draw_circle(center, radius, fill)
	if button_variant == ButtonVariant.SELECTED:
		canvas.draw_arc(
			center,
			maxf(radius - 1.0, 1.0),
			0.0,
			TAU,
			64,
			SELECTED_RING_COLOR,
			SELECTED_RING_WIDTH,
			true
		)


func _get_disc_fill_color() -> Color:
	match button_variant:
		ButtonVariant.DANGER:
			if is_pressed():
				return UIColorPalette.get_danger_red().darkened(0.25)
			if is_hovered():
				return UIColorPalette.get_danger_red()
			return UIColorPalette.get_danger_red().darkened(0.12)
		ButtonVariant.SELECTED:
			if is_pressed():
				return HIGHLIGHT_PRESSED
			if is_hovered():
				return HIGHLIGHT_HOVER
			return HIGHLIGHT_SELECTED
		ButtonVariant.CLOSE, ButtonVariant.DEFAULT:
			if is_pressed():
				return HIGHLIGHT_PRESSED
			if is_hovered():
				return HIGHLIGHT_HOVER
			return Color(0, 0, 0, 0)
		_:
			if is_pressed():
				return HIGHLIGHT_PRESSED
			if is_hovered():
				return HIGHLIGHT_HOVER
			return Color(0, 0, 0, 0)


func _on_interaction_state_changed() -> void:
	_queue_disc_redraw()
	_sync_icon_display()


func _queue_disc_redraw() -> void:
	var layer := get_node_or_null("DiscLayer") as Control
	if layer:
		layer.queue_redraw()


func _ensure_disc_layer() -> void:
	if has_node("DiscLayer"):
		return

	var layer := DiscLayer.new()
	layer.name = "DiscLayer"
	layer.owner_button = self
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.show_behind_parent = true
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.anchor_right = 1.0
	layer.anchor_bottom = 1.0
	layer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(layer)
	move_child(layer, 0)


func _enforce_square_size() -> void:
	var target := _get_target_size()
	custom_minimum_size = Vector2(target, target)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _get_target_size() -> float:
	if _use_close_size:
		return float(UITokens.CLOSE_BUTTON_HIT_SIZE)
	if compact:
		return float(UITokens.ICON_BUTTON_SIZE_COMPACT)
	return float(UITokens.ICON_BUTTON_SIZE)


func _get_font_size() -> int:
	if _use_close_size:
		return UITokens.CLOSE_BUTTON_ICON_SIZE
	return UITokens.ICON_FONT_SIZE


func _apply_styles() -> void:
	var transparent := _make_transparent_stylebox()

	add_theme_color_override("font_color", Color.TRANSPARENT)
	add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	add_theme_color_override("font_disabled_color", Color.TRANSPARENT)

	add_theme_stylebox_override("normal", transparent)
	add_theme_stylebox_override("hover", transparent)
	add_theme_stylebox_override("pressed", transparent)
	add_theme_stylebox_override("focus", transparent)
	add_theme_stylebox_override("disabled", transparent)
	add_theme_font_size_override("font_size", _get_font_size())
	_sync_icon_display()
	_queue_disc_redraw()


func _make_transparent_stylebox() -> StyleBoxEmpty:
	var transparent := StyleBoxEmpty.new()
	transparent.set_content_margin_all(0)
	return transparent


func _ensure_icon_glyph() -> void:
	if has_node("IconGlyph"):
		return

	var glyph := IconGlyph.new()
	glyph.name = "IconGlyph"
	glyph.owner_button = self
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.anchor_right = 1.0
	glyph.anchor_bottom = 1.0
	glyph.grow_horizontal = Control.GROW_DIRECTION_BOTH
	glyph.grow_vertical = Control.GROW_DIRECTION_BOTH
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(glyph)


func _ensure_icon_texture() -> void:
	if has_node("IconTexture"):
		return

	var texture_rect := TextureRect.new()
	texture_rect.name = "IconTexture"
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_rect.anchor_right = 1.0
	texture_rect.anchor_bottom = 1.0
	texture_rect.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texture_rect.grow_vertical = Control.GROW_DIRECTION_BOTH
	texture_rect.offset_left = ICON_TEXTURE_INSET
	texture_rect.offset_top = ICON_TEXTURE_INSET
	texture_rect.offset_right = -ICON_TEXTURE_INSET
	texture_rect.offset_bottom = -ICON_TEXTURE_INSET
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.visible = false
	add_child(texture_rect)


func _sync_icon_display() -> void:
	var glyph := get_node_or_null("IconGlyph") as Label
	var texture_rect := get_node_or_null("IconTexture") as TextureRect
	var uses_texture := _icon_texture != null and texture_rect != null

	if texture_rect:
		texture_rect.texture = _icon_texture
		texture_rect.visible = uses_texture
		texture_rect.modulate = _get_texture_modulate()

	if glyph:
		glyph.visible = not uses_texture
		if uses_texture:
			return
		glyph.text = text
		glyph.add_theme_font_size_override("font_size", _get_font_size())
		glyph.offset_left = int(ICON_GLYPH_OFFSET.x)
		glyph.offset_top = int(ICON_GLYPH_OFFSET.y)
		glyph.offset_right = -int(ICON_GLYPH_OFFSET.x)
		glyph.offset_bottom = -int(ICON_GLYPH_OFFSET.y)

		match button_variant:
			ButtonVariant.DANGER:
				glyph.add_theme_color_override("font_color", Color.WHITE)
			ButtonVariant.CLOSE:
				var icon_color := UIColorPalette.get_text_secondary()
				if is_hovered() or is_pressed():
					icon_color = UIColorPalette.get_text_primary()
				glyph.add_theme_color_override("font_color", icon_color)
			ButtonVariant.SELECTED:
				glyph.add_theme_color_override("font_color", UIColorPalette.get_accent_gold())
			_:
				glyph.add_theme_color_override("font_color", DEFAULT_GLYPH_COLOR)


func _get_texture_modulate() -> Color:
	match button_variant:
		ButtonVariant.SELECTED:
			return UIColorPalette.get_accent_gold()
		ButtonVariant.DANGER:
			return Color(1.0, 0.92, 0.92)
		_:
			return Color.WHITE


class DiscLayer extends Control:
	var owner_button: UIIconButton

	func _draw() -> void:
		if owner_button:
			owner_button.render_disc_on(self)


class IconGlyph extends Label:
	var owner_button: UIIconButton
