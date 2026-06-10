# 腾讯云 VOD 短音效 Prompt 参考

本文件供 Agent 构造 **短音效（sfx）** 的 `--prompt` 时使用。`--preset` 会自动追加单次事件音技术后缀。

> **BGM / 长纯音乐 / 背景音乐** 请使用 `minimax-music-generation`，不要在本技能中生成。

## 默认参数

| 项 | 推荐值 |
|----|--------|
| `--scene-type` | 固定 `sfx` |
| `--model-name` | `Kling` |
| `--model-version` | `1.0` |
| `--duration` | 2–5 秒（单次事件） |

## 通用后缀（已由 preset 自动添加）

```
short game sound effect, single event, crisp, no vocals, under 5 seconds feel, one-shot
```

## 分类型 Prompt 模板

### sfx_ui_click（UI 点击）

```
Soft modern glass UI tap, clean and subtle, single click
```

### sfx_build（建造确认）

```
Positive construction confirm, light hammer and wood tap, satisfying single placement
```

### sfx_warning（警告/错误）

```
Short alert notification, attention-grabbing but not harsh, single beep
```

### 敲击 / 键盘

```
Mechanical keyboard single key press, crisp tactile click, one hit only
```

```
Wooden knock on door, single tap, dry and close
```

### 收集 / 升级

```
Coin pickup sparkle, light rewarding chime, very short
```

```
Bright ascending level-up chime, short celebratory burst
```

## 参考视频生成短音效

```bash
python3 scripts/main.py \
  --scene-type sfx \
  --prompt "根据视频生成匹配的短促动作音效，单次事件" \
  --duration 3 \
  --video-infos '[{"Type":"Url","Url":"https://example.com/ref.mp4"}]'
```

## 与 MiniMax 技能的分工

| 需求 | 使用技能 |
|------|----------|
| 点击、敲击、键盘、警告、建造确认等 **短音效** | **本技能** |
| 主菜单 BGM、游戏内背景音乐、纯音乐、长环境铺底 | `minimax-music-generation` |
