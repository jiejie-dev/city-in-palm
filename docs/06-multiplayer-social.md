# 06 - 多人与社交系统

## 多人模式概述

方寸天地采用异步多人模式，玩家各自发展自己的城市，通过交易系统进行互动。这种设计允许玩家在自己的节奏下游戏，同时享受与其他玩家的经济互动。

### 设计原则

1. **异步优先**: 不要求玩家同时在线
2. **交易驱动**: 经济互动是多人核心
3. **公平竞争**: 防止作弊和不公平优势
4. **社交体验**: 提供轻量级社交功能

---

## 异步多人架构

### 系统架构

```
┌─────────────────────────────────────────────────────────┐
│                      云端服务器                          │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐   │
│  │ 用户数据 │  │ 交易系统 │  │ 市场数据 │  │ 排行榜  │   │
│  └─────────┘  └─────────┘  └─────────┘  └─────────┘   │
└─────────────────────────────────────────────────────────┘
        ↑              ↑              ↑              ↑
        │              │              │              │
   ┌────┴────┐    ┌────┴────┐   ┌────┴────┐   ┌────┴────┐
   │ 玩家 A  │    │ 玩家 B  │   │ 玩家 C  │   │ 玩家 D  │
   │ (iOS)   │    │(Android)│   │(Windows)│   │ (iOS)   │
   └─────────┘    └─────────┘   └─────────┘   └─────────┘
```

### 数据同步策略

```gdscript
class_name SyncManager
extends Node

# 同步频率
var sync_interval: float = 30.0       # 30秒同步一次
var full_sync_interval: float = 3600.0 # 1小时全量同步

# 同步数据类型
enum SyncDataType {
	RESOURCES,       # 资源数据
	BUILDINGS,       # 建筑数据
	TRADE_ORDERS,    # 交易订单
	MARKET_DATA,     # 市场数据
	QUEST_PROGRESS,  # 任务进度
	ACHIEVEMENTS     # 成就
}

# 增量同步
func sync_changes() -> void:
	var changes := _get_local_changes()
	if changes.size() > 0:
		await _upload_changes(changes)
		await _download_updates()

# 冲突解决
func resolve_conflict(local_data: Dictionary, server_data: Dictionary) -> Dictionary:
	# 服务器数据优先（防止作弊）
	# 但保留玩家本地进度
	return {
		"use_server_data": true,
		"merge_progress": true
	}
```

### 离线处理

```gdscript
class_name OfflineManager
extends RefCounted

var city: CityData

# 离线时的资源产出
func calculate_offline_production(duration_seconds: int) -> Dictionary:
	var production: Dictionary = {}
	var hours := float(duration_seconds) / 3600.0

	for building in city.buildings:
		if building.is_active:
			var efficiency := building.efficiency * 0.5 # 离线效率50%

			for resource_id in building.output_resources.keys():
				var produced := int(building.output_resources[resource_id] * hours * efficiency)
				production[resource_id] = int(production.get(resource_id, 0)) + produced

	return production

# 离线交易处理
func process_offline_trades(pending_trades: Array[TradeOffer]) -> void:
	var now := int(Time.get_unix_time_from_system())
	for trade in pending_trades:
		if trade.expires_at < now:
			trade.status = TradeOffer.TradeStatus.EXPIRED
		elif trade.status == TradeOffer.TradeStatus.ACCEPTED:
			_execute_trade(trade)
```

---

## 交易协议系统

### 交易请求协议

```gdscript
class_name TradeProtocol
extends RefCounted

# 交易请求
class TradeRequest:
	var request_id: StringName
	var sender_id: StringName
	var receiver_id: StringName
	var offer: TradeOffer
	var timestamp: int = 0
	var signature: String = "" # 防篡改签名

# 交易响应
class TradeResponse:
	var request_id: StringName
	var response_id: StringName
	var status: TradeOffer.TradeStatus
	var message: String = ""
	var timestamp: int = 0
	var signature: String = ""

# 交易确认
class TradeConfirmation:
	var trade_id: StringName
	var sender_confirmation: String = ""
	var receiver_confirmation: String = ""
	var completed_at: int = 0
```

### 交易安全机制

