# 08 - 技术架构

## Godot项目结构

### 目录结构

```
city-in-palm/
├── project.godot                  # Godot项目配置文件
├── .godot/                        # Godot缓存（自动生成）
├── scripts/                       # GDScript脚本
│   ├── core/                      # 核心系统
│   │   ├── game_manager.gd
│   │   ├── event_system.gd
│   │   └── save_system.gd
│   ├── grid/                      # 网格系统
│   │   ├── grid_manager.gd
│   │   └── tile_data.gd
│   ├── building/                  # 建筑系统
│   │   ├── building_manager.gd
│   │   ├── building_data.gd
│   │   └── building_placer.gd
│   ├── economy/                   # 经济系统
│   │   ├── resource_manager.gd
│   │   ├── resource_data.gd
│   │   ├── market_system.gd
│   │   └── trade_system.gd
│   ├── production/                # 生产链系统
│   │   ├── production_chain.gd
│   │   └── production_manager.gd
│   ├── quest/                     # 任务系统
│   │   ├── quest_manager.gd
│   │   └── quest_data.gd
│   ├── multiplayer/               # 多人系统
│   │   ├── network_manager.gd
│   │   └── sync_system.gd
│   ├── ui/                        # UI系统
│   │   ├── ui_manager.gd
│   │   ├── hud.gd
│   │   └── panels/
│   └── utils/                     # 工具类
│       ├── constants.gd
│       └── object_pool.gd
├── scenes/                        # 场景文件
│   ├── main_menu.tscn
│   ├── game_scene.tscn
│   ├── loading.tscn
│   └── ui/                        # UI场景
│       ├── hud.tscn
│       ├── build_panel.tscn
│       └── trade_panel.tscn
├── resources/                     # 资源文件
│   ├── buildings/                 # 建筑配置 (.tres)
│   ├── resources/                 # 资源配置 (.tres)
│   ├── quests/                    # 任务配置 (.tres)
│   └── production_chains/         # 生产链配置 (.tres)
├── models/                        # 3D模型
│   ├── buildings/
│   ├── environment/
│   └── characters/
├── materials/                     # 材质
├── textures/                      # 纹理
├── animations/                    # 动画
├── audio/                         # 音频
│   ├── music/
│   ├── sfx/
│   └── ambient/
└── addons/                        # 插件
```

---

## 核心架构模式

### 自动加载单例 (Autoload)

在Godot中，使用Autoload实现全局单例。在 `project.godot` 中配置：

```ini
[autoload]
EventSystem="*res://scripts/core/event_system.gd"
GameManager="*res://scripts/core/game_manager.gd"
ResourceManager="*res://scripts/economy/resource_manager.gd"
GridManager="*res://scripts/grid/grid_manager.gd"
BuildingManager="*res://scripts/building/building_manager.gd"
SaveSystem="*res://scripts/core/save_system.gd"
```

### 单例基类模式

```gdscript
# scripts/utils/singleton.gd
extends Node

static var _instance: Node

func _enter_tree() -> void:
    var script_name = get_script().resource_path.get_file().get_basename()
    if _instance != null:
        push_warning("Singleton '%s' already exists, removing duplicate." % script_name)
        queue_free()
        return
    _instance = self
```

---

## 事件系统

```gdscript
# scripts/core/event_system.gd
extends Node

# 事件表：事件名 -> 回调列表
var _event_table: Dictionary = {}

## 订阅事件
func subscribe(event_name: String, callback: Callable) -> void:
    if not _event_table.has(event_name):
        _event_table[event_name] = []
    
    if not _event_table[event_name].has(callback):
        _event_table[event_name].append(callback)

## 取消订阅事件
func unsubscribe(event_name: String, callback: Callable) -> void:
    if _event_table.has(event_name):
        _event_table[event_name].erase(callback)

## 发布事件
func publish(event_name: String, data = null) -> void:
    if _event_table.has(event_name):
        # 使用副本避免迭代中修改
        var handlers = _event_table[event_name].duplicate()
        for callback in handlers:
            if callback.is_valid():
                if data != null:
                    callback.call(data)
                else:
                    callback.call()
            else:
                push_warning("EventSystem: Invalid callback for event '%s'" % event_name)

## 清除所有事件
func clear_all() -> void:
    _event_table.clear()

## 清除指定事件
func clear_event(event_name: String) -> void:
    _event_table.erase(event_name)
```

