---
name: minimax-music-generation
description: >
  专用于生成长音乐、纯音乐、背景音乐（BGM）及可循环环境铺底，通过 MiniMax Music 2.6 API 实现；
  支持纯器乐、歌词歌曲与翻唱；落盘 assets/audio/music/ 与 assets/audio/ambient/。
  不用于短音效（点击、敲击、键盘、警告等单次 one-shot SFX）——那些请用 tencent-aigc-audio-generation。
  触发词：BGM、背景音乐、纯音乐、主题曲、环境铺底、loop、main_menu_theme、MiniMax 音乐。
---

# MiniMax 长音乐 / BGM 生成 Skill

## 技能分工（必读，最高优先级）

本项目有 **两个** 音频生成技能，Agent **必须** 按素材时长与用途选择，不可混用：

| 素材类型 | 使用技能 | 典型例子 |
|----------|----------|----------|
| **短音效 / 单次事件音**（通常 &lt; 5 秒，播完即停） | `tencent-aigc-audio-generation` | 点击、敲击、键盘、警告、建造确认、升级、收集 |
| **长音乐 / 纯音乐 / BGM / 可循环铺底** | **本技能** `minimax-music-generation` | 主菜单 BGM、游戏内背景音乐、夜间曲、庆典曲、自然/城市环境铺底 |

**判断口诀：**

```
播一次就结束、给 UI/操作反馈  →  tencent-aigc-audio-generation
要循环播放、有旋律/氛围铺底  →  本技能（MiniMax）
```

若用户只说「生成音乐」且未说明长短：有「点击/敲击/警告/音效/SFX」等词 → 腾讯云技能；有「BGM/背景音乐/主题曲/纯音乐」等词 → 本技能。

