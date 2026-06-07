# 07 - UI/UX 设计

## 设计原则

### 核心原则

1. **直观易用**: 新手玩家能快速上手
2. **信息清晰**: 重要信息一目了然
3. **操作高效**: 减少重复操作步骤
4. **跨平台一致**: 保持各平台体验一致
5. **美观写实**: 符合3D写实风格

### 设计风格

- **色彩方案**: 以自然色为主，城市建造用暖色调，工业用冷色调
- **字体**: 主标题用衬线字体，正文用无衬线字体
- **图标**: 写实风格图标，清晰表意
- **动画**: 流畅的过渡动画，增强反馈感

---

## 主界面布局

### PC端布局

```
┌─────────────────────────────────────────────────────────────┐
│  [菜单]  方寸天地    [等级] [金币] [钻石]    [设置] [通知] │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│                         3D 游戏视图                         │
│                                                             │
│                                                             │
├─────────────┬───────────────────────────────────────────────┤
│  建筑列表   │              操作面板                         │
│  ┌───────┐  │  [建造] [升级] [拆除] [移动]                 │
│  │ 住宅  │  │                                               │
│  │ 商业  │  │  选中建筑信息                                 │
│  │ 工业  │  │  ┌─────────────────────────────────────┐     │
│  │ 服务  │  │  │ 名称: 伐木场                         │     │
│  │ 基础  │  │  │ 等级: Lv.3                           │     │
│  │ 特殊  │  │  │ 效率: 85%                            │     │
│  └───────┘  │  │ 工人: 3/4                            │     │
│             │  │ 产出: 木材 ×15/小时                   │     │
│             │  └─────────────────────────────────────┘     │
├─────────────┴───────────────────────────────────────────────┤
│  [任务] [交易] [市场] [联盟] [成就] [科技]                 │
└─────────────────────────────────────────────────────────────┘
```

### 移动端布局

```
┌─────────────────────┐
│ [≡] 方寸天地 [通知] │
├─────────────────────┤
│                     │
│   3D 游戏视图       │
│                     │
│                     │
├─────────────────────┤
│ 资源栏              │
│ 🪙 12,500  💎 50   │
├─────────────────────┤
│                     │
│  [建造] [交易] [任务]│
│  [市场] [联盟] [更多]│
└─────────────────────┘
```

---

## 建造模式UI

### 建造流程

```
点击建造按钮 → 选择建筑类型 → 选择具体建筑 → 放置到地图 → 确认建造
```

### 建筑选择界面

```
┌─────────────────────────────────────────┐
│  建造模式                    [关闭] [X] │
├─────────────────────────────────────────┤
│  分类: [住宅] [商业] [工业] [服务] [基础]│
├─────────────────────────────────────────┤
│                                         │
│  ┌──────┐  ┌──────┐  ┌──────┐          │
│  │ 🏠   │  │ 🏠   │  │ 🏠   │          │
│  │木屋  │  │石屋  │  │公寓  │          │
│  │成本: │  │成本: │  │成本: │          │
│  │20木  │  │30石  │  │100石 │          │
│  └──────┘  └──────┘  └──────┘          │
│                                         │
│  ┌──────┐  ┌──────┐  ┌──────┐          │
│  │ 🏠   │  │ 🏠   │  │ 🔒   │          │
│  │高级  │  │豪华  │  │???   │          │
│  │公寓  │  │住宅  │  │未解锁│          │
│  └──────┘  └──────┘  └──────┘          │
└─────────────────────────────────────────┘
```

### 放置预览

```
┌─────────────────────────────────────────┐
│                                         │
│        ┌───┬───┬───┐                    │
│        │   │   │   │                    │
│        ├───┼───┼───┤                    │
│        │   │ 🏗│   │  ← 建筑预览       │
│        ├───┼───┼───┤    (绿色=可放置    │
│        │   │   │   │     红色=不可放置) │
│        └───┴───┴───┘                    │
│                                         │
│  [取消]              [确认建造]         │
└─────────────────────────────────────────┘
```

---

## 资源面板UI

### 资源显示

```
┌─────────────────────────────────────────┐
│  资源面板                               │
├─────────────────────────────────────────┤
│  基础资源:                              │
│  🪵 木材: 1,250/2,000  ████████░░ 80%  │
│  🪨 石材: 850/1,500   ██████░░░░ 56%   │
│  ⛏️ 铁矿: 420/1,000   ████░░░░░░ 42%   │
│  🌾 食物: 2,100/3,000 █████████░ 70%   │
│  💧 水:   1,800/2,500 ████████░░ 72%   │
│  ⚡ 能源: 950/1,200   ████████░░ 79%   │
├─────────────────────────────────────────┤
│  加工资源:                              │
│  🔩 钢材: 180/500    ███░░░░░░░ 36%    │
│  🪵 木材加工品: 320  ██████░░░░ 64%    │
│  🧵 布料: 95/200     ████░░░░░░ 47%    │
└─────────────────────────────────────────┘
```

