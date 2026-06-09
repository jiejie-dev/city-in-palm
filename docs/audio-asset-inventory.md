# 音频资产清单

> 方寸天地 (City-in-Palm) 游戏音频需求总表。用于跟踪生成进度、落盘路径与引擎接入状态。  
> 生成工具：`.agents/skills/minimax-music-generation/`（MiniMax Music 2.6）  
> 设计参考：`docs/09-art-style-guide.md` § 音频设计

## 状态图例

| 标记 | 含义 |
|------|------|
| ✅ 已生成 | 文件已落盘至 `assets/audio/` |
| ✅ 已接入 | 代码中已引用并可在游戏中播放 |
| ✂️ 已裁剪 | API 原片过长，已用 `ffmpeg` 裁为短音效 |
| ⏳ 待生成 | 尚未调用 MiniMax API |
| 🔇 程序化 | 暂无资产，使用 `SoundEffectsManager` 合成 tone |
| ⚠️ 待接入 | 文件已有，代码尚未绑定 |

## 目录结构

```
assets/audio/
├── music/          # BGM（循环播放）
├── ambient/        # 环境音（循环/叠加）
└── sfx/            # 短音效（单次触发）
```

---

## 一、背景音乐（BGM）

| ID | 显示名 | 落盘路径 | Skill Preset | 生成 | 接入 | 说明 |
|----|--------|----------|--------------|------|------|------|
| `bgm_main_menu` | 主菜单 BGM | `assets/audio/music/main_menu_theme.mp3` | `bgm_main_menu` | ✅ | ✅ | `MusicManager.play_main_menu()`，主菜单 `_ready` |
| `bgm_gameplay` | 日间游戏 BGM | `assets/audio/music/gameplay_theme.mp3` | `bgm_gameplay` | ✅ | ✅ | 游戏内 06:00–18:00 自动播放 |
| `bgm_night` | 夜间游戏 BGM | `assets/audio/music/night_theme.mp3` | `bgm_night` | ✅ | ✅ | 游戏内 18:00–06:00 自动切换 |
| `bgm_celebration` | 庆典/里程碑 BGM | `assets/audio/music/celebration_theme.mp3` | `bgm_celebration` | ⏳ | ⏳ | 里程碑达成、城市升级弹窗（暂用 Toast 通知） |

**生成命令示例：**

```bash
python3 .agents/skills/minimax-music-generation/scripts/main.py \
  --preset bgm_celebration \
  --prompt "Uplifting celebration, bright brass, achievement unlocked, loopable"
```

---

## 二、环境音（Ambient）

| ID | 显示名 | 落盘路径 | Skill Preset | 生成 | 接入 | 说明 |
|----|--------|----------|--------------|------|------|------|
| `ambient_nature` | 自然环境音 | `assets/audio/ambient/nature_ambient.mp3` | `ambient_nature` | ⏳ | ⏳ | 森林/农田格附近可选叠加 |
| `ambient_city` | 城市环境音 | `assets/audio/ambient/city_traffic_ambient.mp3` | `ambient_city` | ⏳ | ⏳ | 城市中心区低音量环境层 |

> 环境音需独立 `AudioStreamPlayer` 与 BGM 混音；Phase 2 再接入 `game_scene` 3D 环境。

---

## 三、建筑音效

| ID | 显示名 | 落盘路径 | Skill Preset | 生成 | 接入 | 说明 |
|----|--------|----------|--------------|------|------|------|
| `sfx_build` | 建造确认 | `assets/audio/sfx/build_confirm.mp3` | `sfx_build` | ✅ ✂️ | ✅ | `SoundEffectsManager.play_build()`，`building_object.gd` 建造完成 |
| `sfx_upgrade` | 建筑升级 | `assets/audio/sfx/upgrade.mp3` | `sfx_upgrade` | ⏳ | 🔇 | 升级完成时播放 |
| `sfx_demolish` | 拆除 | `assets/audio/sfx/demolish.mp3` | — | ⏳ | 🔇 | 推土机/拆除确认后播放 |

**裁剪说明：** MiniMax Music API 常返回 1–2 分钟成片。短音效生成后需裁剪：

```bash
ffmpeg -y -i assets/audio/sfx/<source>.mp3 -t 0.8 \
  -af "afade=t=out:st=0.5:d=0.3" assets/audio/sfx/<target>.mp3
```

---

## 四、UI 音效

