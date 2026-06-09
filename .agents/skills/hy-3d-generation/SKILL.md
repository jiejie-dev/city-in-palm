---
name: hy-3d-generation
description: >
  输入文字或图片，通过混元生3D 3.0、3.1 模型，生成更高精度以及更高质量的3D 模型，支持文生3D，图生3D，多视图生3D，单几何生成（白模），草图生3D，智能拓扑生3D功能。
---

# 腾讯云混元生3D Skill

## 功能描述

本 Skill 提供**混元生3D**能力，基于腾讯混元大模型，将文本描述或图片智能生成 3D 模型。支持多视角图片输入、PBR 材质、自定义面数、多种输出格式。

| 场景 | 脚本 | 说明 |
|------|------|------|
| 一站式生成 | `main.py` | 提交任务 + 自动轮询，推荐使用 |
| 仅提交任务 | `submit_job.py` | 仅提交，返回 JobId |
| 仅查询任务 | `query_job.py` | 根据 JobId 查询/轮询结果 |

### 🎯 选择规则

```
用户要求生成3D模型  →  main.py（一站式，最简单推荐）
用户要求提交后自行查询  →  submit_job.py + query_job.py（分步操作）
用户已有 JobId 要查结果  →  query_job.py（单独查询）
```

> 如果用户未指定使用哪种模式，Agent 应默认使用 `main.py` 一站式脚本。

### 支持特性

- **文生3D**：支持文本描述生成 3D 模型（最多 1024 字符）
- **图生3D**：支持输入图片 URL 或 Base64 生成 3D 模型
- **多视角图片**：支持 left/right/back/top/bottom/left_front/right_front 多视角输入
- **PBR 材质**：支持开启 PBR 材质生成
- **自定义面数**：支持 10000-1500000 面数范围
- **多种生成类型**：Normal（带纹理）、LowPoly（智能拓扑）、Geometry（白模）、Sketch（草图生成）
- **多种输出格式**：默认 obj+glb，可选 STL、USDZ、FBX
- **模型版本选择**：支持 3.0 和 3.1 版本
- **默认下载产物**：生成或查询到成功结果后，自动下载模型与预览图到 Godot 项目目录，默认路径 `assets/models/generated/hy3d/<asset_slug>_<job_id>/`
- **可读英文命名**：默认从 prompt / 图片名 / 已有 manifest 推断英文 `asset_slug`，模型命名为 `<asset_slug>.glb`，预览图命名为 `<asset_slug>_preview_front.png` 等；必要时用 `--asset-name` 指定
- **自动隔离依赖**：首次提交/查询时优先使用 `uv` 创建隔离环境并安装所需 SDK，无 `uv` 时退回 `python -m venv`
- **智能凭证检测**：优先从环境变量获取密钥，未配置时提示用户开通

## 环境配置指引

### Python 依赖自动初始化

Agent 直接执行脚本即可，不需要手动安装 SDK。脚本在真正提交或查询任务时会自动执行以下流程：

1. 当前 Python 已包含 `tencentcloud.ai3d.v20250513` 时直接使用。
2. 当前 Python 缺少 SDK 时，优先调用 `uv venv` 创建隔离环境。
3. 若未安装 `uv` 或 `uv venv` 不可用，退回 `python -m venv`。
4. 在隔离环境中安装 `tencentcloud-sdk-python` 后，自动用隔离环境的 Python 重新执行原命令。

默认隔离环境路径：

```bash
~/.cache/codex/hy-3d-generation/venv
```

可选环境变量：

```bash
# 自定义隔离环境路径
export HY3D_VENV_DIR="/path/to/hy3d-venv"

# 自定义 Python 包索引；默认使用官方 PyPI，避免本机 pip 镜像 403/失效
export HY3D_PIP_INDEX_URL="https://pypi.org/simple"
```

`--help` 只打印帮助信息，不触发依赖安装或网络请求。

### 密钥配置

本 Skill 需要腾讯云 API 密钥才能正常工作。

#### Step 1: 开通混元3D服务

