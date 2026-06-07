# 05 - 任务与剧情系统

## 任务系统概述

任务系统是引导玩家游戏进程、提供目标感和成就感的核心机制。分为三个层级：
1. **主线任务**: 推动城市发展的核心剧情
2. **支线任务**: 提供额外挑战和奖励
3. **成就系统**: 记录玩家里程碑

---

## 主线任务系统

### 主线剧情框架

主线任务围绕城市发展展开，从一个小镇发展为繁荣都市的故事：

```
第一幕：起源
  └── 建立第一个定居点

第二幕：发展
  └── 发展工业与商业

第三幕：扩张
  └── 扩展城市边界

第四幕：繁荣
  └── 建立贸易网络

第五幕：传奇
  └── 成为区域中心
```

### 主线任务示例

#### 第一幕：起源

```gdscript
var main_quests_act_1: Array[Dictionary] = [
	{
		"id": "mq_001",
		"name": "新的开始",
		"description": "建立你的第一个定居点",
		"type": QuestType.MAIN,
		"act": 1,
		"chapter": 1,
		"objectives": [
			{
				"type": ObjectiveType.BUILD,
				"target_id": "town_hall",
				"quantity": 1,
				"description": "建造市政厅"
			},
			{
				"type": ObjectiveType.BUILD,
				"target_id": "house",
				"quantity": 5,
				"description": "建造5栋住宅"
			},
			{
				"type": ObjectiveType.POPULATION,
				"quantity": 20,
				"description": "人口达到20人"
			}
		],
		"rewards": {
			"experience": 100,
			"resources": {
				"wood": 50,
				"stone": 30
			},
			"unlocked_buildings": ["farm", "lumber_mill"]
		},
		"next_quest_id": "mq_002"
	},
	{
		"id": "mq_002",
		"name": "自给自足",
		"description": "建立基础资源生产",
		"type": QuestType.MAIN,
		"act": 1,
		"chapter": 2,
		"objectives": [
			{
				"type": ObjectiveType.BUILD,
				"target_id": "farm",
				"quantity": 2,
				"description": "建造2个农场"
			},
			{
				"type": ObjectiveType.BUILD,
				"target_id": "lumber_mill",
				"quantity": 1,
				"description": "建造1个伐木场"
			},
			{
				"type": ObjectiveType.RESOURCE,
				"target_id": "food",
				"quantity": 100,
				"description": "粮食储量达到100"
			}
		],
		"rewards": {
			"experience": 150,
			"unlocked_tech": ["irrigation"]
		},
		"next_quest_id": "mq_003"
	}
]
```

#### 第二幕：发展

```gdscript
var main_quests_act_2: Array[Dictionary] = [
	{
		"id": "mq_010",
		"name": "工业革命",
		"description": "发展加工制造业",
		"type": QuestType.MAIN,
		"act": 2,
		"chapter": 1,
		"objectives": [
			{
				"type": ObjectiveType.TECH,
				"target_id": "blast_furnace",
				"description": "研究高炉技术"
			},
			{
				"type": ObjectiveType.BUILD,
				"target_id": "steel_mill",
				"quantity": 1,
				"description": "建造钢铁厂"
			},
			{
				"type": ObjectiveType.PRODUCE,
				"target_id": "steel",
				"quantity": 50,
				"description": "生产50单位钢材"
			}
		],
		"rewards": {
			"experience": 300,
			"unlocked_buildings": ["furniture_factory", "textile_mill"]
		}
	}
]
```

---

## 支线任务系统

### 支线任务类型

```gdscript
enum SideQuestType {
	COLLECTION,     # 收集类
	CONSTRUCTION,   # 建造类
	PRODUCTION,     # 生产类
	TRADE,          # 交易类
	EXPLORATION,    # 探索类
	CHALLENGE,      # 挑战类
	DAILY,          # 每日任务
	WEEKLY          # 每周任务
}
```

### 支线任务示例

#### 收集类任务

```gdscript
var collection_quests: Array[Dictionary] = [
	{
		"id": "sq_collect_001",
		"name": "木材商人",
		"description": "收集1000单位木材",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.COLLECTION,
		"objectives": [
			{
				"type": ObjectiveType.COLLECT,
				"target_id": "wood",
				"quantity": 1000,
				"description": "收集1000木材"
			}
		],
		"rewards": {
			"gold": 500,
			"experience": 100
		}
	}
]
```

#### 交易类任务