```gdscript
class_name TradeSecurity
extends RefCounted

var processed_trades: Array[StringName] = []

# 验证交易合法性
func validate_trade(request: TradeProtocol.TradeRequest) -> bool:
	# 1. 验证签名
	if not _verify_signature(request):
		return false

	# 2. 验证资源充足
	if not _has_sufficient_resources(request.sender_id, request.offer.offering):
		return false

	# 3. 验证交易冷却
	if _is_in_cooldown(request.sender_id):
		return false

	# 4. 验证交易频率
	if _exceeds_trade_limit(request.sender_id):
		return false

	return true

# 防止重复交易
func is_duplicate_trade(request_id: StringName) -> bool:
	return processed_trades.has(request_id)

# 交易超时处理
func handle_trade_timeout(offer: TradeOffer) -> void:
	var now := int(Time.get_unix_time_from_system())
	if offer.status == TradeOffer.TradeStatus.PENDING and offer.expires_at < now:
		offer.status = TradeOffer.TradeStatus.EXPIRED
		# 退还锁定的资源
		_refund_locked_resources(offer)
```

### 防作弊系统

```gdscript
class_name AntiCheatSystem
extends RefCounted

const MIN_ACTION_INTERVAL := 0.1
const MAX_NORMAL_GAIN := 10000

# 服务器端验证
func validate_on_server(action: GameAction) -> bool:
	match action.type:
		ActionType.BUILD:
			return _validate_build(action)
		ActionType.TRADE:
			return _validate_trade(action)
		ActionType.COLLECT:
			return _validate_collection(action)
		_:
			return false

# 资源验证
func validate_resources(player_id: StringName, resources: Dictionary) -> bool:
	var server_data := _get_player_data(player_id)
	for resource_id in resources.keys():
		if int(server_data.resources.get(resource_id, 0)) < int(resources[resource_id]):
			return false
	return true

# 行为异常检测
func detect_anomaly(action: PlayerAction) -> bool:
	# 检测异常快速操作
	if action.time_since_last_action < MIN_ACTION_INTERVAL:
		return true

	# 检测异常资源增长
	if action.resource_gain > MAX_NORMAL_GAIN:
		return true

	# 检测异常交易模式
	if _is_unusual_trade_pattern(action):
		return true

	return false
```

---

## 排行榜系统

### 排行榜类型

```gdscript
enum LeaderboardType {
	CITY_LEVEL,         # 城市等级
	POPULATION,         # 人口数量
	WEALTH,             # 财富总值
	TRADE_VOLUME,       # 交易量
	BUILDINGS,          # 建筑数量
	ACHIEVEMENTS,       # 成就点数
	WEEKLY_TRADE,       # 每周交易量
	WEEKLY_PRODUCTION   # 每周产量
}
```

### 排行榜数据结构

```gdscript
class_name Leaderboard
extends Resource

@export var type: LeaderboardType
@export var entries: Array[LeaderboardEntry] = []
@export var last_updated: int = 0
@export var update_interval: int = 0

class LeaderboardEntry:
	extends Resource

	@export var rank: int = 0
	@export var player_id: StringName
	@export var player_name: String
	@export var city_name: String
	@export var score: int = 0
	@export var last_active: int = 0

class LeaderboardManager:
	extends Node

	func get_leaderboard(type: LeaderboardType, page: int = 0) -> Leaderboard:
		# 从服务器获取排行榜
		var data := await _fetch_from_server(type, page)
		return _parse_leaderboard(data)

	func get_player_rank(player_id: StringName, type: LeaderboardType) -> int:
		# 获取玩家排名
		return await _fetch_player_rank(player_id, type)

	func update_score(player_id: StringName, type: LeaderboardType, score: int) -> void:
		# 更新玩家分数
		await _upload_score(player_id, type, score)
```

### 排行榜奖励

```gdscript
class_name LeaderboardReward
extends Resource

@export var type: LeaderboardType
@export var tiers: Array[RewardTier] = []

class RewardTier:
	extends Resource

	@export var min_rank: int = 0
	@export var max_rank: int = 0
	@export var reward: Reward

# 示例：每周交易排行榜奖励
var weekly_trade_rewards := {
	"type": LeaderboardType.WEEKLY_TRADE,
	"tiers": [
		{
			"min_rank": 1,
			"max_rank": 1,
			"reward": {"gold": 10000, "title": "交易之王"}
		},
		{
			"min_rank": 2,
			"max_rank": 10,
			"reward": {"gold": 5000, "title": "交易精英"}
		},
		{
			"min_rank": 11,
			"max_rank": 100,
			"reward": {"gold": 1000}
		}
	]
}
```

