extends Node3D
## 游戏主场景

@onready var camera: Camera3D = $Camera3D
@onready var directional_light: DirectionalLight3D = $DirectionalLight3D
@onready var grid_visualizer: Node3D = $GridVisualizer
@onready var building_placer: Node3D = $BuildingPlacer

# 相机控制
var camera_speed: float = 20.0
var camera_rotation_speed: float = 2.0
var camera_zoom_speed: float = 5.0
var min_zoom: float = 10.0
var max_zoom: float = 200.0
var camera_target: Vector3 = Vector3.ZERO


func _ready() -> void:
	# 初始化游戏系统
	if GameManager.current_state == Constants.GameState.MAIN_MENU:
		GameManager.start_new_game("新城市")

	# 设置相机初始位置
	var grid_center := Vector3(
		GridManager.grid_width * Constants.CELL_SIZE / 2.0,
		50.0,
		GridManager.grid_height * Constants.CELL_SIZE / 2.0
	)
	camera.position = grid_center + Vector3(0, 50, -30)
	camera.look_at(grid_center)
	camera_target = grid_center


func _process(delta: float) -> void:
	_handle_camera_movement(delta)
	_handle_camera_zoom()
	_handle_shortcuts()


## 处理相机移动
func _handle_camera_movement(delta: float) -> void:
	var move_dir := Vector3.ZERO

	# 键盘控制
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_dir.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_dir.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_dir.x += 1

	# 鼠标拖拽
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var mouse_delta := Input.get_last_mouse_velocity()
		move_dir.x -= mouse_delta.x * 0.01
		move_dir.z -= mouse_delta.y * 0.01

	if move_dir != Vector3.ZERO:
		move_dir = move_dir.normalized()
		# 根据相机朝向调整移动方向
		var camera_basis := camera.global_transform.basis
		var forward := -camera_basis.z
		var right := camera_basis.x
		forward.y = 0
		right.y = 0
		forward = forward.normalized()
		right = right.normalized()

		camera_target += (right * move_dir.x + forward * move_dir.z) * camera_speed * delta

		# 限制在地图范围内
		camera_target.x = clampf(camera_target.x, 0, GridManager.grid_width * Constants.CELL_SIZE)
		camera_target.z = clampf(camera_target.z, 0, GridManager.grid_height * Constants.CELL_SIZE)

		# 平滑移动相机
		camera.position = camera.position.lerp(camera_target + Vector3(0, camera.position.y - camera_target.y, 0), 0.1)


## 处理相机缩放
func _handle_camera_zoom() -> void:
	if Input.is_action_just_pressed("zoom_in"):
		camera.position.y = maxf(camera.position.y - camera_zoom_speed, min_zoom)
	elif Input.is_action_just_pressed("zoom_out"):
		camera.position.y = minf(camera.position.y + camera_zoom_speed, max_zoom)


## 处理快捷键
func _handle_shortcuts() -> void:
	# ESC 暂停/恢复
	if Input.is_action_just_pressed("cancel"):
		if GameManager.current_state == Constants.GameState.PLAYING:
			GameManager.pause_game()
		elif GameManager.current_state == Constants.GameState.PAUSED:
			GameManager.resume_game()

	# B 打开建造面板
	if Input.is_key_pressed(KEY_B):
		# TODO: 打开建造面板
		pass

	# F5 快速存档
	if Input.is_key_pressed(KEY_F5):
		SaveSystem.save_game("quicksave")

	# F9 快速读档
	if Input.is_key_pressed(KEY_F9):
		SaveSystem.load_game("quicksave")
