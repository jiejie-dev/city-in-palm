# MiniMax 地皮 / 贴图 Prompt 参考

本文件供 Agent 构造 `--prompt` 时使用。`--preset` 会自动追加技术后缀（无缝、顶视、无阴影等）。

## 通用地形后缀（已由 preset 自动添加，无需重复写）

```
seamless tileable texture, top-down orthographic, uniform lighting,
no perspective, no hard shadows, PBR game terrain, no buildings/roads/people
```

## 分类型 Prompt 模板

### grass（草皮 Albedo）

```
自然短草，浅绿到中绿混合，少量裸土点，轻微高度差但不形成土丘，
现代写实城市周边草地，适合 10 米格子俯视
```

### grass_normal（草皮 Normal）

```
配套草皮法线贴图，草叶微起伏与细土块凹凸，中等强度，无烘焙光照
```

### farmland（农田）

```
翻耕农田，深褐土壤，规律但不过于机械的犁沟，少量干草残留，暖褐色调
```

### forest（森林地表）

```
森林林下地面，深绿苔藓与褐色落叶，少量湿土，无树干无树冠，仅地面
```

### rock（岩石/山地）

```
风化岩石地表，灰褐混合，可行走坡地而非垂直崖壁，少量碎石
```

### dirt（裸土）

```
压实泥土与细砂，浅褐灰，少量小石子，subtle 车辙感
```

### water_normal（水面 Normal）

```
平静淡水表面法线，极 subtle 波纹，俯视无缝平铺
```

### ui_icon

```
[你的主体描述]，游戏 UI 图标，居中，简洁背景，现代扁平写实
```

## 推荐生成参数

| 类型 | preset | aspect_ratio | 尺寸 |
|------|--------|--------------|------|
| 地形 Albedo/Normal | grass 等 | 1:1 | 1024×1024 |
| UI 图标 | ui_icon | 1:1 | 512×512 |
| 概念图 | concept | 16:9 | 默认 |

## 生成后接入 Godot

1. 确认 `primary_res_path` 与 preset 表一致
2. 运行 `godot --headless --path . --import`
3. 草皮：`grid_visualizer.gd` 检测到 `grass_albedo.png` 存在即启用 `use_grass_texture=1`
4. 其他地形：需在 shader / visualizer 中扩展绑定（当前为程序化 tint）

## 图生图注意

- `--reference-image` 支持公网 URL 或本地路径
- `subject_reference.type` 当前 API 仅支持 `character`（人像）；非人像参考图可能效果有限
- 地皮类素材优先 **文生图 + preset**
