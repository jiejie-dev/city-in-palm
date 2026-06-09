extends SceneTree

const OUTPUT_DIR := "res://assets/textures/terrain/"
const SIZE := 512


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures/terrain"))
	var albedo := _generate_grass_albedo(SIZE)
	var normal := _generate_grass_normal(SIZE)
	_save_png(albedo, "grass_albedo.png")
	_save_png(normal, "grass_normal.png")
	print("Generated grass textures in assets/textures/terrain/")
	quit(0)


func _generate_grass_albedo(size: int) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var uv := Vector2(float(x) / float(size), float(y) / float(size))
			var n1 := _noise(uv * 8.0)
			var n2 := _noise(uv * 24.0 + Vector2(3.7, 1.2))
			var n3 := _noise(uv * 64.0 + Vector2(9.1, 4.8))
			var green := 0.22 + n1 * 0.12 + n2 * 0.06
			var red := 0.12 + n1 * 0.05 + n3 * 0.03
			var blue := 0.08 + n2 * 0.04
			image.set_pixel(x, y, Color(red, green, blue, 1.0))
	return image


func _generate_grass_normal(size: int) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var uv := Vector2(float(x) / float(size), float(y) / float(size))
			var eps := 1.0 / float(size)
			var h_l := _noise((uv + Vector2(-eps, 0.0)) * 32.0)
			var h_r := _noise((uv + Vector2(eps, 0.0)) * 32.0)
			var h_d := _noise((uv + Vector2(0.0, -eps)) * 32.0)
			var h_u := _noise((uv + Vector2(0.0, eps)) * 32.0)
			var nx := (h_l - h_r) * 0.6
			var ny := (h_d - h_u) * 0.6
			var nz := sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
			image.set_pixel(x, y, Color(nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5, 1.0))
	return image


func _noise(p: Vector2) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f := Vector2(p.x - float(i.x), p.y - float(i.y))
	var a := _hash(i)
	var b := _hash(i + Vector2i(1, 0))
	var c := _hash(i + Vector2i(0, 1))
	var d := _hash(i + Vector2i(1, 1))
	var u := f * f * (Vector2(3.0, 3.0) - f * 2.0)
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y)


func _hash(p: Vector2i) -> float:
	return fposmod(sin(float(p.x) * 127.1 + float(p.y) * 311.7) * 43758.5453, 1.0)


func _save_png(image: Image, filename: String) -> void:
	var path := OUTPUT_DIR + filename
	image.save_png(ProjectSettings.globalize_path(path))