---

## 交易界面UI

### 交易中心

```
┌─────────────────────────────────────────┐
│  交易中心                    [我的交易] │
├─────────────────────────────────────────┤
│  [城市间交易]  [全局交易所]             │
├─────────────────────────────────────────┤
│                                         │
│  发起交易                               │
│  ┌─────────────────────────────────────┐│
│  │ 交易对象: [选择玩家...        ▼]   ││
│  │                                     ││
│  │ 我提供:            我请求:          ││
│  │ ┌─────────┐       ┌─────────┐      ││
│  │ │🪵 木材  │  →→→  │⛏️ 铁矿  │      ││
│  │ │ ×100    │       │ ×50     │      ││
│  │ └─────────┘       └─────────┘      ││
│  │                                     ││
│  │ 留言: [请输入交易留言...      ]     ││
│  │                                     ││
│  │ [取消]              [发送交易请求]  ││
│  └─────────────────────────────────────┘│
└─────────────────────────────────────────┘
```

### 全局交易所

```
┌─────────────────────────────────────────┐
│  全局交易所                    [我的订单]│
├─────────────────────────────────────────┤
│  资源: [木材 ▼]  价格: [当前: 15金]    │
├─────────────────────────────────────────┤
│                                         │
│  卖单 (Sell Orders)                     │
│  ┌─────────────────────────────────────┐│
│  │ 数量    单价    总价    操作        ││
│  │ 500     14.5    7,250  [购买]      ││
│  │ 200     15.0    3,000  [购买]      ││
│  │ 1,000   15.5    15,500 [购买]      ││
│  └─────────────────────────────────────┘│
│                                         │
│  买单 (Buy Orders)                      │
│  ┌─────────────────────────────────────┐│
│  │ 数量    单价    总价    操作        ││
│  │ 300     14.0    4,200  [出售]      ││
│  │ 800     13.5    10,800 [出售]      ││
│  └─────────────────────────────────────┘│
│                                         │
│  我的挂单:                              │
│  数量: [____] 单价: [____] [挂买单/卖单]│
└─────────────────────────────────────────┘
```

---

## 任务界面UI

### 任务列表

```
┌─────────────────────────────────────────┐
│  任务中心                               │
├─────────────────────────────────────────┤
│  [主线任务] [支线任务] [每日] [每周]    │
├─────────────────────────────────────────┤
│                                         │
│  主线任务                               │
│  ┌─────────────────────────────────────┐│
│  │ ● 工业革命 (第二幕)               ││
│  │   发展加工制造业                    ││
│  │   ■■■■□□□□□□ 40%                  ││
│  │   • 研究高炉技术 ✓                 ││
│  │   • 建造钢铁厂 (0/1)              ││
│  │   • 生产钢材 (0/50)               ││
│  │   [查看详情]                       ││
│  └─────────────────────────────────────┘│
│                                         │
│  ┌─────────────────────────────────────┐│
│  │ ○ 繁荣之路 (第二幕)               ││
│  │   人口达到500人                    ││
│  │   ■□□□□□□□□□ 10%                  ││
│  │   [查看详情]                       ││
│  └─────────────────────────────────────┘│
└─────────────────────────────────────────┘
```

---

## 科技树界面UI

```
┌─────────────────────────────────────────┐
│  科技树                                 │
├─────────────────────────────────────────┤
│  [农业] [采矿] [制造] [商业] [基建]     │
├─────────────────────────────────────────┤
│                                         │
│            ┌─────────┐                  │
│            │基础农业 │ ← 已研究        │
│            └────┬────┘                  │
│                 │                       │
│         ┌───────┴───────┐               │
│         ▼               ▼               │
│    ┌─────────┐    ┌─────────┐           │
│    │灌溉技术 │    │轮作技术 │           │
│    │ 研究中  │    │ 未解锁  │           │
│    │ 60%     │    │         │           │
│    └─────────┘    └─────────┘           │
│                                         │
│  当前研究: 灌溉技术                     │
│  进度: ████████░░ 60%                   │
│  预计完成: 2小时30分                     │
│  [取消研究]                             │
└─────────────────────────────────────────┘
```

---

## 移动端适配

### 触屏操作

