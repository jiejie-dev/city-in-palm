# -*- coding: utf-8 -*-
"""City-in-Palm 音频素材预设：生成后落盘路径与引擎引用位置。"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, Optional


@dataclass(frozen=True)
class AudioPreset:
    id: str
    display_name: str
    output_path: str
    used_by: str
    is_instrumental: bool = True
    prompt_suffix: str = ""
    default_model: str = "music-2.6"


PROMPT_SUFFIX_BGM = (
    "instrumental background music for modern realistic city builder game, "
    "loopable feel, no vocals, balanced mix, suitable for mobile and desktop, "
    "no sudden loud peaks, polished production"
)

PROMPT_SUFFIX_AMBIENT = (
    "ambient environmental soundscape, subtle and non-intrusive, "
    "seamless loop feel, no vocals, low dynamic range, game ambience"
)

PROMPT_SUFFIX_SFX = (
    "short game sound effect, crisp and clear, single event not a full song, "
    "no vocals, suitable for UI or gameplay feedback, under 5 seconds feel"
)

AUDIO_PRESETS: Dict[str, AudioPreset] = {
    "bgm_main_menu": AudioPreset(
        id="bgm_main_menu",
        display_name="主菜单 BGM",
        output_path="assets/audio/music/main_menu_theme.mp3",
        used_by="MusicManager.main_menu_theme（docs/09-art-style-guide.md）",
        prompt_suffix=PROMPT_SUFFIX_BGM
        + ", warm and inviting, gentle piano and soft strings, hopeful city planning mood",
    ),
    "bgm_gameplay": AudioPreset(
        id="bgm_gameplay",
        display_name="游戏内 BGM",
        output_path="assets/audio/music/gameplay_theme.mp3",
        used_by="MusicManager.gameplay_theme",
        prompt_suffix=PROMPT_SUFFIX_BGM
        + ", calm productive atmosphere, light percussion, steady rhythm for building and management",
    ),
    "bgm_night": AudioPreset(
        id="bgm_night",
        display_name="夜间 BGM",
        output_path="assets/audio/music/night_theme.mp3",
        used_by="MusicManager.night_theme",
        prompt_suffix=PROMPT_SUFFIX_BGM
        + ", quiet night city, soft pads, distant subtle lights, relaxed and contemplative",
    ),
    "bgm_celebration": AudioPreset(
        id="bgm_celebration",
        display_name="庆典/里程碑 BGM",
        output_path="assets/audio/music/celebration_theme.mp3",
        used_by="MusicManager.celebration_theme、里程碑弹窗",
        prompt_suffix=PROMPT_SUFFIX_BGM
        + ", uplifting celebration, bright brass and strings, achievement unlocked feeling",
    ),
    "ambient_nature": AudioPreset(
        id="ambient_nature",
        display_name="自然环境音",
        output_path="assets/audio/ambient/nature_ambient.mp3",
        used_by="SoundEffects.nature_sound",
        prompt_suffix=PROMPT_SUFFIX_AMBIENT
        + ", birds, gentle wind, distant forest, peaceful countryside near city",
    ),
    "ambient_city": AudioPreset(
        id="ambient_city",
        display_name="城市环境音",
        output_path="assets/audio/ambient/city_traffic_ambient.mp3",
        used_by="SoundEffects.traffic_sound、ambient_sounds",
        prompt_suffix=PROMPT_SUFFIX_AMBIENT
        + ", soft urban hum, distant traffic, occasional horn far away, livable city",
    ),
    "sfx_build": AudioPreset(
        id="sfx_build",
        display_name="建造确认音效",
        output_path="assets/audio/sfx/build_confirm.mp3",
        used_by="SoundEffects.build_sound、SoundEffectsManager.play_build()",
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", positive construction confirm, hammer and wood tap, satisfying placement",
    ),
    "sfx_upgrade": AudioPreset(
        id="sfx_upgrade",
        display_name="升级音效",
        output_path="assets/audio/sfx/upgrade.mp3",
        used_by="SoundEffects.upgrade_sound、SoundEffectsManager.play_upgrade()",
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", bright ascending chime, level up sparkle, rewarding progression",
    ),
    "sfx_ui_click": AudioPreset(
        id="sfx_ui_click",
        display_name="UI 点击音效",
        output_path="assets/audio/sfx/button_click.mp3",
        used_by="SoundEffects.button_click",
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", soft modern UI click, subtle glass tap, clean interface feedback",
    ),
    "sfx_collect": AudioPreset(
        id="sfx_collect",
        display_name="资源收集音效",
        output_path="assets/audio/sfx/collect.mp3",
        used_by="SoundEffects.collect_sound",
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", coin or resource pickup, light sparkle, rewarding but not annoying",
    ),
    "generic": AudioPreset(
        id="generic",
        display_name="通用音频",
        output_path="assets/audio/generated/minimax/{asset_slug}_{task_id}.mp3",
        used_by="通用生成目录，Agent 需告知 res_path 供手动引用",
        prompt_suffix="",
    ),
}


def get_preset(preset_id: str) -> AudioPreset:
    key = (preset_id or "generic").strip().lower()
    if key not in AUDIO_PRESETS:
        known = ", ".join(sorted(AUDIO_PRESETS))
        raise ValueError(f"未知 preset: {preset_id!r}，可选: {known}")
    return AUDIO_PRESETS[key]


def list_presets() -> Dict[str, dict]:
    result = {}
    for preset_id, preset in AUDIO_PRESETS.items():
        result[preset_id] = {
            "display_name": preset.display_name,
            "output_path": preset.output_path,
            "used_by": preset.used_by,
            "is_instrumental": preset.is_instrumental,
            "default_model": preset.default_model,
        }
    return result