| ID | 显示名 | 落盘路径 | Skill Preset | 生成 | 接入 | 说明 |
|----|--------|----------|--------------|------|------|------|
| `sfx_ui_click` | 按钮点击 | `assets/audio/sfx/button_click.mp3` | `sfx_ui_click` | ✅ ✂️ | ✅ | 主菜单 + HUD 交互按钮；原片 ~130s，已裁至 ~0.29s |
| `sfx_ui_hover` | 按钮悬停 | `assets/audio/sfx/button_hover.mp3` | — | ⏳ | ⏳ | 可选，强度宜极低 |
| `sfx_menu_open` | 菜单打开 | `assets/audio/sfx/menu_open.mp3` | — | ⏳ | ⏳ | 系统菜单、模态框 `open_modal()` |
| `sfx_menu_close` | 菜单关闭 | `assets/audio/sfx/menu_close.mp3` | — | ⏳ | ⏳ | 模态框 `close_modal()` |

---

## 五、资源与经济音效

| ID | 显示名 | 落盘路径 | Skill Preset | 生成 | 接入 | 说明 |
|----|--------|----------|--------------|------|------|------|
| `sfx_collect` | 资源收集 | `assets/audio/sfx/collect.mp3` | `sfx_collect` | ⏳ | 🔇 | 生产 tick、资源到账 |
| `sfx_trade` | 交易成交 | `assets/audio/sfx/trade.mp3` | — | ⏳ | 🔇 | `MarketManager` 自动交易 |
| `sfx_coin` | 金币获得 | `assets/audio/sfx/coin.mp3` | — | ⏳ | ⏳ | 里程碑奖励、出售资源 |

---

## 六、代码接入映射

| 系统 | 脚本 | 当前行为 |
|------|------|----------|
| BGM | `scripts/audio/music_manager.gd` | Autoload；主菜单 / 日间 / 夜间切换 |
| 音效 | `scripts/audio/sound_effects_manager.gd` | Autoload；`play_build` / `play_ui_click` 优先资产，其余 tone |
| 主菜单 | `scripts/ui/main_menu.gd` | BGM + 按钮点击音 |
| 游戏场景 | `scripts/game_scene.gd` | 进入时 `play_gameplay()` |
| 建造完成 | `scripts/building/building_object.gd` | 调用 `SoundEffectsManager.play_build()` |

### 待扩展 API（`SoundEffectsManager`）

```gdscript
play_upgrade()      # → upgrade.mp3
play_demolish()     # → demolish.mp3
play_trade()        # → trade.mp3
play_production_tick()  # → collect.mp3（可选极短）
play_menu_open()    # → menu_open.mp3
play_menu_close()   # → menu_close.mp3
```

---

## 七、生成优先级（建议顺序）

| 优先级 | 资产 | 理由 |
|--------|------|------|
| P0 | ~~主菜单/游戏/夜间 BGM~~、~~建造~~、~~UI 点击~~ | **已完成** |
| P1 | `bgm_celebration`、`sfx_upgrade`、`sfx_demolish` | 里程碑与建筑管理反馈 |
| P2 | `sfx_menu_open/close`、`sfx_collect`、`sfx_trade` | 市场、模态框、经济循环 |
| P3 | `ambient_nature`、`ambient_city`、`sfx_ui_hover` | 氛围增强 |

---

## 八、Manifest 与元数据

每次通过 Skill 生成会写入 `*.minimax.json`（同目录），记录 `task_id`、`prompt`、`preset`、`res_path`。

已存在 manifest：

- `assets/audio/music/bgm_main_menu.minimax.json`
- `assets/audio/music/build.minimax.json`（gameplay）
- `assets/audio/music/night.minimax.json`
- `assets/audio/sfx/*.minimax.json`（build、ui_click）

---

## 九、注意事项

1. **短音效勿直接用 Music API 原片**：默认成片 60–130 秒，必须裁剪或换专用音效源。
2. **时长守卫**：`SoundEffectsManager` 对 UI 点击限制 ≤2s、一般 SFX ≤3s，超长自动回退 tone。
3. **Godot 导入**：新增 MP3 后执行 `godot --headless --path . --import`。
4. **循环 BGM**：`MusicManager` 对 `AudioStreamMP3` 设置 `loop = true`。
5. **音量**：主音量由 `SettingsManager.master_volume` 控制 Master 总线。

---

## 变更记录

| 日期 | 变更 |
|------|------|
| 2026-06-10 | 初版清单；标记已生成 5 项 BGM/SFX 及接入状态 |