---

## 社交功能

### 好友系统

```gdscript
class_name FriendSystem
extends Node

var friends: Array[Friend] = []
var pending_requests: Array[FriendRequest] = []
var current_player_id: StringName

func send_friend_request(target_player_id: StringName) -> void:
	var request := FriendRequest.new()
	request.sender_id = current_player_id
	request.receiver_id = target_player_id
	request.sent_at = int(Time.get_unix_time_from_system())
	request.status = RequestStatus.PENDING

	_send_to_server(request)

func accept_friend_request(request_id: StringName) -> void:
	var request := _get_request(request_id)
	if request != null:
		request.status = RequestStatus.ACCEPTED
		_add_friend(request.sender_id)
		_notify_sender(request.sender_id)

func remove_friend(friend_id: StringName) -> void:
	friends = friends.filter(func(friend: Friend) -> bool:
		return friend.id != friend_id
	)
	_sync_friends()

class Friend:
	var id: StringName
	var friend_name: String
	var city_name: String
	var city_level: int = 1
	var last_online: int = 0
	var is_online: bool = false
```

### 联盟系统

```gdscript
class_name Alliance
extends Resource

@export var id: StringName
@export var alliance_name: String
@export_multiline var description: String
@export var leader_id: StringName
@export var member_ids: Array[StringName] = []
@export var max_members: int = 20
@export var created_at: int = 0

# 联盟等级
@export var level: int = 1
@export var experience: int = 0

# 联盟功能
var bulletin: AllianceBulletin
var trade: AllianceTrade
var war: AllianceWar

class AllianceManager:
	extends Node

	var current_player_id: StringName

	func create_alliance(name: String, description: String) -> void:
		var alliance := Alliance.new()
		alliance.id = _generate_id()
		alliance.alliance_name = name
		alliance.description = description
		alliance.leader_id = current_player_id
		alliance.member_ids = [current_player_id]
		alliance.max_members = 20
		alliance.created_at = int(Time.get_unix_time_from_system())
		alliance.level = 1
		alliance.experience = 0

		_save_alliance(alliance)

	func invite_player(alliance_id: StringName, player_id: StringName) -> void:
		var alliance := _get_alliance(alliance_id)
		if alliance.member_ids.size() < alliance.max_members:
			_send_invitation(alliance_id, player_id)

	func join_alliance(alliance_id: StringName) -> void:
		var alliance := _get_alliance(alliance_id)
		if not alliance.member_ids.has(current_player_id):
			alliance.member_ids.append(current_player_id)
			_save_alliance(alliance)
```

### 联盟贸易

```gdscript
class_name AllianceTrade
extends RefCounted

# 联盟内部交易（无手续费）
func internal_trade(sender_id: StringName, receiver_id: StringName, resources: Dictionary) -> void:
	# 验证联盟成员
	if not _are_in_same_alliance(sender_id, receiver_id):
		push_error("玩家不在同一个联盟中")
		return

	# 执行交易（无手续费）
	_execute_trade(sender_id, receiver_id, resources, 0.0)

# 联盟仓库
class AllianceWarehouse:
	var resources: Dictionary = {}

	func donate(player_id: StringName, donated_resources: Dictionary) -> void:
		# 玩家向联盟仓库捐赠
		_remove_from_player(player_id, donated_resources)
		_add_to_warehouse(donated_resources)
		_add_contribution_points(player_id, donated_resources)

	func request(player_id: StringName, requested_resources: Dictionary) -> void:
		# 玩家从联盟仓库请求
		if _has_enough_resources(requested_resources):
			_remove_from_warehouse(requested_resources)
			_add_to_player(player_id, requested_resources)
```

---

## 聊天系统