---

## 游戏管理器

```gdscript
# scripts/core/game_manager.gd
extends Node

# 游戏状态枚举
enum GameState {
    MAIN_MENU,
    LOADING,
    PLAYING,
    PAUSED,
    BUILDING
}

# 游戏状态
var current_state: GameState = GameState.MAIN_MENU
var game_time: float = 0.0
var time_scale: float = 1.0

# 自动存档
var auto_save_enabled: bool = true
var auto_save_interval: float = 300.0  # 5分钟
var _auto_save_timer: float = 0.0

func _ready() -> void:
    Engine.max_fps = 60

func _process(delta: float) -> void:
    match current_state:
        GameState.PLAYING:
            _update_playing(delta)
        GameState.PAUSED:
            pass  # 暂停时不更新

## 游戏进行中的更新
func _update_playing(delta: float) -> void:
    game_time += delta * time_scale
    
    # 更新各个系统
    _update_systems(delta)
    
    # 自动存档
    if auto_save_enabled:
        _auto_save_timer += delta
        if _auto_save_timer >= auto_save_interval:
            _auto_save_timer = 0.0
            auto_save()

## 更新各个游戏系统
func _update_systems(delta: float) -> void:
    # 各系统通过 _process 自行更新
    pass

## 切换游戏状态
func change_state(new_state: GameState) -> void:
    var old_state = current_state
    current_state = new_state
    print("[GameManager] State changed: %s -> %s" % [GameState.keys()[old_state], GameState.keys()[new_state]])
    
    EventSystem.publish("game_state_changed", new_state)
    
    match new_state:
        GameState.PLAYING:
            Engine.time_scale = time_scale
        GameState.PAUSED:
            Engine.time_scale = 0.0
        GameState.MAIN_MENU:
            Engine.time_scale = 1.0

## 暂停游戏
func pause_game() -> void:
    if current_state == GameState.PLAYING:
        change_state(GameState.PAUSED)

## 恢复游戏
func resume_game() -> void:
    if current_state == GameState.PAUSED:
        change_state(GameState.PLAYING)

## 设置时间缩放
func set_time_scale(scale: float) -> void:
    time_scale = clamp(scale, 0.5, 3.0)
    if current_state == GameState.PLAYING:
        Engine.time_scale = time_scale

## 自动存档
func auto_save() -> void:
    print("[GameManager] Auto saving...")
    SaveSystem.auto_save()

## 开始新游戏
func start_new_game(city_name: String) -> void:
    print("[GameManager] Starting new game: %s" % city_name)
    game_time = 0.0
    ResourceManager.initialize()
    GridManager.initialize_grid()
    change_state(GameState.PLAYING)

## 加载游戏
func load_game(save_id: String) -> void:
    print("[GameManager] Loading game: %s" % save_id)
    SaveSystem.load_game(save_id)
    change_state(GameState.PLAYING)

## 保存游戏
func save_game(save_id: String = "") -> void:
    print("[GameManager] Saving game...")
    SaveSystem.save_game(save_id)
```

---

## 数据持久化方案

### 存储架构

```
本地存储 (JSON文件)              云端存储 (服务器)
┌─────────────────────┐         ┌─────────────────────┐
│  user://save/       │         │  玩家数据           │
│  ├── autosave.json  │ ←同步→  │  交易记录           │
│  ├── slot_1.json    │         │  排行榜             │
│  └── slot_2.json    │         └─────────────────────┘
└─────────────────────┘
```

