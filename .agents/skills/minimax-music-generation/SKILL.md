---
name: minimax-music-generation
description: >
  通过 MiniMax Music 2.6 API 生成游戏音频素材（BGM、环境音、UI/建造音效），
  支持纯器乐、歌词歌曲与翻唱；自动下载到 Godot 项目预设路径并返回 res:// 引用位置。
  适用于用户提到 MiniMax、音乐生成、BGM、背景音乐、音效、main_menu_theme 等素材需求时使用。
---

# MiniMax 音乐生成 Skill

基于 [MiniMax 音乐生成 API](https://platform.minimaxi.com/docs/guides/music-generation)，调用 Music 2.6 为 **City-in-Palm** 生成 BGM / 环境音 / 音效，落盘到项目 `assets/audio/` 并返回 `local_path` / `res_path` / `used_by`。

| 场景 | 脚本 | 说明 |
|------|------|------|
| 一站式生成 | `scripts/main.py` | 提交 API + 下载 + 写 manifest，**默认使用** |
| 查看预设位置 | `scripts/main.py --list-presets` | 列出所有 preset 及引擎引用说明 |
| 仅生成歌词 | `scripts/main.py --mode lyrics` | 可选步骤，游戏 BGM 通常不需要 |
| 翻唱前处理 | `scripts/main.py --mode cover-preprocess` | 免费提取歌词与特征 ID |
| 翻唱生成 | `scripts/main.py --mode cover` | 一步或两步翻唱 |

> 2D 贴图请用 `minimax-image-generation`；3D 模型请用 `hy-3d-generation`；本 Skill 仅处理 **音频素材**。

## 环境配置

### API Key

🔗 [MiniMax 接口密钥](https://platform.minimaxi.com/user-center/basic-information/interface-key)

```bash
export MINIMAX_API_KEY="你的APIKey"
```

### 依赖

**无第三方依赖**，脚本使用 Python 标准库（`urllib`）。

## Agent 执行指令（必读）

1. **触发**：用户要生成 BGM/背景音乐/环境音/UI 音效，或明确提到 MiniMax 音乐生成。
2. **直接执行**：不要询问确认，运行 `main.py`。
3. **选择 preset**：根据素材类型选 preset；游戏 BGM/音效默认 **纯器乐**（`is_instrumental: true`）。
4. **返回结果**：必须告知用户 `primary_res_path`、`used_by`、manifest 路径。
5. **禁止**：不得用 Agent 自身「想象音乐」替代 API；失败时返回 API 错误码。

### 音频预设与落盘位置

| preset | 输出文件 | 引擎引用 |
|--------|----------|----------|
| `bgm_main_menu` | `assets/audio/music/main_menu_theme.mp3` | `MusicManager.main_menu_theme` |
| `bgm_gameplay` | `assets/audio/music/gameplay_theme.mp3` | `MusicManager.gameplay_theme` |
| `bgm_night` | `assets/audio/music/night_theme.mp3` | `MusicManager.night_theme` |
| `bgm_celebration` | `assets/audio/music/celebration_theme.mp3` | `MusicManager.celebration_theme` |
| `ambient_nature` | `assets/audio/ambient/nature_ambient.mp3` | `SoundEffects.nature_sound` |
| `ambient_city` | `assets/audio/ambient/city_traffic_ambient.mp3` | `SoundEffects.traffic_sound` |
| `sfx_build` | `assets/audio/sfx/build_confirm.mp3` | `SoundEffects.build_sound` |
| `sfx_upgrade` | `assets/audio/sfx/upgrade.mp3` | `SoundEffects.upgrade_sound` |
| `sfx_ui_click` | `assets/audio/sfx/button_click.mp3` | `SoundEffects.button_click` |
| `sfx_collect` | `assets/audio/sfx/collect.mp3` | `SoundEffects.collect_sound` |
| `generic` | `assets/audio/generated/minimax/{asset_slug}_{task_id}.mp3` | 通用 |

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

# UI 点击音效
python3 <SKILL_DIR>/scripts/main.py \
  --preset sfx_ui_click \
  --prompt "Soft modern glass UI tap, clean and subtle"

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
| `--preset` | 音频预设，默认 `generic`；BGM/SFX 预设默认纯器乐 |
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
- **音效**：描述单次事件、时长感（短促）、用途（UI 点击 / 建造确认）；避免写成完整歌曲。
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
