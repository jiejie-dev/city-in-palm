# MiniMax 游戏音频 Prompt 参考

本文件供 Agent 构造 `--prompt` 时使用。`--preset` 会自动追加 BGM/环境音/音效的技术后缀。

## 通用后缀（已由 preset 自动添加，无需重复写）

**BGM：**

```
instrumental background music, loopable, no vocals, balanced mix,
modern realistic city builder game, no sudden loud peaks
```

**环境音：**

```
ambient soundscape, subtle, seamless loop feel, low dynamic range, no vocals
```

**音效：**

```
short game sound effect, single event, crisp, no vocals, under 5 seconds feel
```

## 分类型 Prompt 模板

### bgm_main_menu（主菜单）

```
Warm and inviting, gentle piano and soft strings,
hopeful city planning mood, slow to medium tempo
```

中文辅助：

```
温暖邀请感，轻柔钢琴与弦乐，城市规划的希望感，慢到中速
```

### bgm_gameplay（游戏内）

```
Calm productive atmosphere, light percussion and pads,
steady rhythm for building and resource management, unobtrusive
```

### bgm_night（夜间）

```
Quiet night city, soft synth pads, distant subtle lights,
relaxed contemplative mood, very low energy
```

### bgm_celebration（庆典/里程碑）

```
Uplifting celebration, bright brass and strings,
achievement unlocked feeling, short energetic peak then resolve
```

### ambient_nature（自然环境）

```
Peaceful countryside near city, gentle birds, soft wind,
occasional rustling leaves, no music melody
```

### ambient_city（城市环境）

```
Soft urban hum, distant traffic, occasional far horn,
livable mid-size city, no speech
```

### sfx_build（建造确认）

```
Positive construction confirm, light hammer and wood tap,
satisfying placement feedback, single hit
```

### sfx_upgrade（升级）

```
Bright ascending chime, level up sparkle,
rewarding progression, two-note rise
```

### sfx_ui_click（UI 点击）

```
Soft modern glass UI tap, clean interface feedback,
very short, neutral pitch
```

### sfx_collect（资源收集）

```
Light coin or resource pickup, subtle sparkle,
rewarding but not annoying, single event
```

## 推荐生成参数

| 类型 | preset | model | instrumental |
|------|--------|-------|--------------|
| 主菜单/游戏 BGM | bgm_* | music-2.6 | true（默认） |
| 环境音 | ambient_* | music-2.6 | true |
| UI/建造音效 | sfx_* | music-2.6 | true |
| 主题曲（有人声） | generic | music-2.6 | false（`--vocal`） |
| 翻唱 | cover | music-cover | 视参考曲 |

## 带歌词流程（可选）

游戏 BGM 通常 **不需要歌词**。若需要主题曲：

```bash
# 1. 仅生成歌词（可选预览）
python3 scripts/main.py --mode lyrics --prompt "方寸天地城市建造游戏主题曲，希望与建设"

# 2. 一步：自动写词 + 谱曲
python3 scripts/main.py \
  --preset generic --asset-name city_anthem --vocal \
  --generate-lyrics --lyrics-theme "城市建造，希望与未来" \
  --prompt "Mandopop, Inspirational, Modern"
```

## 生成后接入 Godot

1. 确认 `primary_res_path` 与 preset 表一致
2. 运行 `godot --headless --path . --import`
3. BGM：在 `MusicManager` 或主菜单/游戏场景绑定 `AudioStreamPlayer.stream`
4. 音效：扩展 `SoundEffects` Resource 或替换 `SoundEffectsManager` 中的程序化 tone
5. MP3 在 Godot 4 GL Compatibility 下可直接作为 `AudioStream` 使用

## 翻唱注意

- **一步翻唱**：`--mode cover --audio-url <公网URL> --prompt <风格>`
- **两步翻唱**：先 `--mode cover-preprocess` 获取 `cover_feature_id` 与 `formatted_lyrics`，编辑歌词后用 `--cover-feature-id` + `--lyrics` 生成
- `cover_feature_id` 有效期 **24 小时**
- 使用 `cover_feature_id` 时勿同时传 `audio_url`

## 计费提示

- `music-2.6-free` / `music-cover-free`：新用户免费试用
- 翻唱前处理接口 **免费**（不计费）
- 详见 [产品定价](https://platform.minimaxi.com/guides/pricing-paygo#音乐)