### 数据序列化

```gdscript
# 存档数据结构
class SaveData:
    var save_version: String = "1.0.0"
    var save_time: int = 0
    var game_time: float = 0.0
    var city_name: String = ""
    var city_level: int = 1
    var population: int = 0
    
    var resources: Dictionary = {}
    var buildings: Array = []
    var researched_techs: Array = []
    var quest_data: Dictionary = {}
    var economy_data: Dictionary = {}
    
    func to_dict() -> Dictionary:
        return {
            "save_version": save_version,
            "save_time": save_time,
            "game_time": game_time,
            "city_name": city_name,
            "city_level": city_level,
            "population": population,
            "resources": resources,
            "buildings": buildings,
            "researched_techs": researched_techs,
            "quest_data": quest_data,
            "economy_data": economy_data
        }
    
    static func from_dict(data: Dictionary) -> SaveData:
        var save = SaveData.new()
        save.save_version = data.get("save_version", "1.0.0")
        save.save_time = data.get("save_time", 0)
        save.game_time = data.get("game_time", 0.0)
        save.city_name = data.get("city_name", "")
        save.city_level = data.get("city_level", 1)
        save.population = data.get("population", 0)
        save.resources = data.get("resources", {})
        save.buildings = data.get("buildings", [])
        save.researched_techs = data.get("researched_techs", [])
        save.quest_data = data.get("quest_data", {})
        save.economy_data = data.get("economy_data", {})
        return save
```

### 存档系统

