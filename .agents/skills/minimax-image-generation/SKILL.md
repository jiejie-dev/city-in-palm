---
name: minimax-image-generation
description: >
  通过 MiniMax image-01 文生图/图生图 API 生成 2D 游戏素材（地皮贴图、UI 图标等），
  自动下载到 Godot 项目预设路径并返回 res:// 引用位置。
  适用于用户提到 MiniMax、文生图、地皮/贴图/纹理生成、grass_albedo 等素材需求时使用。
---

# MiniMax 图片生成 Skill

基于 [MiniMax 图片生成 API](https://platform.minimaxi.com/docs/guides/image-generation.md)，调用订阅套餐生成 2D 素材，并落盘到 **City-in-Palm** 项目对应目录，返回 `local_path` / `res_path` / `used_by`。

| 场景 | 脚本 | 说明 |
|------|------|------|
| 一站式生成 | `scripts/main.py` | 提交 API + 下载 + 写 manifest，**默认使用** |
| 查看预设位置 | `scripts/main.py --list-presets` | 列出所有 preset 及引擎引用说明 |

> 3D 建筑模型请使用 `hy-3d-generation`；本 Skill 仅处理 **2D 图片素材**。

## 环境配置

### API Key

🔗 [MiniMax 接口密钥](https://platform.minimaxi.com/user-center/basic-information/interface-key)

```bash
export MINIMAX_API_KEY="你的APIKey"
```

### 依赖

**无第三方依赖**，脚本使用 Python 标准库（`urllib`）。

## Agent 执行指令（必读）

1. **触发**：用户要生成地皮/贴图/纹理/UI 图，或明确提到 MiniMax 图片生成。
2. **直接执行**：不要询问确认，运行 `main.py`。
3. **选择 preset**：根据素材类型选 preset（见下表）；不确定时用 `generic`。
4. **返回结果**：必须告知用户 `primary_res_path`、`used_by`、manifest 路径。
5. **禁止**：不得用 Agent 自身「画图」替代 API；失败时返回 API 错误码。

### 素材预设与落盘位置

| preset | 输出文件 | 引擎引用 |
|--------|----------|----------|
| `grass` | `assets/textures/terrain/grass_albedo.png` | `grid_visualizer.gd` → `grass_terrain.gdshader` |
| `grass_normal` | `assets/textures/terrain/grass_normal.png` | 同上（法线贴图） |
| `farmland` | `assets/textures/terrain/farmland_albedo.png` | 农田地表（可扩展 shader） |
| `forest` | `assets/textures/terrain/forest_ground_albedo.png` | 森林格地表 |
| `rock` | `assets/textures/terrain/rock_albedo.png` | 山地格地表 |
| `dirt` | `assets/textures/terrain/dirt_albedo.png` | 裸土/工地 |
| `water_normal` | `assets/textures/terrain/water_normal.png` | 水面 shader（可选） |
| `ui_icon` | `assets/textures/ui/generated/{asset_slug}.png` | UI 需手动绑定 |
| `concept` | `assets/textures/generated/minimax/{asset_slug}_{task_id}.png` | 概念参考 |
| `generic` | `assets/textures/generated/minimax/{asset_slug}_{task_id}.png` | 通用 |

查看完整列表：

```bash
python3 <SKILL_DIR>/scripts/main.py --list-presets
```

## 快速用法

```bash
# 生成草皮 Albedo（覆盖写入 grass_albedo.png）
python3 <SKILL_DIR>/scripts/main.py \
  --preset grass \
  --prompt "自然短草，浅绿到中绿，少量裸土"

# 生成草皮 Normal
python3 <SKILL_DIR>/scripts/main.py \
  --preset grass_normal \
  --prompt "配套草皮法线，中等凹凸"

# 图生图（参考图 URL 或本地路径）
python3 <SKILL_DIR>/scripts/main.py \
  --preset concept \
  --asset-name city_plaza \
  --prompt "保持风格，改为冬季场景" \
  --reference-image "https://example.com/ref.jpg"

# 自定义输出
python3 <SKILL_DIR>/scripts/main.py \
  --prompt "..." \
  --output-file assets/textures/custom/my_tex.png
```

## 主要参数

| 参数 | 说明 |
|------|------|
| `--prompt` | 必填，最长 1500 字符；preset 会自动追加地形后缀 |
| `--preset` | 素材预设，默认 `generic` |
| `--model` | `image-01`（默认）或 `image-01-live` |
| `--aspect-ratio` | 默认取 preset；地形一般用 `1:1` |
| `--width` / `--height` | 512–2048，8 的倍数；地形推荐 1024×1024 |
| `--n` | 1–9 张 |
| `--seed` | 复现用随机种子 |
| `--reference-image` | 图生图参考图（URL / 本地路径 / data URL） |
| `--asset-name` | 英文 slug，影响 `generic`/`concept`/`ui_icon` 路径 |
| `--output-dir` / `--output-file` | 覆盖 preset 默认路径 |
| `--response-format` | `base64`（默认，直接落盘）或 `url` |
| `--prompt-optimizer` | 开启 MiniMax prompt 优化 |
| `--no-download` | 仅调 API，不保存 |
| `--stdin` | JSON 参数 stdin 传入 |

## 输出示例

```json
{
  "status": "success",
  "task_id": "03ff3cd0820949eb8a410056b5f21d38",
  "asset_slug": "grass",
  "preset": "grass",
  "primary_res_path": "res://assets/textures/terrain/grass_albedo.png",
  "used_by": "scripts/grid/grid_visualizer.gd → assets/shaders/grass_terrain.gdshader (grass_albedo)",
  "saved_files": [
    {
      "local_path": "/project/assets/textures/terrain/grass_albedo.png",
      "res_path": "res://assets/textures/terrain/grass_albedo.png"
    }
  ],
  "manifest": {
    "res_path": "res://assets/textures/terrain/grass.minimax.json"
  }
}
```

生成后若 Godot 未自动识别新贴图，执行：

```bash
godot --headless --path <PROJECT_ROOT> --import
```

## Prompt 写作要点

地形贴图请在 `--prompt` 中描述**内容**；preset 会自动追加「无缝平铺、顶视、无阴影」等约束。

示例（草皮）：

```
自然短草，浅绿到中绿，少量裸土点，现代写实城市建造游戏地表
```

更多模板见 [reference.md](reference.md)。

## API 参考

- 端点：`POST https://api.minimaxi.com/v1/image_generation`
- 模型：`image-01` / `image-01-live`
- 鉴权：`Authorization: Bearer $MINIMAX_API_KEY`
- 错误码：1004 鉴权失败、1008 余额不足、1026 敏感内容

## 核心脚本

- `scripts/main.py` — 生成 + 下载 + manifest
- `scripts/_presets.py` — 预设路径与引擎引用
- `scripts/_download.py` — 落盘与 `res://` 转换
