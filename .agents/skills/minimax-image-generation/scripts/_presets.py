# -*- coding: utf-8 -*-
"""City-in-Palm 素材预设：生成后落盘路径与引擎引用位置。"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, Optional


@dataclass(frozen=True)
class AssetPreset:
    id: str
    display_name: str
    output_path: str
    used_by: str
    aspect_ratio: str = "1:1"
    width: Optional[int] = 1024
    height: Optional[int] = 1024
    prompt_suffix: str = ""


PROMPT_SUFFIX_TERRAIN = (
    "seamless tileable texture, top-down orthographic 90 degree view, "
    "no perspective, uniform diffuse lighting, no vignette, no edge darkening, "
    "four edges must tile perfectly, modern realistic city builder game ground surface, "
    "PBR albedo texture, no buildings, no roads, no people, no watermark. "
    "NOTE: image-01 often fails true seamless output; after download run "
    "scripts/tools/generate_seamless_grass_albedo.py or validate edge mismatch."
)

PROMPT_SUFFIX_NORMAL = (
    "seamless tileable normal map, matching ground surface, "
    "moderate bump strength, top-down orthographic, no lighting baked in"
)

ASSET_PRESETS: Dict[str, AssetPreset] = {
    "grass": AssetPreset(
        id="grass",
        display_name="平原草皮 Albedo",
        output_path="assets/textures/terrain/grass_albedo.png",
        used_by="scripts/grid/grid_visualizer.gd → assets/shaders/grass_terrain.gdshader (grass_albedo)",
        prompt_suffix=PROMPT_SUFFIX_TERRAIN
        + ", natural short grass, light to medium green, subtle bare soil spots",
    ),
    "grass_normal": AssetPreset(
        id="grass_normal",
        display_name="平原草皮 Normal",
        output_path="assets/textures/terrain/grass_normal.png",
        used_by="scripts/grid/grid_visualizer.gd → assets/shaders/grass_terrain.gdshader (grass_normal)",
        prompt_suffix=PROMPT_SUFFIX_NORMAL + ", grass blade micro detail",
    ),
    "farmland": AssetPreset(
        id="farmland",
        display_name="农田 Albedo",
        output_path="assets/textures/terrain/farmland_albedo.png",
        used_by="未来农田地表材质（当前为程序化 tint，可扩展 terrain shader）",
        prompt_suffix=PROMPT_SUFFIX_TERRAIN
        + ", tilled farmland soil, warm brown furrows, subtle crop residue",
    ),
    "forest": AssetPreset(
        id="forest",
        display_name="森林地表 Albedo",
        output_path="assets/textures/terrain/forest_ground_albedo.png",
        used_by="森林格 TileType.FOREST 地表（可扩展 terrain shader）",
        prompt_suffix=PROMPT_SUFFIX_TERRAIN
        + ", forest floor, dark green moss and brown leaf litter, no tree trunks",
    ),
    "rock": AssetPreset(
        id="rock",
        display_name="岩石/山地 Albedo",
        output_path="assets/textures/terrain/rock_albedo.png",
        used_by="山地格 TileType.MOUNTAIN 地表（可扩展 terrain shader）",
        prompt_suffix=PROMPT_SUFFIX_TERRAIN
        + ", weathered rock ground, gray brown mix, walkable slope surface not cliff",
    ),
    "dirt": AssetPreset(
        id="dirt",
        display_name="裸土 Albedo",
        output_path="assets/textures/terrain/dirt_albedo.png",
        used_by="裸地/工地地表（道路边缘、建造区域）",
        prompt_suffix=PROMPT_SUFFIX_TERRAIN
        + ", compacted dirt and fine sand, light brown gray, subtle pebbles",
    ),
    "water_normal": AssetPreset(
        id="water_normal",
        display_name="水面 Normal",
        output_path="assets/textures/terrain/water_normal.png",
        used_by="assets/shaders/water_surface.gdshader（可选扩展）",
        prompt_suffix="seamless tileable water surface normal map, subtle ripples, top-down view",
    ),
    "ui_icon": AssetPreset(
        id="ui_icon",
        display_name="UI 图标",
        output_path="assets/textures/ui/generated/{asset_slug}.png",
        used_by="UI 面板图标（需手动绑定到场景/脚本）",
        aspect_ratio="1:1",
        width=512,
        height=512,
        prompt_suffix="game UI icon, clean background, modern flat-realistic style, centered subject",
    ),
    "concept": AssetPreset(
        id="concept",
        display_name="概念图/预览",
        output_path="assets/textures/generated/minimax/{asset_slug}_{task_id}.png",
        used_by="概念参考，不直接绑定引擎资源",
        aspect_ratio="16:9",
        prompt_suffix="city builder game concept art, modern realistic style",
    ),
    "generic": AssetPreset(
        id="generic",
        display_name="通用素材",
        output_path="assets/textures/generated/minimax/{asset_slug}_{task_id}.png",
        used_by="通用生成目录，Agent 需告知 res_path 供手动引用",
        aspect_ratio="1:1",
        width=1024,
        height=1024,
        prompt_suffix="",
    ),
}


def get_preset(preset_id: str) -> AssetPreset:
    key = (preset_id or "generic").strip().lower()
    if key not in ASSET_PRESETS:
        known = ", ".join(sorted(ASSET_PRESETS))
        raise ValueError(f"未知 preset: {preset_id!r}，可选: {known}")
    return ASSET_PRESETS[key]


def list_presets() -> Dict[str, dict]:
    result = {}
    for preset_id, preset in ASSET_PRESETS.items():
        result[preset_id] = {
            "display_name": preset.display_name,
            "output_path": preset.output_path,
            "used_by": preset.used_by,
            "aspect_ratio": preset.aspect_ratio,
            "width": preset.width,
            "height": preset.height,
        }
    return result
