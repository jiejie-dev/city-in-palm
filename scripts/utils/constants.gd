## 游戏常量定义
class_name Constants

# 网格系统
const CELL_SIZE: float = 10.0           ## 每个格子的尺寸(米)
const MIN_GRID_SIZE: int = 1            ## 最小地图边长
const INITIAL_GRID_SIZE: int = 100      ## 初始地图大小
const MAX_GRID_SIZE: int = 500          ## 最大地图大小

# 时间系统
const DAY_DURATION: float = 600.0       ## 一天的时长(秒) = 10分钟
const AUTO_SAVE_INTERVAL: float = 300.0 ## 自动存档间隔(秒) = 5分钟

# 经济系统
const MARKET_UPDATE_INTERVAL: float = 60.0  ## 市场更新间隔(秒)
const PRICE_MIN_RATIO: float = 0.3      ## 最低价格比例
const PRICE_MAX_RATIO: float = 3.0      ## 最高价格比例
const TRADE_TAX_RATE: float = 0.05      ## 交易税率 5%
const MAX_ACTIVE_TRADES: int = 10       ## 最大同时交易数

# 建造系统
const BUILD_SPEED_BASE: float = 1.0     ## 基础建造速度

# 资源系统
const DEFAULT_STORAGE_CAPACITY: int = 1000  ## 默认存储容量

# 网络系统
const SYNC_INTERVAL: float = 30.0       ## 同步间隔(秒)
const OFFLINE_EFFICIENCY: float = 0.5   ## 离线效率 50%

# UI系统
const NOTIFICATION_DURATION: float = 3.0  ## 通知显示时长(秒)


## 游戏状态枚举
enum GameState {
	MAIN_MENU,
	LOADING,
	PLAYING,
	PAUSED,
	BUILDING
}


## 地块类型枚举
enum TileType {
	EMPTY,      ## 空地
	PLAIN,      ## 平原
	FOREST,     ## 森林
	MOUNTAIN,   ## 山地
	WATER,      ## 水域
	FARMLAND,   ## 农田
	ROAD,       ## 道路
	BUILDING    ## 已有建筑
}


## 建筑分类枚举
enum BuildingCategory {
	ROAD,           ## 道路
	TRANSPORTATION, ## 交通
	RESIDENTIAL,    ## 住宅
	COMMERCIAL,     ## 商业
	INDUSTRIAL,     ## 工业
	AGRICULTURE,    ## 农业
	HEALTHCARE,     ## 医疗
	EDUCATION,      ## 教育
	CIVIC,          ## 市政
	WATER,          ## 水利
	POWER,          ## 电力
	LOGISTICS,      ## 物流
	PARKS,          ## 公园与娱乐
	SPECIAL         ## 特殊与地标
}


## 建筑尺寸枚举
enum BuildingSize {
	SMALL,    ## 1x1
	MEDIUM,   ## 2x2
	LARGE,    ## 3x3
	HUGE      ## 4x4
}


## 资源类型枚举
enum ResourceType {
	BASIC,      ## 基础资源
	PROCESSED,  ## 加工资源
	ADVANCED,   ## 高级商品
	RARE,       ## 稀有资源
	SPECIAL     ## 特殊资源
}
