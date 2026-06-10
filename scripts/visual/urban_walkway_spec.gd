class_name UrbanWalkwaySpec
extends RefCounted
## 城市可行走面规范：道路与建筑地台共用同一套高度体系，便于日后行人 NavMesh 对齐。

## 自然地形基准之上的路基抬升（原 ROAD_SURFACE_Y + ROAD_CLEARANCE）
const URBAN_LIFT := 0.19
## 道路/建筑地台 slab 厚度（顶面 = 可行走面）
const PLATFORM_THICKNESS := 0.08
## 地形基准到可行走顶面的总偏移
const WALKABLE_Y_OFFSET := URBAN_LIFT + PLATFORM_THICKNESS
