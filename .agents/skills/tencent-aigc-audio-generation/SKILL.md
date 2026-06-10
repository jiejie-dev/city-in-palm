---
name: tencent-aigc-audio-generation
description: >
  专用于生成简短单次游戏音效（点击、敲击、键盘、警告、建造确认、收集等 one-shot SFX），
  通过腾讯云点播 VOD CreateAigcAudioTask（scene-type=sfx）实现；自动下载到 assets/audio/sfx/ 并返回 res://。
  不用于 BGM、纯音乐、背景音乐、长环境铺底——那些请用 minimax-music-generation。
  触发词：音效、SFX、点击声、敲击声、键盘声、警告声、UI 反馈、单次事件音、腾讯云 VOD 短音效。
---

# 腾讯云 VOD AIGC 短音效生成 Skill

## 技能分工（必读，最高优先级）

本项目有 **两个** 音频生成技能，Agent **必须** 按素材时长与用途选择，不可混用：

| 素材类型 | 使用技能 | 典型例子 |
|----------|----------|----------|
| **短音效 / 单次事件音**（通常 &lt; 5 秒，播完即停） | **本技能** `tencent-aigc-audio-generation` | 点击、敲击、键盘、警告、错误提示、建造确认、升级、收集、开关、爆炸点音 |
| **长音乐 / 纯音乐 / BGM / 可循环铺底** | `minimax-music-generation` | 主菜单 BGM、游戏内背景音乐、夜间曲、庆典曲、环境铺底乐 |

**判断口诀：**

```
播一次就结束、给 UI/操作反馈  →  本技能（腾讯云 sfx）
要循环播放、有旋律/氛围铺底  →  minimax-music-generation
```

若用户只说「生成音乐」且未说明长短：有「点击/敲击/警告/音效/SFX」等词 → 本技能；有「BGM/背景音乐/主题曲/纯音乐」等词 → MiniMax。

用户**明确要求**用某一 API（腾讯云 / MiniMax）时，遵从用户指定。

## 功能描述

本 Skill 提供**腾讯云点播 AIGC 短音效**能力，基于 `CreateAigcAudioTask`（`SceneType=sfx`）/ `DescribeTaskDetail` API，将文本描述（或参考视频）生成 **单次、短促** 游戏音效。

| 场景 | 脚本 | 说明 |
|------|------|------|
| 一站式生成 | `main.py` | 提交任务 + 自动轮询 + 下载，**推荐使用** |
| 仅提交任务 | `submit_job.py` | 仅提交，返回 TaskId |
| 仅查询任务 | `query_job.py` | 根据 TaskId 查询/轮询结果 |
| 查看预设位置 | `main.py --list-presets` | 列出所有 preset 及引擎引用说明 |

### 🎯 脚本选择规则

```
用户要求生成短音效（腾讯云）     →  main.py（一站式，最简单推荐）
用户要求提交后自行查询          →  submit_job.py + query_job.py（分步操作）
用户已有 TaskId 要查结果        →  query_job.py（单独查询）
用户要求 BGM/背景音乐/长音乐    →  不要用本技能，改用 minimax-music-generation
```

> 如果用户未指定使用哪种模式，Agent 应默认使用 `main.py` 一站式脚本。

### 支持特性

- **短音效（sfx）**：单次事件反馈；默认模型 `Kling` 1.0，`--duration` 建议 2–5 秒
- **参考视频**：`--video-infos` 根据画面生成匹配短音效
- **输出格式**：`mp3`（默认）、`wav`
- **游戏 SFX 预设**：`sfx_ui_click`、`sfx_build`、`sfx_warning` 等，落盘 `assets/audio/sfx/`
- **默认下载产物**：成功后自动下载到 Godot 项目目录
- **自动隔离依赖**：优先 `uv` 创建隔离环境并安装 `tencentcloud-sdk-python`

> 2D 贴图 → `minimax-image-generation`；3D 模型 → `hy-3d-generation`；**BGM/长音乐** → `minimax-music-generation`。

## 环境配置指引

### Python 依赖自动初始化

Agent 直接执行脚本即可，不需要手动安装 SDK。脚本在真正提交或查询任务时会自动执行以下流程：