```gdscript
class_name ChatSystem
extends Node

enum ChatChannel {
	GLOBAL,    # 全局频道
	ALLIANCE,  # 联盟频道
	PRIVATE,   # 私聊
	TRADE      # 交易频道
}

class ChatMessage:
	var id: StringName
	var sender_id: StringName
	var sender_name: String
	var channel: ChatChannel
	var content: String
	var timestamp: int = 0

var current_player_id: StringName
var current_player_name: String

func send_message(channel: ChatChannel, content: String) -> void:
	var message := ChatMessage.new()
	message.id = _generate_id()
	message.sender_id = current_player_id
	message.sender_name = current_player_name
	message.channel = channel
	message.content = content
	message.timestamp = int(Time.get_unix_time_from_system())

	await _send_to_server(message)

func get_messages(channel: ChatChannel, limit: int = 50) -> Array[ChatMessage]:
	return await _fetch_messages(channel, limit)
```

---

## 通知系统

```gdscript
class_name NotificationSystem
extends Node

enum NotificationType {
	TRADE_OFFER,        # 交易邀请
	TRADE_COMPLETED,    # 交易完成
	TRADE_EXPIRED,      # 交易过期
	FRIEND_REQUEST,     # 好友请求
	ALLIANCE_INVITE,    # 联盟邀请
	ACHIEVEMENT,        # 成就达成
	QUEST_COMPLETE,     # 任务完成
	BUILDING_COMPLETE,  # 建筑完成
	MARKET_ALERT,       # 市场提醒
	SYSTEM_MESSAGE      # 系统消息
}

class Notification:
	var id: StringName
	var type: NotificationType
	var title: String
	var message: String
	var created_at: int = 0
	var is_read: bool = false
	var data: Dictionary = {} # 附加数据

var current_player_id: StringName
var market_alerts: Array[MarketAlert] = []

func send_notification(player_id: StringName, notification: Notification) -> void:
	# 保存通知
	_save_notification(player_id, notification)

	# 推送通知（如果在线）
	if _is_player_online(player_id):
		_push_notification(player_id, notification)
	else:
		# 发送推送通知（如果离线）
		_send_push_notification(player_id, notification)

# 市场提醒
func set_market_alert(resource_id: StringName, target_price: float, type: AlertType) -> void:
	var alert := MarketAlert.new()
	alert.resource_id = resource_id
	alert.target_price = target_price
	alert.type = type # ABOVE 或 BELOW
	alert.player_id = current_player_id

	market_alerts.append(alert)
```

---

## 系统间接口

### 多人系统 ↔ 交易系统

```gdscript
class_name MultiplayerTrade
extends RefCounted

func create_trade_offer(
	receiver_id: StringName,
	offering: Dictionary,
	requesting: Dictionary
) -> TradeOffer:
	push_error("create_trade_offer() 需要由具体系统实现")
	return null

func respond_to_trade(offer_id: StringName, response: TradeOffer.TradeStatus) -> void:
	push_error("respond_to_trade() 需要由具体系统实现")

func get_pending_trades() -> Array[TradeOffer]:
	push_error("get_pending_trades() 需要由具体系统实现")
	return []

func cancel_trade(offer_id: StringName) -> void:
	push_error("cancel_trade() 需要由具体系统实现")
```

### 社交系统 ↔ 网络系统

```gdscript
class_name SocialNetwork
extends RefCounted

func get_friends() -> Array[FriendSystem.Friend]:
	push_error("get_friends() 需要由具体系统实现")
	return []

func send_friend_request(player_id: StringName) -> void:
	push_error("send_friend_request() 需要由具体系统实现")

func get_alliances() -> Array[Alliance]:
	push_error("get_alliances() 需要由具体系统实现")
	return []

func join_alliance(alliance_id: StringName) -> void:
	push_error("join_alliance() 需要由具体系统实现")
```

### 排行榜 ↔ 用户系统

```gdscript
class_name LeaderboardUser
extends RefCounted

func get_leaderboard(type: LeaderboardType) -> Leaderboard:
	push_error("get_leaderboard() 需要由具体系统实现")
	return null

func get_my_rank(type: LeaderboardType) -> int:
	push_error("get_my_rank() 需要由具体系统实现")
	return -1

func update_my_score(type: LeaderboardType, score: int) -> void:
	push_error("update_my_score() 需要由具体系统实现")
```