```gdscript
class_name TouchControls
extends Node

@export var camera: Camera3D
@export var drag_speed: float = 0.08
@export var min_zoom: float = 10.0
@export var max_zoom: float = 200.0

# 单指拖动 - 移动视角
func on_single_touch_drag(delta: Vector2) -> void:
	camera.global_position += Vector3(-delta.x, 0.0, -delta.y) * drag_speed

# 双指缩放 - 缩放视角
func on_pinch(scale_factor: float) -> void:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		camera.size = clampf(camera.size / scale_factor, min_zoom, max_zoom)
	else:
		camera.fov = clampf(camera.fov / scale_factor, 25.0, 75.0)

# 双指旋转 - 旋转视角
func on_two_finger_rotate(angle_degrees: float) -> void:
	camera.rotate_y(deg_to_rad(angle_degrees))

# 点击 - 选择/放置
func on_tap(position: Vector2) -> void:
	var origin := camera.project_ray_origin(position)
	var direction := camera.project_ray_normal(position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 1000.0)
	var result := camera.get_world_3d().direct_space_state.intersect_ray(query)

	if result:
		_select_object(result.collider)

# 长按 - 显示信息
func on_long_press(position: Vector2) -> void:
	_show_info_panel(position)
```

### UI缩放适配

```gdscript
class_name UIAdapter
extends Control

@export var top_panel: Control
@export var bottom_panel: Control

# 根据屏幕尺寸调整UI
func adapt_ui() -> void:
	var screen_size := get_viewport_rect().size
	var screen_ratio := screen_size.x / screen_size.y

	if screen_ratio < 0.6: # 窄屏手机
		_apply_mobile_layout()
	elif screen_ratio < 0.8: # 宽屏手机/小平板
		_apply_tablet_layout()
	else: # 平板/PC
		_apply_desktop_layout()

# 安全区域适配
func apply_safe_area() -> void:
	var safe_area := DisplayServer.get_display_safe_area()
	var screen_size := Vector2(DisplayServer.screen_get_size())

	# 调整UI元素位置
	if top_panel:
		top_panel.offset_top = safe_area.position.y
	if bottom_panel:
		bottom_panel.offset_bottom = -(screen_size.y - safe_area.end.y)
```

---

## 动画与反馈

### UI动画类型

```gdscript
class_name UIAnimations
extends Node

# 淡入淡出
func fade_in(control: CanvasItem, duration: float) -> Tween:
	control.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(control, "modulate:a", 1.0, duration)
	return tween

# 滑入滑出
func slide_in(panel: Control, target_pos: Vector2, duration: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(panel, "position", target_pos, duration)
	return tween

# 弹出效果
func pop_in(target: Control, duration: float) -> Tween:
	var original_scale := target.scale
	target.scale = Vector2.ZERO

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", original_scale, duration)
	return tween
```

### 操作反馈

```gdscript
class_name FeedbackSystem
extends Node

@export var audio_player: AudioStreamPlayer
@export var floating_text_scene: PackedScene

# 震动反馈（移动端）
func haptic_feedback(type: HapticType) -> void:
	if not OS.has_feature("mobile"):
		return

	match type:
		HapticType.LIGHT:
			Input.vibrate_handheld(30, 0.25) # 轻微震动
		HapticType.MEDIUM:
			Input.vibrate_handheld(60, 0.5)
		HapticType.HEAVY:
			Input.vibrate_handheld(100, 0.8)

# 音效反馈
func play_sound(type: SoundType) -> void:
	audio_player.stream = _get_sound_stream(type)
	audio_player.play()

# 视觉反馈
func show_floating_text(world_pos: Vector3, text: String, color: Color) -> void:
	var text_node := floating_text_scene.instantiate()
	add_child(text_node)
	text_node.global_position = world_pos
	text_node.text = text
	text_node.modulate = color

	# 淡出动画
	var tween := create_tween()
	tween.tween_property(text_node, "modulate:a", 0.0, 0.6)
	tween.tween_callback(text_node.queue_free)
```

---

## 通知与提示

### 通知类型

```gdscript
enum NotificationStyle {
	TOAST,   # 短暂提示（3秒自动消失）
	BANNER,  # 横幅提示（可点击展开）
	MODAL,   # 模态弹窗（需要确认）
	PUSH     # 推送通知（应用外）
}
```

### 通知UI

```
┌─────────────────────────────────────────┐
│  🎉 任务完成！                          │
│  "工业革命"已完成，奖励已发放          │
│  [查看奖励]                    [关闭]   │
└─────────────────────────────────────────┘
```