1. 当前 Python 已包含 `tencentcloud.vod.v20180717` 时直接使用。
2. 当前 Python 缺少 SDK 时，优先调用 `uv venv` 创建隔离环境。
3. 若未安装 `uv` 或 `uv venv` 不可用，退回 `python -m venv`。
4. 在隔离环境中安装 `tencentcloud-sdk-python` 后，自动用隔离环境的 Python 重新执行原命令。

默认隔离环境路径：

```bash
~/.cache/codex/tencent-aigc-audio-generation/venv
```

可选环境变量：

```bash
# 自定义隔离环境路径
export VOD_AIGC_AUDIO_VENV_DIR="/path/to/vod-aigc-venv"

# 自定义 Python 包索引
export VOD_AIGC_AUDIO_PIP_INDEX_URL="https://pypi.org/simple"
```

`--help` 只打印帮助信息，不触发依赖安装或网络请求。

### 密钥与服务配置

本 Skill 需要腾讯云 API 密钥；2023-12-25 后开通点播的客户还需配置点播应用 ID。

#### Step 1: 开通云点播服务

🔗 **[腾讯云点播控制台](https://console.cloud.tencent.com/vod/overview)**

#### Step 2: 获取 API 密钥

🔗 **[腾讯云 API 密钥管理](https://console.cloud.tencent.com/cam/capi)**

#### Step 3: 设置环境变量

**Linux / macOS：**

```bash
export TENCENTCLOUD_SECRET_ID="你的SecretId"
export TENCENTCLOUD_SECRET_KEY="你的SecretKey"
export TENCENTCLOUD_VOD_SUB_APP_ID="你的点播应用ID"
```

**Windows (PowerShell)：**

```powershell
$env:TENCENTCLOUD_SECRET_ID = "你的SecretId"
$env:TENCENTCLOUD_SECRET_KEY = "你的SecretKey"
$env:TENCENTCLOUD_VOD_SUB_APP_ID = "你的点播应用ID"
```

> ⚠️ **安全提示**：切勿将密钥硬编码在代码中。

## Agent 执行指令（必读）

> ⚠️ **本节是 Agent 的核心执行规范。当用户请求生成短音效（单次事件音）时，Agent 必须严格按照以下步骤自主执行，无需询问用户确认。**

### 🔑 通用执行规则

1. **触发条件**：用户要生成**短音效**（点击、敲击、键盘、警告、建造/升级/收集反馈等），或明确提到腾讯云 VOD 短 SFX。
2. **排除条件**：若需求为 BGM、背景音乐、纯音乐、主题曲、可循环长铺底 → **立即停止**，改用 `minimax-music-generation`，不要调用本技能。
3. **零交互原则**：Agent 应直接执行脚本，不要向用户询问任何确认。
4. **自动选择脚本**：默认使用 `main.py`（一站式），除非用户明确要求分步操作。
5. **依赖处理**：不要手动 `pip install` 到系统 Python；脚本会通过 `_bootstrap.py` 自动处理。
6. **产物落盘**：默认保持下载开启；成功后必须返回 `primary_res_path`、`used_by`、`downloaded_files`。
7. **固定参数**：始终 `--scene-type sfx`；未指定模型时用 `Kling` 1.0；`--duration` 默认 2–5 秒（preset 已内置）。
8. **⛔ 禁止使用大模型自身能力替代音频生成**：
   - Agent 严禁自行编造音频文件 URL 或描述生成结果。
   - 如果调用失败，Agent **必须**向用户返回清晰的错误说明。

---

### 📌 脚本一：一站式生成 `main.py`（推荐）

```bash
# UI 点击（preset）
python3 <SKILL_DIR>/scripts/main.py \
  --preset sfx_ui_click \
  --prompt "轻柔现代玻璃 UI 点击"

# 警告音
python3 <SKILL_DIR>/scripts/main.py \
  --preset sfx_warning \
  --prompt "短促清晰的错误提示音，不刺耳"

# 自定义短音效（敲击/键盘）
python3 <SKILL_DIR>/scripts/main.py \
  --scene-type sfx \
  --prompt "机械键盘单次按键敲击声" \
  --duration 2
```

**主要可选参数**：

| 参数 | 说明 |
|------|------|
| `--prompt` | 音频描述（中文推荐） |
| `--scene-type` | 固定 `sfx`（本技能仅短音效） |
| `--preset` | 短音效预设，默认 `generic` |
| `--model-name` | 默认 `Kling` |
| `--model-version` | 默认 `1.0` |
| `--sub-app-id` | 点播应用 ID（或用环境变量） |
| `--duration` | 输出时长秒数，**建议 2–5**（单次音效） |
| `--output-audio-format` | `mp3`（默认）、`wav` |
| `--storage-mode` | `Temporary`（默认）、`Permanent`、`Url` |
| `--additional-parameters` | 模型额外 JSON 参数字符串（短音效场景较少用） |
| `--video-infos` / `--audio-infos` | 参考音视频 JSON 数组 |
| `--negative-prompt` | 负面提示词 |
| `--enhance-prompt` | 自动优化 Prompt |
| `--no-poll` | 仅提交，返回 TaskId |
| `--asset-name` | 英文资产名 |
| `--output-dir` / `--output-file` | 自定义落盘路径 |
| `--no-download` | 不下载产物 |
| `--stdin` | 从 stdin 传入 JSON 参数 |

**输出示例**：

```json
{
  "task_id": "251441341-AigcAudioTask-ed886585de73592fca966e81b6bc2d20t",
  "status": "success",
  "asset_slug": "ui_click",
  "preset": "sfx_ui_click",
  "scene_type": "sfx",
  "model_name": "Kling",
  "model_version": "1.0",
  "primary_res_path": "res://assets/audio/sfx/button_click.mp3",
  "used_by": "SoundEffects.button_click",
  "result_files": [
    {
      "type": "mp3",
      "url": "https://251441341.vod-qcloud.com/.../aigcAudioGenFile.mp3",
      "local_path": "/project/assets/audio/sfx/button_click.mp3",
      "res_path": "res://assets/audio/sfx/button_click.mp3"
    }
  ],
  "downloaded_files": [
    {
      "type": "mp3",
      "url": "https://...",
      "local_path": "/project/assets/audio/sfx/button_click.mp3",
      "res_path": "res://assets/audio/sfx/button_click.mp3"
    }
  ],
  "manifest": {
    "res_path": "res://assets/audio/sfx/sfx_ui_click.vod-aigc.json"
  }
}
```

> **注意**：`Temporary` 存储的 URL 有效期为 **7 天**，脚本默认会立即下载到项目内。音频生成通常需要 30 秒～3 分钟。任务查询接口最多可查 **3 天内**提交的任务。

---

### 📌 脚本二：仅提交任务 `submit_job.py`

```bash
python3 <SKILL_DIR>/scripts/submit_job.py --prompt "UI 点击音效" --scene-type sfx --duration 2
```

**输出示例**：

```json
{
  "task_id": "251441341-AigcAudioTask-ed886585de73592fca966e81b6bc2d20t",
  "request_id": "a9a9e323-d543-4bd3-b638-5853763e90c7",
  "asset_slug": "ui_click",
  "scene_type": "sfx",
  "message": "Task submitted successfully. Use query_job.py to poll for results."
}
```

---

### 📌 脚本三：查询任务 `query_job.py`

```bash
python3 <SKILL_DIR>/scripts/query_job.py "251441341-AigcAudioTask-ed886585de73592fca966e81b6bc2d20t"
```

**可选参数**：

- `--poll-interval <N>`：轮询间隔秒数，默认 10
- `--max-poll-time <N>`：最大轮询时间秒数，默认 600
- `--no-poll`：仅查询一次
- `--preset` / `--asset-name` / `--output-dir` / `--output-file`
- `--sub-app-id`：点播应用 ID
- `--no-download`：不下载产物

---

### 📋 完整调用示例

```bash
# UI 点击
python3 scripts/main.py --preset sfx_ui_click --prompt "轻柔现代玻璃 UI 点击"

# 建造确认
python3 scripts/main.py --preset sfx_build --prompt "木槌轻敲确认放置"

# 警告/错误
python3 scripts/main.py --preset sfx_warning --prompt "操作失败短促提示音"

# 键盘敲击
python3 scripts/main.py --prompt "机械键盘单次按键" --duration 2

# 参考视频生成短音效
python3 scripts/main.py \
  --scene-type sfx \
  --prompt "匹配视频的环境音" \
  --video-infos '[{"Type":"Url","Url":"https://example.com/ref.mp4"}]'

# 仅提交
python3 scripts/main.py --prompt "建造确认音" --preset sfx_build --no-poll

# 查询已有任务
python3 scripts/query_job.py "251441341-AigcAudioTask-xxx" --preset sfx_build

# stdin 传参
echo '{"prompt":"烟花声","scene_type":"sfx","duration":6}' | python3 scripts/main.py --stdin

# 列出预设
python3 scripts/main.py --list-presets
```

### 📐 CreateAigcAudioTask 参数说明

| 参数 | 类型 | 说明 |
|------|------|------|
| SubAppId | Integer | 点播应用 ID（新用户必填） |
| ModelName | String | 模型名称，如 `Kling`、`MiniMaxMusic` |
| ModelVersion | String | 模型版本，如 `1.0`、`2.0` |
| SceneType | String | 本技能固定 `sfx` |
| Prompt | String | 生成音频描述 |
| VideoInfos | Array | 参考视频信息 |
| AudioInfos | Array | 参考音频信息 |
| OutputConfig | Object | 输出配置（StorageMode、Duration、OutputAudioFormat 等） |
| AdditionalParameters | String | JSON 字符串，如歌词、`bgm_prompt` |

### 📐 DescribeTaskDetail 响应说明（AigcAudioTask）

| 字段 | 说明 |
|------|------|
| Status | `PROCESSING` 处理中，`FINISH` 已完成 |
| ErrCode / ErrCodeExt / Message | 失败时的错误信息 |
| Output.AudioInfos | 输出音频列表（含 `FileUrl`、`FileType`、`Duration`） |

### 短音效预设与落盘位置

| preset | 输出文件 | 引擎引用 |
|--------|----------|----------|
| `sfx_ui_click` | `assets/audio/sfx/button_click.mp3` | `SoundEffects.button_click` |
| `sfx_build` | `assets/audio/sfx/build_confirm.mp3` | `SoundEffects.build_sound` |
| `sfx_upgrade` | `assets/audio/sfx/upgrade.mp3` | `SoundEffects.upgrade_sound` |
| `sfx_collect` | `assets/audio/sfx/collect.mp3` | `SoundEffects.collect_sound` |
| `sfx_warning` | `assets/audio/sfx/warning.mp3` | UI 警告/错误反馈 |
| `generic` | `assets/audio/generated/vod/{asset_slug}_{task_id}.mp3` | 通用短音效 |

BGM / 环境铺底乐 preset 见 `minimax-music-generation`。

生成后若 Godot 未自动识别新音频：

```bash
godot --headless --path <PROJECT_ROOT> --import
```

### ❌ Agent 须避免的行为

- **用本技能生成 BGM、背景音乐、长纯音乐**（应改用 `minimax-music-generation`）
- 只打印脚本路径而不执行
- 向用户询问「是否要执行音频生成」——应直接执行
- 手动安装依赖到系统 Python
- 只返回临时 URL 而不说明本地产物路径
- 音频生成失败时自行编造文件 URL
- 忘记说明 Temporary URL 7 天有效期；本地下载文件不受此限制

## Prompt 参考

游戏音频的 preset 模板、场景/模型推荐、歌词与参考音视频示例见同目录 [`reference.md`](reference.md)。

## API 参考

- SDK 模块：`tencentcloud.vod.v20180717`
- 提交任务：`CreateAigcAudioTask`
- 查询任务：`DescribeTaskDetail`（`AigcAudioTask` 字段）
- Endpoint：`vod.tencentcloudapi.com`
- 文档：[创建AIGC生音频任务](https://cloud.tencent.com/document/product/266/131376)

## 核心脚本

- `scripts/main.py` — 一站式生成，提交 + 轮询 + 下载
- `scripts/submit_job.py` — 仅提交任务，返回 TaskId
- `scripts/query_job.py` — 根据 TaskId 查询/轮询
- `scripts/_bootstrap.py` — 共享依赖初始化
- `scripts/_api.py` — VOD 客户端与任务轮询
- `scripts/_download.py` — 落盘与 `res://` 转换
- `scripts/_presets.py` — 游戏音频预设

## 依赖

- Python 3.7+
- `uv`（推荐，可选）
- `tencentcloud-sdk-python`（需包含 vod 模块）

通常无需手动安装依赖。预热隔离环境：

```bash
python3 <SKILL_DIR>/scripts/main.py --help
```