```gdscript
var trade_quests: Array[Dictionary] = [
	{
		"id": "sq_trade_001",
		"name": "初次交易",
		"description": "完成你的第一笔玩家交易",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.TRADE,
		"objectives": [
			{
				"type": ObjectiveType.TRADE,
				"quantity": 1,
				"description": "完成1次玩家交易"
			}
		],
		"rewards": {
			"gold": 200,
			"experience": 50,
			"unlocked_feature": "exchange_access"
		}
	},
	{
		"id": "sq_trade_002",
		"name": "交易达人",
		"description": "累计完成100次交易",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.TRADE,
		"objectives": [
			{
				"type": ObjectiveType.TRADE,
				"quantity": 100,
				"description": "完成100次交易"
			},
			{
				"type": ObjectiveType.TRADE_VOLUME,
				"quantity": 10000,
				"description": "交易总额达到10000金币"
			}
		],
		"rewards": {
			"gold": 2000,
			"experience": 500,
			"title": "交易大师"
		}
	}
]
```

#### 建造类任务

```gdscript
var construction_quests: Array[Dictionary] = [
	{
		"id": "sq_build_001",
		"name": "城市规划师",
		"description": "建造50栋建筑",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.CONSTRUCTION,
		"objectives": [
			{
				"type": ObjectiveType.TOTAL_BUILDINGS,
				"quantity": 50,
				"description": "建造50栋建筑"
			}
		],
		"rewards": {
			"gold": 1000,
			"experience": 200,
			"unlocked_building": "monument"
		}
	}
]
```

### 每日/每周任务

```gdscript
var daily_quests: Array[Dictionary] = [
	{
		"id": "daily_001",
		"name": "每日收获",
		"description": "收集任意资源100单位",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.DAILY,
		"reset_seconds": 24 * 60 * 60,
		"objectives": [
			{
				"type": ObjectiveType.COLLECT_ANY,
				"quantity": 100,
				"description": "收集任意资源100单位"
			}
		],
		"rewards": {
			"gold": 100,
			"experience": 50
		}
	},
	{
		"id": "daily_002",
		"name": "市场交易",
		"description": "在交易所完成3次交易",
		"type": QuestType.SIDE,
		"side_type": SideQuestType.DAILY,
		"reset_seconds": 24 * 60 * 60,
		"objectives": [
			{
				"type": ObjectiveType.EXCHANGE_TRADE,
				"quantity": 3,
				"description": "完成3次交易所交易"
			}
		],
		"rewards": {
			"gold": 150,
			"experience": 75
		}
	}
]
```

---

## 成就系统

### 成就分类

```gdscript
enum AchievementCategory {
	BUILDING,     # 建造类
	POPULATION,   # 人口类
	ECONOMY,      # 经济类
	TRADE,        # 交易类
	TECHNOLOGY,   # 科技类
	EXPLORATION,  # 探索类
	SPECIAL       # 特殊成就
}
```

### 成就列表

```gdscript
var achievements: Array[Dictionary] = [
	# 建造类
	{
		"id": "ach_build_001",
		"name": "第一个家",
		"description": "建造第一栋住宅",
		"category": AchievementCategory.BUILDING,
		"condition": {
			"type": AchievementConditionType.TOTAL_BUILDINGS,
			"category": "residential",
			"value": 1
		},
		"reward": {"experience": 50, "title": "城市建设者"}
	},
	{
		"id": "ach_build_002",
		"name": "城市崛起",
		"description": "建造100栋建筑",
		"category": AchievementCategory.BUILDING,
		"condition": {
			"type": AchievementConditionType.TOTAL_BUILDINGS,
			"value": 100
		},
		"reward": {"experience": 500, "title": "建筑大师"}
	},

	# 经济类
	{
		"id": "ach_econ_001",
		"name": "小有积蓄",
		"description": "金币达到10000",
		"category": AchievementCategory.ECONOMY,
		"condition": {
			"type": AchievementConditionType.GOLD_ACCUMULATED,
			"value": 10000
		},
		"reward": {"experience": 200, "gold": 1000}
	},
	{
		"id": "ach_econ_002",
		"name": "百万富翁",
		"description": "金币达到1000000",
		"category": AchievementCategory.ECONOMY,
		"condition": {
			"type": AchievementConditionType.GOLD_ACCUMULATED,
			"value": 1000000
		},
		"reward": {"experience": 2000, "title": "商业巨头"}
	},

	# 交易类
	{
		"id": "ach_trade_001",
		"name": "初次交易",
		"description": "完成第一次玩家交易",
		"category": AchievementCategory.TRADE,
		"condition": {
			"type": AchievementConditionType.TOTAL_TRADES,
			"value": 1
		},
		"reward": {"experience": 100}
	},
	{
		"id": "ach_trade_002",
		"name": "交易大亨",
		"description": "完成1000次交易",
		"category": AchievementCategory.TRADE,
		"condition": {
			"type": AchievementConditionType.TOTAL_TRADES,
			"value": 1000
		},
		"reward": {"experience": 1000, "title": "交易大亨"}
	},

	# 科技类
	{
		"id": "ach_tech_001",
		"name": "科技先驱",
		"description": "研究第一个科技",
		"category": AchievementCategory.TECHNOLOGY,
		"condition": {
			"type": AchievementConditionType.TECH_RESEARCHED,
			"value": 1
		},
		"reward": {"experience": 100}
	},
	{
		"id": "ach_tech_002",
		"name": "科技大师",
		"description": "研究所有科技",
		"category": AchievementCategory.TECHNOLOGY,
		"condition": {
			"type": AchievementConditionType.TECH_RESEARCHED,
			"value": -1 # -1 表示全部
		},
		"reward": {"experience": 5000, "title": "科技大师"}
	}
]
```