```gdscript
# scripts/core/save_system.gd
extends Node

const SAVE_DIR = "user://save/"
const SAVE_PREFIX = "save_"
const MAX_SLOTS = 5

func _ready() -> void:
    # 确保存档目录存在
    if not DirAccess.dir_exists_absolute(SAVE_DIR):
        DirAccess.make_dir_recursive_absolute(SAVE_DIR)

## 保存游戏
func save_game(save_id: String = "autosave") -> bool:
    var save_data = _create_save_data()
    var json_string = JSON.stringify(save_data.to_dict(), "\t")
    var file_path = SAVE_DIR + SAVE_PREFIX + save_id + ".json"
    
    var file = FileAccess.open(file_path, FileAccess.WRITE)
    if file:
        file.store_string(json_string)
        file.close()
        print("[SaveSystem] Game saved to: %s" % file_path)
        return true
    else:
        push_error("[SaveSystem] Failed to save game: %s" % file_path)
        return false

## 自动存档
func auto_save() -> void:
    save_game("autosave")

## 加载游戏
func load_game(save_id: String) -> bool:
    var file_path = SAVE_DIR + SAVE_PREFIX + save_id + ".json"
    
    if not FileAccess.file_exists(file_path):
        push_warning("[SaveSystem] Save file not found: %s" % file_path)
        return false
    
    var file = FileAccess.open(file_path, FileAccess.READ)
    if file:
        var json_string = file.get_as_text()
        file.close()
        
        var json = JSON.new()
        var error = json.parse(json_string)
        if error == OK:
            var save_data = SaveData.from_dict(json.data)
            _apply_save_data(save_data)
            print("[SaveSystem] Game loaded from: %s" % file_path)
            return true
        else:
            push_error("[SaveSystem] Failed to parse save file")
            return false
    else:
        push_error("[SaveSystem] Failed to open save file")
        return false

## 删除存档
func delete_save(save_id: String) -> bool:
    var file_path = SAVE_DIR + SAVE_PREFIX + save_id + ".json"
    
    if FileAccess.file_exists(file_path):
        DirAccess.remove_absolute(file_path)
        print("[SaveSystem] Save deleted: %s" % file_path)
        return true
    return false

## 获取所有存档信息
func get_all_saves() -> Array:
    var saves = []
    var dir = DirAccess.open(SAVE_DIR)
    
    if dir:
        dir.list_dir_begin()
        var file_name = dir.get_next()
        
        while file_name != "":
            if file_name.begins_with(SAVE_PREFIX) and file_name.ends_with(".json"):
                var save_info = _get_save_info(SAVE_DIR + file_name)
                if save_info:
                    saves.append(save_info)
            file_name = dir.get_next()
        
        dir.list_dir_end()
    
    # 按保存时间排序
    saves.sort_custom(func(a, b): return a.save_time > b.save_time)
    return saves

## 检查存档是否存在
func save_exists(save_id: String) -> bool:
    var file_path = SAVE_DIR + SAVE_PREFIX + save_id + ".json"
    return FileAccess.file_exists(file_path)

## 创建存档数据
func _create_save_data() -> SaveData:
    var data = SaveData.new()
    data.save_time = int(Time.get_unix_time_from_system())
    data.game_time = GameManager.game_time
    data.city_name = "My City"  # TODO: 从GameManager获取
    data.city_level = 1  # TODO: 从GameManager获取
    
    # 资源数据
    if ResourceManager:
        data.resources = ResourceManager.get_all_resources_dict()
    
    # 建筑数据
    if BuildingManager:
        data.buildings = BuildingManager.get_all_buildings_array()
    
    # 网格数据
    if GridManager:
        data.resources["_grid"] = GridManager.get_grid_save_data()
    
    return data

## 应用存档数据
func _apply_save_data(save_data: SaveData) -> void:
    GameManager.game_time = save_data.game_time
    
    if ResourceManager:
        ResourceManager.load_from_dict(save_data.resources)
    
    if BuildingManager:
        BuildingManager.load_from_array(save_data.buildings)

## 获取存档信息
func _get_save_info(file_path: String) -> Dictionary:
    var file = FileAccess.open(file_path, FileAccess.READ)
    if file:
        var json_string = file.get_as_text()
        file.close()
        
        var json = JSON.new()
        if json.parse(json_string) == OK:
            return {
                "save_id": file_path.get_file().trim_prefix(SAVE_PREFIX).trim_suffix(".json"),
                "city_name": json.data.get("city_name", "Unknown"),
                "city_level": json.data.get("city_level", 1),
                "game_time": json.data.get("game_time", 0.0),
                "save_time": json.data.get("save_time", 0)
            }
    return {}
```

---

## 网络架构

### 网络层设计

```
┌─────────────────────────────────────────────────────────┐
│                     游戏逻辑层                          │
├─────────────────────────────────────────────────────────┤
│                     网络管理层                          │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐   │
│  │ HTTPReq │  │WebSocket│  │ ENet    │  │  CDN    │   │
│  └─────────┘  └─────────┘  └─────────┘  └─────────┘   │
├─────────────────────────────────────────────────────────┤
│                     Godot网络层                         │
│  ┌─────────────────────────────────────────────────┐   │
│  │     HTTPRequest / WebSocketPeer / ENetMultiplayer│   │
│  └─────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────┘
```

### 网络管理器