基于 [MiniMax 音乐生成 API](https://platform.minimaxi.com/docs/guides/music-generation)，调用 Music 2.6 为 **City-in-Palm** 生成 **BGM 与可循环环境铺底**，落盘到 `assets/audio/music/`、`assets/audio/ambient/` 并返回 `res_path` / `used_by`。

| 场景 | 脚本 | 说明 |
|------|------|------|
| 一站式生成 | `scripts/main.py` | 提交 API + 下载 + 写 manifest，**默认使用** |
| 查看预设位置 | `scripts/main.py --list-presets` | 列出所有 preset 及引擎引用说明 |
| 仅生成歌词 | `scripts/main.py --mode lyrics` | 可选步骤，游戏 BGM 通常不需要 |
| 翻唱前处理 | `scripts/main.py --mode cover-preprocess` | 免费提取歌词与特征 ID |
| 翻唱生成 | `scripts/main.py --mode cover` | 一步或两步翻唱 |

> 2D 贴图 → `minimax-image-generation`；3D 模型 → `hy-3d-generation`；**短音效/SFX** → `tencent-aigc-audio-generation`。

## 环境配置

### API Key

🔗 [MiniMax 接口密钥](https://platform.minimaxi.com/user-center/basic-information/interface-key)

```bash
export MINIMAX_API_KEY="你的APIKey"
```

### 依赖

**无第三方依赖**，脚本使用 Python 标准库（`urllib`）。

## Agent 执行指令（必读）

1. **触发**：用户要生成 **BGM / 背景音乐 / 纯音乐 / 可循环环境铺底**，或明确提到 MiniMax 音乐生成。
2. **排除条件**：若需求为**短音效**（点击、敲击、键盘、警告、单次 UI/建造反馈）→ **立即停止**，改用 `tencent-aigc-audio-generation`，不要调用本技能。
3. **直接执行**：不要询问确认，运行 `main.py`。
4. **选择 preset**：BGM 用 `bgm_*`；长环境铺底用 `ambient_*`；默认 **纯器乐**（`is_instrumental: true`）。
5. **返回结果**：必须告知用户 `primary_res_path`、`used_by`、manifest 路径。
6. **禁止**：不得用 Agent 自身「想象音乐」替代 API；失败时返回 API 错误码。

### BGM / 环境铺底预设与落盘位置

| preset | 输出文件 | 引擎引用 |
|--------|----------|----------|
| `bgm_main_menu` | `assets/audio/music/main_menu_theme.mp3` | `MusicManager.main_menu_theme` |
| `bgm_gameplay` | `assets/audio/music/gameplay_theme.mp3` | `MusicManager.gameplay_theme` |
| `bgm_night` | `assets/audio/music/night_theme.mp3` | `MusicManager.night_theme` |
| `bgm_celebration` | `assets/audio/music/celebration_theme.mp3` | `MusicManager.celebration_theme` |
| `ambient_nature` | `assets/audio/ambient/nature_ambient.mp3` | `SoundEffects.nature_sound` |
| `ambient_city` | `assets/audio/ambient/city_traffic_ambient.mp3` | `SoundEffects.traffic_sound` |
| `generic` | `assets/audio/generated/minimax/{asset_slug}_{task_id}.mp3` | 通用长音乐 |

短音效 preset（`sfx_*`）见 `tencent-aigc-audio-generation`。

查看完整列表：

```bash
python3 <SKILL_DIR>/scripts/main.py --list-presets
```

## 快速用法

```bash
# 主菜单 BGM（纯器乐，推荐）
python3 <SKILL_DIR>/scripts/main.py \
  --preset bgm_main_menu \
  --prompt "Warm piano, soft strings, hopeful city planning, gentle loop"

# 游戏内 BGM
python3 <SKILL_DIR>/scripts/main.py \
  --preset bgm_gameplay \
  --prompt "Calm productive city builder, light percussion, steady rhythm"

# 自然环境铺底（可循环）
python3 <SKILL_DIR>/scripts/main.py \
  --preset ambient_nature \
  --prompt "Peaceful countryside, gentle birds and wind, seamless ambient bed"

# 带歌词主题曲（先写词再谱曲）
python3 <SKILL_DIR>/scripts/main.py \
  --preset generic \
  --asset-name city_anthem \
  --vocal \
  --generate-lyrics \
  --lyrics-theme "方寸天地城市建造游戏主题曲，希望与建设" \
  --prompt "Mandopop, Inspirational, Modern, City Building"

# 翻唱（一步）
python3 <SKILL_DIR>/scripts/main.py \
  --mode cover \
  --audio-url "https://example.com/original.mp3" \
  --prompt "爵士风格，慵懒深夜酒吧，萨克斯"
```

## 主要参数

| 参数 | 说明 |
|------|------|
| `--prompt` | 音乐风格/情绪/场景（英文风格词 + 中文场景均可） |
| `--preset` | BGM/环境铺底预设，默认 `generic`；默认纯器乐 |
| `--model` | `music-2.6`（默认）、`music-2.6-free`、`music-cover` |
| `--instrumental` | 显式纯音乐（preset 已默认 true） |
| `--vocal` | 带演唱，覆盖 preset 默认 |
| `--lyrics` / `--lyrics-file` | 自定义歌词 |
| `--generate-lyrics` | 先调歌词接口再生成音乐 |
| `--lyrics-optimizer` | 无歌词时由 API 自动写词并演唱 |
| `--output-format` | `url`（默认，下载落盘）或 `hex` |
| `--audio-format` | `mp3`（默认）、`wav`、`pcm` |
| `--asset-name` | 英文 slug，影响 `generic` 路径 |
| `--output-dir` / `--output-file` | 覆盖 preset 默认路径 |
| `--no-download` | 仅调 API，不保存 |
| `--stdin` | JSON 参数 stdin 传入 |

## 输出示例

```json
{
  "status": "success",
  "task_id": "03ff3cd0820949eb8a410056b5f21d38",
  "asset_slug": "bgm_main_menu",
  "preset": "bgm_main_menu",
  "primary_res_path": "res://assets/audio/music/main_menu_theme.mp3",
  "used_by": "MusicManager.main_menu_theme（docs/09-art-style-guide.md）",
  "saved_files": [
    {
      "local_path": "/project/assets/audio/music/main_menu_theme.mp3",
      "res_path": "res://assets/audio/music/main_menu_theme.mp3"
    }
  ],
  "manifest": {
    "res_path": "res://assets/audio/music/bgm_main_menu.minimax.json"
  }
}
```

生成后若 Godot 未自动识别新音频，执行：

```bash
godot --headless --path <PROJECT_ROOT> --import
```

在场景中引用：

```gdscript
@export var main_menu_theme: AudioStream = preload("res://assets/audio/music/main_menu_theme.mp3")
```

当前项目 `SoundEffectsManager` 使用程序化 tone；接入真实音效后可在 `SoundEffects` Resource 或场景中绑定 `res://` 路径。

## Prompt 写作要点

- **BGM**：描述情绪、乐器、节奏、是否适合循环；preset 会自动追加「城市建造游戏、可循环、无突兀峰值」等约束。
- **环境铺底**：描述氛围与循环感，避免写成单次点击/敲击类短音。
- **短音效**：不要用本技能；改用 `tencent-aigc-audio-generation`。
- **风格词**：API 对英文风格标签效果好，如 `Ambient, Calm, Piano, City Builder, Loopable`。

更多模板见 [reference.md](reference.md)。

## API 参考

- 音乐生成：`POST https://api.minimaxi.com/v1/music_generation`
- 歌词生成：`POST https://api.minimaxi.com/v1/lyrics_generation`
- 翻唱前处理：`POST https://api.minimaxi.com/v1/music_cover_preprocess`
- 模型：`music-2.6` / `music-2.6-free` / `music-cover`
- 鉴权：`Authorization: Bearer $MINIMAX_API_KEY`

## 核心脚本

- `scripts/main.py` — 生成 + 下载 + manifest
- `scripts/_presets.py` — 预设路径与引擎引用
- `scripts/_download.py` — 落盘与 `res://` 转换