---

## 任务管理器

```gdscript
class_name QuestManager
extends Node

var active_quests: Array[Quest] = []
var completed_quests: Array[Quest] = []
var quest_progress: Dictionary = {}

func accept_quest(quest: Quest) -> void:
	if can_accept_quest(quest):
		active_quests.append(quest)
		quest_progress[quest.id] = QuestProgress.new(quest)

func update_progress(quest_id: StringName, type: ObjectiveType, target_id: StringName, amount: int) -> void:
	if not quest_progress.has(quest_id):
		return

	var progress: QuestProgress = quest_progress[quest_id]
	for objective in progress.objectives:
		if objective.type == type and objective.target_id == target_id:
			objective.current += amount
			if objective.current >= objective.required:
				objective.is_complete = true

	if progress.all_objectives_complete():
		complete_quest(quest_id)

func complete_quest(quest_id: StringName) -> void:
	var quest := _get_active_quest(quest_id)
	if quest == null:
		return

	give_rewards(quest.rewards)
	active_quests.erase(quest)
	completed_quests.append(quest)

	# 解锁下一个任务
	if not quest.next_quest_id.is_empty():
		var next_quest := get_quest_by_id(quest.next_quest_id)
		if next_quest != null:
			accept_quest(next_quest)

func _get_active_quest(quest_id: StringName) -> Quest:
	for quest in active_quests:
		if quest.id == quest_id:
			return quest
	return null
```

---

## 任务触发机制

### 触发条件类型

```gdscript
enum QuestTriggerType {
	AUTO,         # 自动触发（满足条件自动接取）
	MANUAL,       # 手动接取（玩家主动接取）
	NPC,          # NPC对话触发
	EVENT,        # 事件触发
	TIME,         # 时间触发（每日/每周重置）
	ACHIEVEMENT   # 成就触发
}
```

### 任务触发示例

```gdscript
class_name QuestTriggerSystem
extends Node

@export var quest_manager: QuestManager
var available_quests: Array[Quest] = []

func check_auto_triggers() -> void:
	# 检查自动触发的任务
	for quest in available_quests:
		if quest.trigger_type == QuestTriggerType.AUTO and _meets_requirements(quest):
			quest_manager.accept_quest(quest)

func on_building_placed(building_id: StringName) -> void:
	# 建筑放置时触发相关任务
	for quest in _get_quests_by_trigger(QuestTriggerType.EVENT):
		if quest.trigger_event == "building_placed" and quest.trigger_param == building_id:
			quest_manager.accept_quest(quest)

func on_resource_collected(resource_id: StringName, amount: int) -> void:
	# 资源收集时更新任务进度
	for quest in quest_manager.active_quests:
		quest_manager.update_progress(
			quest.id,
			ObjectiveType.COLLECT,
			resource_id,
			amount
		)

func _meets_requirements(quest: Quest) -> bool:
	return true

func _get_quests_by_trigger(trigger_type: QuestTriggerType) -> Array[Quest]:
	return available_quests.filter(func(quest: Quest) -> bool:
		return quest.trigger_type == trigger_type
	)
```

---

## 剧情驱动机制

### 剧情事件系统

```gdscript
class_name StoryEvent
extends Resource

@export var id: StringName
@export var title: String
@export_multiline var description: String
@export_multiline var narrative: String  # 剧情文本
@export var dialogues: Array[DialogueLine] = []

@export var trigger: StoryEventTrigger
@export var choices: Array[StoryEventChoice] = []

class StoryEventChoice:
	extends Resource

	@export var text: String
	@export var effect: StringName = &""        # 选择效果
	@export var next_event_id: StringName = &"" # 下一个剧情事件
```

### 剧情示例

```gdscript
var story_events: Array[Dictionary] = [
	{
		"id": "story_001",
		"title": "城市的黎明",
		"description": "你的城市刚刚建立",
		"narrative": "当第一缕阳光洒在这片土地上，你意识到这里将成为无数人的家园...",
		"dialogues": [
			{
				"speaker": "市长顾问",
				"text": "市长先生，我们的城市刚刚建立，需要尽快建造基础设施。"
			},
			{
				"speaker": "玩家",
				"text": "我明白了，让我们从建造住宅和农场开始吧。"
			}
		],
		"choices": [
			{
				"text": "优先发展农业",
				"effect": "farm_bonus_10",
				"next_event_id": "story_002a"
			},
			{
				"text": "优先发展工业",
				"effect": "mine_bonus_10",
				"next_event_id": "story_002b"
			}
		]
	}
]
```