```gdscript
# scripts/multiplayer/network_manager.gd
extends Node

const API_BASE = "https://api.cityinpalm.com/v1"
const WS_URL = "wss://ws.cityinpalm.com"

var _http_request: HTTPRequest
var _ws_client: WebSocketPeer

signal trade_offer_received(data: Dictionary)
signal market_update(data: Dictionary)
signal notification(data: Dictionary)

func _ready() -> void:
    _http_request = HTTPRequest.new()
    add_child(_http_request)
    
    _ws_client = WebSocketPeer.new()

func _process(delta: float) -> void:
    if _ws_client:
        _ws_client.poll()
        
        while _ws_client.get_available_packet_count():
            var packet = _ws_client.get_packet()
            var json = JSON.new()
            if json.parse(packet.get_string_from_utf8()) == OK:
                _handle_ws_message(json.data)

## GET请求
func get_request(endpoint: String) -> Dictionary:
    var url = API_BASE + endpoint
    var error = _http_request.request(url, [], HTTPClient.METHOD_GET)
    
    if error != OK:
        push_error("HTTP GET failed: %s" % error)
        return {}
    
    var response = await _http_request.request_completed
    var result = response[0]
    var body = response[3]
    
    if result == HTTPRequest.RESULT_SUCCESS:
        var json = JSON.new()
        if json.parse(body.get_string_from_utf8()) == OK:
            return json.data
    
    return {}

## POST请求
func post_request(endpoint: String, data: Dictionary) -> Dictionary:
    var url = API_BASE + endpoint
    var json_string = JSON.stringify(data)
    var headers = ["Content-Type: application/json"]
    var error = _http_request.request(url, headers, HTTPClient.METHOD_POST, json_string)
    
    if error != OK:
        push_error("HTTP POST failed: %s" % error)
        return {}
    
    var response = await _http_request.request_completed
    var result = response[0]
    var body = response[3]
    
    if result == HTTPRequest.RESULT_SUCCESS:
        var json = JSON.new()
        if json.parse(body.get_string_from_utf8()) == OK:
            return json.data
    
    return {}

## 连接WebSocket
func connect_websocket() -> void:
    var error = _ws_client.connect_to_url(WS_URL)
    if error != OK:
        push_error("WebSocket connection failed: %s" % error)

## 处理WebSocket消息
func _handle_ws_message(data: Dictionary) -> void:
    var msg_type = data.get("type", "")
    var payload = data.get("payload", {})
    
    match msg_type:
        "trade_offer":
            trade_offer_received.emit(payload)
            EventSystem.publish("trade_offer_received", payload)
        "market_update":
            market_update.emit(payload)
            EventSystem.publish("market_update", payload)
        "notification":
            notification.emit(payload)
            EventSystem.publish("notification", payload)
```

---

## 跨平台适配策略

### 输入适配

```gdscript
# scripts/utils/input_manager.gd
extends Node

func get_world_position(camera: Camera3D) -> Vector3:
    var viewport = camera.get_viewport()
    var mouse_pos = viewport.get_mouse_position()
    var ray_origin = camera.project_ray_origin(mouse_pos)
    var ray_direction = camera.project_ray_normal(mouse_pos)
    
    var space_state = camera.get_world_3d().direct_space_state
    var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 1000)
    var result = space_state.intersect_ray(query)
    
    if result:
        return result.position
    return Vector3.ZERO

func is_confirm_pressed() -> bool:
    # 支持鼠标和触屏
    if Input.is_action_just_pressed("confirm"):
        return true
    if Input.is_action_just_pressed("touch"):
        return true
    return false

func get_zoom_input() -> float:
    # 鼠标滚轮
    if Input.is_action_just_pressed("zoom_in"):
        return 1.0
    if Input.is_action_just_pressed("zoom_out"):
        return -1.0
    
    # 触屏缩放（需要额外处理）
    return 0.0
```

### 平台检测

```gdscript
# scripts/utils/platform_utils.gd
extends Node

enum Platform {
    WINDOWS,
    LINUX,
    MACOS,
    IOS,
    ANDROID,
    WEB
}

static func get_platform() -> Platform:
    var os_name = OS.get_name()
    match os_name:
        "Windows":
            return Platform.WINDOWS
        "Linux":
            return Platform.LINUX
        "macOS":
            return Platform.MACOS
        "iOS":
            return Platform.IOS
        "Android":
            return Platform.ANDROID
        "Web":
            return Platform.WEB
    return Platform.WINDOWS

static func is_mobile() -> bool:
    var platform = get_platform()
    return platform == Platform.IOS or platform == Platform.ANDROID

static func is_desktop() -> bool:
    var platform = get_platform()
    return platform in [Platform.WINDOWS, Platform.LINUX, Platform.MACOS]
```

