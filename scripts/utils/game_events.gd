## 游戏事件名称常量
class_name GameEvents

# 游戏状态事件
const GAME_STATE_CHANGED: String = "game_state_changed"
const GAME_STARTED: String = "game_started"
const GAME_LOADED: String = "game_loaded"
const GAME_SAVING: String = "game_saving"
const GAME_SAVED: String = "game_saved"

# 建造事件
const BUILDING_PLACED: String = "building_placed"
const BUILDING_UPGRADED: String = "building_upgraded"
const BUILDING_REMOVED: String = "building_removed"
const BUILDING_COMPLETED: String = "building_completed"
const BUILDING_SELECTED: String = "building_selected"
const BUILDING_SELECTION_CLEARED: String = "building_selection_cleared"
const BUILDING_BUILD_FAILED: String = "building_build_failed"
const BUILDING_PLACEMENT_FEEDBACK: String = "building_placement_feedback"

# 资源事件
const RESOURCE_CHANGED: String = "resource_changed"
const RESOURCE_FULL: String = "resource_full"

# 生产事件
const PRODUCTION_STATUS_CHANGED: String = "production_status_changed"

# 交易事件
const TRADE_OFFER_RECEIVED: String = "trade_offer_received"
const TRADE_COMPLETED: String = "trade_completed"
const TRADE_CANCELLED: String = "trade_cancelled"

# 市场事件
const MARKET_UPDATE: String = "market_update"
const PRICE_CHANGED: String = "price_changed"

# 任务事件
const QUEST_ACCEPTED: String = "quest_accepted"
const QUEST_COMPLETED: String = "quest_completed"
const QUEST_PROGRESS: String = "quest_progress"
const ACHIEVEMENT_UNLOCKED: String = "achievement_unlocked"

# 科技事件
const TECH_RESEARCHED: String = "tech_researched"
const TECH_UNLOCKED: String = "tech_unlocked"

# 城市等级事件
const CITY_LEVEL_UP: String = "city_level_up"
const DEVELOPMENT_XP_CHANGED: String = "development_xp_changed"

# 社交事件
const FRIEND_REQUEST: String = "friend_request"
const ALLIANCE_INVITE: String = "alliance_invite"
const CHAT_MESSAGE: String = "chat_message"
