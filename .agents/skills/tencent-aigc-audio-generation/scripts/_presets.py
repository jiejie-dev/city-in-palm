# -*- coding: utf-8 -*-
"""City-in-Palm 短音效预设：单次事件音，落盘到 assets/audio/sfx/。"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict


@dataclass(frozen=True)
class AudioPreset:
    id: str
    display_name: str
    output_path: str
    used_by: str
    scene_type: str = "sfx"
    model_name: str = "Kling"
    model_version: str = "1.0"
    prompt_suffix: str = ""
    default_duration: int = 3


PROMPT_SUFFIX_SFX = (
    "short game sound effect, crisp and clear, single event not a full song, "
    "no vocals, suitable for UI or gameplay feedback, under 5 seconds feel, one-shot"
)

AUDIO_PRESETS: Dict[str, AudioPreset] = {
    "sfx_build": AudioPreset(
        id="sfx_build",
        display_name="建造确认音效",
        output_path="assets/audio/sfx/build_confirm.mp3",
        used_by="SoundEffects.build_sound、SoundEffectsManager.play_build()",
        default_duration=3,
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", positive construction confirm, hammer and wood tap, satisfying placement",
    ),
    "sfx_upgrade": AudioPreset(
        id="sfx_upgrade",
        display_name="升级音效",
        output_path="assets/audio/sfx/upgrade.mp3",
        used_by="SoundEffects.upgrade_sound、SoundEffectsManager.play_upgrade()",
        default_duration=3,
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", bright ascending chime, level up sparkle, rewarding progression",
    ),
    "sfx_ui_click": AudioPreset(
        id="sfx_ui_click",
        display_name="UI 点击音效",
        output_path="assets/audio/sfx/button_click.mp3",
        used_by="SoundEffects.button_click",
        default_duration=2,
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", soft modern UI click, subtle glass tap, clean interface feedback",
    ),
    "sfx_collect": AudioPreset(
        id="sfx_collect",
        display_name="资源收集音效",
        output_path="assets/audio/sfx/collect.mp3",
        used_by="SoundEffects.collect_sound",
        default_duration=2,
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", coin or resource pickup, light sparkle, rewarding but not annoying",
    ),
    "sfx_warning": AudioPreset(
        id="sfx_warning",
        display_name="警告/错误提示音",
        output_path="assets/audio/sfx/warning.mp3",
        used_by="UI 警告、操作失败反馈（需手动绑定 res://）",
        default_duration=2,
        prompt_suffix=PROMPT_SUFFIX_SFX
        + ", short alert beep, attention-grabbing but not harsh, single notification",
    ),
    "generic": AudioPreset(
        id="generic",
        display_name="通用短音效",
        output_path="assets/audio/generated/vod/{asset_slug}_{task_id}.mp3",
        used_by="通用短音效目录，Agent 需告知 res_path 供手动引用",
        default_duration=3,
        prompt_suffix=PROMPT_SUFFIX_SFX,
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
            "scene_type": preset.scene_type,
            "model_name": preset.model_name,
            "model_version": preset.model_version,
            "default_duration": preset.default_duration,
            "skill_scope": "short_sfx_only",
        }
    return result


def apply_preset_to_prompt(prompt: str, preset: AudioPreset) -> str:
    text = (prompt or "").strip()
    suffix = (preset.prompt_suffix or "").strip()
    if suffix and suffix.lower() not in text.lower():
        if text:
            return f"{text}, {suffix}"
        return suffix
    return text