---

## 性能优化方案

### 对象池

```gdscript
# scripts/utils/object_pool.gd
extends Node

var _pool: Array[Node] = []
var _prefab: PackedScene
var _parent: Node

func _init(prefab: PackedScene, initial_size: int, parent: Node = null) -> void:
    _prefab = prefab
    _parent = parent
    
    for i in range(initial_size):
        var obj = _prefab.instantiate()
        if _parent:
            _parent.add_child(obj)
        else:
            add_child(obj)
        obj.visible = false
        _pool.append(obj)

func get_object() -> Node:
    var obj: Node
    if _pool.size() > 0:
        obj = _pool.pop_back()
    else:
        obj = _prefab.instantiate()
        if _parent:
            _parent.add_child(obj)
        else:
            add_child(obj)
    
    obj.visible = true
    return obj

func return_object(obj: Node) -> void:
    obj.visible = false
    _pool.append(obj)
```

### LOD系统

```gdscript
# scripts/utils/lod_system.gd
extends Node3D

@export var lod_models: Array[Node3D] = []
@export var lod_distances: Array[float] = []

var _camera: Camera3D

func _ready() -> void:
    _camera = get_viewport().get_camera_3d()

func _process(delta: float) -> void:
    if not _camera:
        return
    
    var distance = global_position.distance_to(_camera.global_position)
    
    for i in range(lod_models.size()):
        if i < lod_distances.size():
            lod_models[i].visible = distance < lod_distances[i]
        else:
            lod_models[i].visible = i == lod_models.size() - 1
```

---

## 资源配置系统

### 使用Resource类

```gdscript
# scripts/building/building_data.gd
class_name BuildingData
extends Resource

@export var id: String = ""
@export var building_name: String = ""
@export var description: String = ""
@export var category: BuildingCategory = BuildingCategory.RESIDENTIAL
@export var size: BuildingSize = BuildingSize.SMALL
@export var icon: Texture2D
@export var prefab: PackedScene

@export var build_cost: Array[Dictionary] = []
@export var build_time: float = 0.0

@export var required_city_level: int = 1
@export var required_technologies: Array[String] = []

@export var max_workers: int = 0
@export var maintenance_cost: float = 0.0

@export var input_resources: Array[Dictionary] = []
@export var output_resources: Array[Dictionary] = []

enum BuildingCategory {
    RESIDENTIAL,
    COMMERCIAL,
    INDUSTRIAL,
    SERVICE,
    INFRASTRUCTURE,
    SPECIAL
}

enum BuildingSize {
    SMALL,
    MEDIUM,
    LARGE,
    HUGE
}
```

### 使用 .tres 文件配置

```
# resources/buildings/woodcutter.tres
[gd_resource type="Resource" script_class="BuildingData" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/building/building_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = "woodcutter"
building_name = "伐木场"
description = "砍伐木材的基础建筑"
category = 2
size = 0
build_time = 5.0
max_workers = 4
output_resources = [{"resource_id": "wood", "amount": 10}]
```

---

## 插件推荐

### 必需插件

| 插件用途 | 推荐插件 | 说明 |
|---------|---------|------|
| UI框架 | Godot内置 | Control节点系统 |
| 3D资源 | glTF 2.0 | Godot原生支持 |
| 音频 | Godot内置 | AudioStreamPlayer |
| 网络 | Godot内置 | HTTPRequest, WebSocketPeer |

### 可选插件

| 插件用途 | 推荐插件 | 说明 |
|---------|---------|------|
| 地形 | Terrain3D | 高级地形系统 |
| 植被 | MultiMeshInstance3D | 大量植被渲染 |
| 水体 | Waterways | 水体渲染 |
| 后处理 | Godot内置 | WorldEnvironment |
| 广告 | AdMob Plugin | 移动端广告 |
| 内购 | Godot Google Play Billing | Android内购 |