🔗 **[腾讯云3D视觉创作控制台](https://console.cloud.tencent.com/ai3d)**

#### Step 2: 获取 API 密钥

🔗 **[腾讯云 API 密钥管理](https://console.cloud.tencent.com/cam/capi)**

#### Step 3: 设置环境变量

**Linux / macOS：**
```bash
export TENCENTCLOUD_SECRET_ID="你的SecretId"
export TENCENTCLOUD_SECRET_KEY="你的SecretKey"
```

如需持久化：
```bash
echo 'export TENCENTCLOUD_SECRET_ID="你的SecretId"' >> ~/.zshrc
echo 'export TENCENTCLOUD_SECRET_KEY="你的SecretKey"' >> ~/.zshrc
source ~/.zshrc
```

**Windows (PowerShell)：**
```powershell
$env:TENCENTCLOUD_SECRET_ID = "你的SecretId"
$env:TENCENTCLOUD_SECRET_KEY = "你的SecretKey"
```

> ⚠️ **安全提示**：切勿将密钥硬编码在代码中。

## Agent 执行指令（必读）

> ⚠️ **本节是 Agent（AI 模型）的核心执行规范。当用户请求生成 3D 模型时，Agent 必须严格按照以下步骤自主执行，无需询问用户确认。**

### 🔑 通用执行规则

1. **触发条件**：用户提供了文本描述或图片，且意图为生成 3D 模型。
2. **零交互原则**：Agent 应直接执行脚本，不要向用户询问任何确认。
3. **自动选择脚本**：默认使用 `main.py`（一站式），除非用户明确要求分步操作。
4. **依赖处理**：不要手动 `pip install` 到系统 Python；脚本会通过 `_bootstrap.py` 自动使用 `uv`/`venv` 初始化隔离环境。
5. **产物落盘**：默认保持下载开启；生成成功或查询到 `DONE` 后，必须返回 `downloaded_files` / `res_path` 给用户，方便游戏直接引用。只有用户明确要求不保存时才使用 `--no-download`。
6. **可读命名**：默认使用有意义的英文 `asset_slug` 命名目录和文件。`main.py` 会尽量从 prompt 自动推断；`query_job.py` 会优先复用已有 manifest/目录。若只知道 JobId 且没有上下文，Agent 应使用 `--asset-name <english_name>` 指定模型含义。
7. **⛔ 禁止使用大模型自身能力替代 3D 生成（最高优先级规则）**：
   - Agent 严禁自行编造 3D 文件 URL 或描述生成结果。
   - 如果调用失败，Agent **必须**向用户返回清晰的错误说明。

---

### 📌 脚本一：一站式生成 `main.py`（推荐）

**适用场景**：用户请求生成 3D 模型，自动提交并等待结果

```bash
# 文生3D
python3 <SKILL_DIR>/scripts/main.py --prompt "文本描述"

# 图生3D
python3 <SKILL_DIR>/scripts/main.py --image-url "https://example.com/image.jpg"
```

**可选参数**：
- `--prompt <TEXT>`：文本描述，中文推荐，最多 1024 字符（与 image-url/image-base64 二选一）
- `--image-url <URL>`：输入图片 URL（与 prompt 二选一）
- `--image-base64 <BASE64>`：输入图片 Base64 数据（与 prompt 二选一）
- `--multi-view <JSON>`：多视角图片 JSON，如 `'[{"ViewType":"back","ViewImageUrl":"https://..."}]'`
- `--model <VERSION>`：模型版本，默认 `3.0`，可选 `3.0` / `3.1`
- `--enable-pbr`：开启 PBR 材质生成
- `--face-count <N>`：面数，默认 500000，范围 10000-1500000
- `--generate-type <TYPE>`：生成类型：Normal / LowPoly / Geometry / Sketch
- `--polygon-type <TYPE>`：多边形类型（仅 LowPoly）：triangle / quadrilateral
- `--result-format <FMT>`：输出格式：STL / USDZ / FBX（默认 obj+glb）
- `--no-poll`：仅提交任务不等待结果（返回 JobId）
- `--asset-name <NAME>`：指定有意义的英文资产名，如 `city_hall`、`city_house`。不传时尽量从 prompt 或图片文件名推断
- `--output-dir <DIR>`：下载生成产物的目录。相对路径基于 Godot 项目根目录；不传时默认 `assets/models/generated/hy3d/<asset_slug>_<job_id>/`
- `--no-download`：生成成功后不下载产物（默认会下载）

**输出示例**：
```json
{
  "job_id": "job-xxxxxxxxxxxx",
  "status": "success",
  "asset_slug": "city_house",
  "result_files": [
    {
      "type": "glb",
      "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.glb",
      "preview_image_url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.png",
      "preview_images": [
        {
          "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/front.png",
          "view_type": "front",
          "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_front.png",
          "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_front.png"
        },
        {
          "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/left.png",
          "view_type": "left",
          "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_left.png",
          "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_left.png"
        }
      ],
      "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.glb",
      "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.glb",
      "preview_image_local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_front.png",
      "preview_image_res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house_preview_front.png"
    },
    {
      "type": "obj",
      "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.obj",
      "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.obj",
      "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.obj"
    }
  ],
  "output_dir": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx",
  "output_res_dir": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx",
  "downloaded_files": [
    {
      "type": "glb",
      "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.glb",
      "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.glb",
      "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.glb"
    }
  ],
  "manifest": {
    "local_path": "/project/assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.hy3d.json",
    "res_path": "res://assets/models/generated/hy3d/city_house_job-xxxxxxxxxxxx/city_house.hy3d.json"
  }
}
```

> **注意**：生成的文件 URL 有效期为 **24 小时**，脚本默认会立即下载到项目内。3D 生成通常需要 1~5 分钟。

---

### 📌 脚本二：仅提交任务 `submit_job.py`

**适用场景**：仅需提交任务获取 JobId，后续手动查询

```bash
python3 <SKILL_DIR>/scripts/submit_job.py --prompt "文本描述"
```

**可选参数**：支持与提交任务相关的参数（如 `--prompt`、`--image-url`、`--model`、`--enable-pbr`、`--face-count`、`--generate-type` 等）。该脚本只提交任务，不产生结果文件，因此不支持下载参数。

**输出示例**：
```json
{
  "job_id": "job-xxxxxxxxxxxx",
  "request_id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "message": "Task submitted successfully. Use query_job.py to poll for results."
}
```

---

### 📌 脚本三：查询任务 `query_job.py`

**适用场景**：根据 JobId 查询任务状态和结果

```bash
python3 <SKILL_DIR>/scripts/query_job.py "job-xxxxxxxxxxxx"
```

**可选参数**：
- `--poll-interval <N>`：轮询间隔秒数，默认 10
- `--max-poll-time <N>`：最大轮询时间秒数，默认 600（10min）
- `--no-poll`：仅查询一次，不轮询
- `--asset-name <NAME>`：指定有意义的英文资产名。查询已有 JobId 时，如果项目中已有同 JobId 的 manifest/目录，会自动复用其中的 `asset_slug`；否则建议显式传入
- `--output-dir <DIR>`：查询到 `DONE` 时下载产物的目录。相对路径基于 Godot 项目根目录；不传时默认 `assets/models/generated/hy3d/<asset_slug>_<job_id>/`
- `--no-download`：查询到 `DONE` 时不下载产物（默认会下载）

**输出示例**：
```json
{
  "job_id": "job-xxxxxxxxxxxx",
  "status": "success",
  "asset_slug": "city_hall",
  "result_files": [
    {
      "type": "glb",
      "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.glb",
      "preview_image_url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.png",
      "local_path": "/project/assets/models/generated/hy3d/city_hall_job-xxxxxxxxxxxx/city_hall.glb",
      "res_path": "res://assets/models/generated/hy3d/city_hall_job-xxxxxxxxxxxx/city_hall.glb"
    }
  ],
  "downloaded_files": [
    {
      "type": "glb",
      "url": "https://ai3d-xxx.cos.ap-guangzhou.myqcloud.com/xxx.glb",
      "local_path": "/project/assets/models/generated/hy3d/city_hall_job-xxxxxxxxxxxx/city_hall.glb",
      "res_path": "res://assets/models/generated/hy3d/city_hall_job-xxxxxxxxxxxx/city_hall.glb"
    }
  ]
}
```

---

### 📋 完整调用示例

```bash
# 文生3D（基础）
python3 /path/to/scripts/main.py --prompt "一只可爱的卡通猫咪"

# 图生3D
python3 /path/to/scripts/main.py --image-url "https://example.com/cat.jpg"

# 使用 3.1 版本 + PBR 材质
python3 /path/to/scripts/main.py --prompt "一个精致的茶壶" --model 3.1 --enable-pbr

# 自定义面数
python3 /path/to/scripts/main.py --prompt "一辆跑车" --face-count 300000

# LowPoly 模式
python3 /path/to/scripts/main.py --prompt "一棵树" --generate-type LowPoly --polygon-type quadrilateral

# 白模（Geometry）
python3 /path/to/scripts/main.py --prompt "一个机器人" --generate-type Geometry

# 草图生成
python3 /path/to/scripts/main.py --image-url "https://example.com/sketch.png" --generate-type Sketch --prompt "一把椅子"

# 指定输出格式为 FBX
python3 /path/to/scripts/main.py --prompt "一只恐龙" --result-format FBX

# 多视角输入
python3 /path/to/scripts/main.py --image-url "https://example.com/front.jpg" --multi-view '[{"ViewType":"back","ViewImageUrl":"https://example.com/back.jpg"},{"ViewType":"left","ViewImageUrl":"https://example.com/left.jpg"}]'

# 仅提交任务
python3 /path/to/scripts/main.py --prompt "一座城堡" --no-poll

# 查询已有任务；若项目内已有同 JobId manifest，会自动复用英文名
python3 /path/to/scripts/query_job.py "job-xxxxxxxxxxxx"

# 查询外部/旧任务且没有 manifest 时，显式指定英文资产名
python3 /path/to/scripts/query_job.py "job-xxxxxxxxxxxx" --asset-name "city_hall"

# 生成成功后下载到指定目录
python3 /path/to/scripts/main.py --prompt "一座市政厅" --output-dir "assets/models/buildings/city_hall"

# 查询已有任务并下载到指定目录
python3 /path/to/scripts/query_job.py "job-xxxxxxxxxxxx" --asset-name "city_hall" --output-dir "assets/models/buildings/city_hall"

# 只返回 URL，不下载产物
python3 /path/to/scripts/query_job.py "job-xxxxxxxxxxxx" --no-download

# 通过 stdin 传入 JSON 参数
echo '{"prompt":"一只猫"}' | python3 /path/to/scripts/main.py --stdin
```

### 📐 SubmitHunyuanTo3DProJob 参数说明

| 参数 | 类型 | 必选 | 说明 |
|------|------|------|------|
| Model | String | 否 | 模型版本，默认 3.0，可选 3.0/3.1。3.1 版本不支持 LowPoly |
| Prompt | String | 三选一 | 文生3D描述，中文推荐，最多 1024 字符 |
| ImageUrl | String | 三选一 | 输入图 URL，分辨率 128~5000，大小 ≤ 8MB |
| ImageBase64 | String | 三选一 | 输入图 Base64，分辨率 128~5000，大小 ≤ 6MB |
| MultiViewImages | Array | 否 | 多视角图片，视角：left/right/back/top/bottom/left_front/right_front |
| EnablePBR | Boolean | 否 | 开启 PBR 材质，默认 false |
| FaceCount | Integer | 否 | 面数，默认 500000，范围 10000~1500000 |
| GenerateType | String | 否 | Normal/LowPoly/Geometry/Sketch，默认 Normal |
| PolygonType | String | 否 | 仅 LowPoly：triangle/quadrilateral，默认 triangle |
| ResultFormat | String | 否 | STL/USDZ/FBX，默认返回 obj+glb |

### 📐 QueryHunyuanTo3DProJob 响应说明

| 字段 | 类型 | 说明 |
|------|------|------|
| Status | String | WAIT：等待中，RUN：执行中，FAIL：失败，DONE：成功 |
| ErrorCode | String | 错误码 |
| ErrorMessage | String | 错误信息 |
| ResultFile3Ds | Array of File3D | 生成的 3D 文件数组 |

**File3D 结构**：

| 字段 | 类型 | 说明 |
|------|------|------|
| Type | String | 文件格式（如 glb、obj） |
| Url | String | 文件 URL，有效期 24 小时 |
| PreviewImageUrl | String | 预览图 URL |

### ❌ Agent 须避免的行为

- 只打印脚本路径而不执行
- 向用户询问"是否要执行 3D 生成"——应直接执行
- 手动安装依赖到系统 Python——脚本内部会使用隔离环境自动处理
- 只返回临时 URL 而不说明本地产物路径——默认应下载并返回 `downloaded_files`、`local_path`、`res_path`
- 3D 生成失败时，自行编造文件 URL
- 忘记说明文件 URL 有效期为 24 小时；本地下载文件不受此限制

## Prompt 参考

建筑文生3D 的**全量提示词目录**（85 栋，`config_id` 与 `asset_slug` 一一对应）、**统一风格前缀**、拼装公式与推荐参数见同目录 [`reference.md`](reference.md)。

Agent 生成任何建筑模型前必须：

1. 查表获取该 `config_id` 的「Prompt 主体描述」与 `asset_slug`
2. 按 `统一风格前缀 + 主体描述 + 占地后缀 + 通用技术后缀` 拼装完整 prompt
3. 低密住宅（`stone_cottage` / `wooden_cottage` / `house`）额外追加单层禁止约束
4. 不得省略统一风格前缀，以保证与已接入模型成套一致

## API 参考

- SDK 模块：`tencentcloud.ai3d.v20250513`
- 提交任务：`SubmitHunyuanTo3DProJob`
- 查询任务：`QueryHunyuanTo3DProJob`
- Endpoint：`ai3d.tencentcloudapi.com`

## 核心脚本

- `scripts/main.py` — 一站式生成，提交任务 + 自动轮询等待结果
- `scripts/submit_job.py` — 仅提交任务，返回 JobId
- `scripts/query_job.py` — 根据 JobId 查询/轮询任务状态和结果
- `scripts/_bootstrap.py` — 共享依赖初始化，优先 `uv`，退回 `python -m venv`
- `scripts/_download.py` — 共享产物下载，将模型和预览图保存到 Godot 项目目录并生成 `res://` 路径

## 依赖

- Python 3.7+
- `uv`（推荐，可选；未安装时脚本自动退回 `python -m venv`）
- `tencentcloud-sdk-python`（腾讯云 SDK，需包含 ai3d 模块）

通常无需手动安装依赖。若需要预热隔离环境，可执行任一查询/提交脚本；脚本会自动安装 SDK：

```bash
python3 <SKILL_DIR>/scripts/query_job.py "job-xxxxxxxxxxxx" --no-poll
```
