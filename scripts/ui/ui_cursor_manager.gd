class_name UICursorManager
extends RefCounted
## 游戏内鼠标指针：默认大号箭头与推土机模式指针

const DEFAULT_CURSOR_SIZE := 36
const BULLDOZER_CURSOR_SIZE := 40
const DEFAULT_HOTSPOT := Vector2(4, 4)
const BULLDOZER_HOTSPOT := Vector2(10, 18)
const BULLDOZER_CURSOR_SHAPE := Input.CURSOR_CROSS

static var _default_texture: ImageTexture = null
static var _bulldozer_texture: ImageTexture = null
static var _cursors_initialized: bool = false
static var _bulldozer_mode_active: bool = false


static func enter_bulldozer_mode(viewport: Viewport, extra_controls: Array = []) -> void:
	_ensure_cursor_textures()
	_bulldozer_mode_active = true
	refresh_bulldozer_cursor(viewport, extra_controls)


static func exit_bulldozer_mode() -> void:
	_bulldozer_mode_active = false
	apply_default_cursor()


static func refresh_bulldozer_cursor(viewport: Viewport, extra_controls: Array = []) -> void:
	if not _bulldozer_mode_active:
		return
	_ensure_cursor_textures()
	if is_global_point_over_interactive_ui(viewport, viewport.get_mouse_position(), extra_controls):
		apply_default_cursor()
	else:
		apply_bulldozer_cursor()


static func apply_default_cursor() -> void:
	_ensure_cursor_textures()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(_default_texture, Input.CURSOR_ARROW, DEFAULT_HOTSPOT)


static func apply_bulldozer_cursor() -> void:
	_ensure_cursor_textures()
	Input.set_default_cursor_shape(BULLDOZER_CURSOR_SHAPE)
	Input.set_custom_mouse_cursor(
		_bulldozer_texture,
		BULLDOZER_CURSOR_SHAPE,
		BULLDOZER_HOTSPOT
	)


static func is_global_point_over_interactive_ui(
	viewport: Viewport,
	global_point: Vector2,
	extra_controls: Array = []
) -> bool:
	if viewport == null:
		return false

	var game_scene := viewport.get_tree().current_scene
	if game_scene:
		var hud := game_scene.get_node_or_null("HUD")
		if hud and hud.has_method("is_global_point_over_interactive_cursor_ui"):
			if bool(hud.call("is_global_point_over_interactive_cursor_ui", global_point)):
				return true

	for control in extra_controls:
		if control is Control and control.visible and control.get_global_rect().has_point(global_point):
			return true

	return false


static func reset_to_system_cursor() -> void:
	_bulldozer_mode_active = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)


static func _ensure_cursor_textures() -> void:
	if _cursors_initialized:
		return
	_default_texture = _create_arrow_texture()
	_bulldozer_texture = _create_bulldozer_texture()
	Input.set_custom_mouse_cursor(_default_texture, Input.CURSOR_ARROW, DEFAULT_HOTSPOT)
	Input.set_custom_mouse_cursor(
		_bulldozer_texture,
		BULLDOZER_CURSOR_SHAPE,
		BULLDOZER_HOTSPOT
	)
	_cursors_initialized = true


static func _get_default_texture() -> ImageTexture:
	_ensure_cursor_textures()
	return _default_texture


static func _create_bulldozer_texture() -> ImageTexture:
	var image := Image.create(BULLDOZER_CURSOR_SIZE, BULLDOZER_CURSOR_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var scale := float(BULLDOZER_CURSOR_SIZE) / 32.0

	_draw_scaled_rect_on_image(image, Rect2i(7, 14, 17, 8), Color(0.95, 0.68, 0.12, 1.0), scale)
	_draw_scaled_rect_on_image(image, Rect2i(10, 9, 8, 6), Color(0.95, 0.78, 0.2, 1.0), scale)
	_draw_scaled_rect_on_image(image, Rect2i(5, 22, 20, 3), Color(0.12, 0.12, 0.12, 1.0), scale)
	_draw_scaled_rect_on_image(image, Rect2i(23, 16, 5, 7), Color(0.8, 0.48, 0.08, 1.0), scale)
	_draw_scaled_rect_on_image(image, Rect2i(8, 24, 4, 4), Color(0.03, 0.03, 0.03, 1.0), scale)
	_draw_scaled_rect_on_image(image, Rect2i(18, 24, 4, 4), Color(0.03, 0.03, 0.03, 1.0), scale)
	return ImageTexture.create_from_image(image)


static func _draw_scaled_rect_on_image(
	image: Image,
	rect: Rect2i,
	color: Color,
	scale: float
) -> void:
	var scaled := Rect2i(
		int(rect.position.x * scale),
		int(rect.position.y * scale),
		maxi(int(rect.size.x * scale), 1),
		maxi(int(rect.size.y * scale), 1)
	)
	_draw_rect_on_image(image, scaled, color)


static func _draw_rect_on_image(image: Image, rect: Rect2i, color: Color) -> void:
	for x in range(rect.position.x, rect.position.x + rect.size.x):
		for y in range(rect.position.y, rect.position.y + rect.size.y):
			if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
				image.set_pixel(x, y, color)


static func _create_arrow_texture() -> ImageTexture:
	var size := DEFAULT_CURSOR_SIZE
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))

	var fill := Color(0.96, 0.97, 0.99, 1.0)
	var outline := Color(0.08, 0.1, 0.14, 1.0)
	var points := PackedVector2Array([
		Vector2(4, 4),
		Vector2(4, 28),
		Vector2(12, 22),
		Vector2(18, 32),
		Vector2(22, 30),
		Vector2(16, 20),
		Vector2(26, 18),
	])

	for y in range(size):
		for x in range(size):
			if _point_in_polygon(Vector2(x, y), points):
				image.set_pixel(x, y, fill)

	for y in range(size):
		for x in range(size):
			if image.get_pixel(x, y).a < 0.5 and _is_near_polygon_edge(Vector2(x, y), points, 1.2):
				image.set_pixel(x, y, outline)

	return ImageTexture.create_from_image(image)


static func _point_in_polygon(point: Vector2, polygon: PackedVector2Array) -> bool:
	var inside := false
	var point_count := polygon.size()
	var j := point_count - 1
	for i in range(point_count):
		var pi := polygon[i]
		var pj := polygon[j]
		if ((pi.y > point.y) != (pj.y > point.y)) and (
			point.x
			< (pj.x - pi.x) * (point.y - pi.y) / (pj.y - pi.y + 0.00001) + pi.x
		):
			inside = not inside
		j = i
	return inside


static func _is_near_polygon_edge(point: Vector2, polygon: PackedVector2Array, max_distance: float) -> bool:
	for i in range(polygon.size()):
		var start := polygon[i]
		var end := polygon[(i + 1) % polygon.size()]
		if _distance_to_segment(point, start, end) <= max_distance:
			return true
	return false


static func _distance_to_segment(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.00001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)
