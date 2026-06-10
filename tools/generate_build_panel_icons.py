#!/usr/bin/env python3
"""Generate build-panel SVG icons matching HUD tool icon style."""

from __future__ import annotations

import hashlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILDINGS_DIR = ROOT / "resources" / "buildings"
BUILDING_ICON_DIR = ROOT / "assets" / "ui" / "icons" / "buildings"
SUBCATEGORY_ICON_DIR = ROOT / "assets" / "ui" / "icons" / "subcategories"
UI_ICON_DIR = ROOT / "assets" / "ui" / "icons" / "ui"

STROKE = "#EAF4FF"
STROKE_W = "1.2"

CATEGORY_COLORS = {
    0: "#8EA4B8",  # ROAD
    1: "#6EC6FF",  # TRANSPORTATION
    2: "#FF9E6D",  # RESIDENTIAL
    3: "#FFD166",  # COMMERCIAL
    4: "#A0AEC0",  # INDUSTRIAL
    5: "#7BC67E",  # AGRICULTURE
    6: "#FF6B8A",  # HEALTHCARE
    7: "#9B8CFF",  # EDUCATION
    8: "#C9B37E",  # CIVIC
    9: "#4FC3F7",  # WATER
    10: "#FFE066",  # POWER
    11: "#B08968",  # LOGISTICS
    12: "#66BB6A",  # PARKS
    13: "#F4A261",  # SPECIAL
}

SUBCATEGORY_SHAPES = {
    "低密住宅": "house_small",
    "中密住宅": "apartment",
    "高密住宅": "tower",
    "高级住宅": "villa",
    "零售": "shop",
    "市场": "stall",
    "商场": "mall",
    "交易中心": "exchange",
    "诊所": "clinic",
    "医院": "hospital",
    "急救中心": "ambulance",
    "公共卫生": "health",
    "小学": "school_small",
    "中学": "school_mid",
    "大学": "university",
    "研究所": "lab",
    "火力发电": "coal_plant",
    "水力发电": "hydro",
    "天然气发电": "gas_plant",
    "风力发电": "wind",
    "太阳能发电": "solar",
    "地热发电": "geo",
    "核能发电": "nuclear",
    "输配电与储能": "grid",
    "取水": "well",
    "净水": "purify",
    "排污": "drain",
    "污水处理": "sewage",
    "独立管线": "pipe",
    "小型道路": "road_small",
    "中型道路": "road_mid",
    "大型道路": "road_large",
    "快速路": "highway",
    "特殊道路": "road_special",
    "公交": "bus",
    "客运铁路": "passenger_rail",
    "货运铁路": "freight_rail",
    "港口": "harbor",
    "机场": "airport",
    "枢纽": "hub",
    "资源采集": "mine",
    "加工制造": "factory",
    "高级制造": "advanced_factory",
    "污染控制": "filter",
    "农场": "farm",
    "畜牧": "ranch",
    "渔业": "fish",
    "温室": "greenhouse",
    "农业加工": "mill",
    "行政": "city_hall",
    "警察": "police",
    "消防": "fire",
    "垃圾处理": "trash",
    "行政服务": "service",
    "仓库": "warehouse",
    "物流中心": "logistics",
    "货运站": "freight",
    "配送中心": "delivery",
    "公园": "park",
    "体育馆": "stadium",
    "广场": "plaza",
    "文化设施": "culture",
    "地标": "landmark",
    "纪念建筑": "monument",
    "剧情建筑": "story",
}


def svg_wrap(body: str) -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">\n'
        f"{body}\n"
        "</svg>\n"
    )


def shape_paths(shape: str, fill: str, accent: str) -> str:
    s = STROKE
    w = STROKE_W
    shapes = {
        "house_small": f'<path d="M12 5 L19 11 V19 H5 V11 Z" fill="{fill}" stroke="{s}" stroke-width="{w}" stroke-linejoin="round"/><rect x="10" y="13" width="4" height="6" rx="0.6" fill="{accent}"/>',
        "apartment": f'<rect x="6" y="6" width="12" height="14" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="8" y="8" width="3" height="3" fill="{accent}"/><rect x="13" y="8" width="3" height="3" fill="{accent}"/><rect x="8" y="13" width="3" height="3" fill="{accent}"/><rect x="13" y="13" width="3" height="3" fill="{accent}"/>',
        "tower": f'<rect x="8" y="4" width="8" height="16" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="10" y="7" width="4" height="2" fill="{accent}"/><rect x="10" y="11" width="4" height="2" fill="{accent}"/><rect x="10" y="15" width="4" height="2" fill="{accent}"/>',
        "villa": f'<path d="M5 12 L12 5 L19 12 V19 H5 Z" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="9" y="14" width="6" height="5" fill="{accent}"/>',
        "shop": f'<rect x="5" y="9" width="14" height="10" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><path d="M5 9 L12 4 L19 9" stroke="{s}" stroke-width="{w}"/>',
        "road_small": f'<rect x="4" y="10" width="16" height="4" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><line x1="12" y1="10" x2="12" y2="14" stroke="{accent}" stroke-width="1" stroke-dasharray="2 2"/>',
        "road_mid": f'<rect x="3" y="9" width="18" height="6" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><line x1="8" y1="9" x2="8" y2="15" stroke="{accent}"/><line x1="16" y1="9" x2="16" y2="15" stroke="{accent}"/>',
        "road_large": f'<rect x="2" y="8" width="20" height="8" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><line x1="12" y1="8" x2="12" y2="16" stroke="{accent}" stroke-width="1.5"/>',
        "highway": f'<path d="M3 14 Q12 8 21 14" stroke="{fill}" stroke-width="4" stroke-linecap="round"/><path d="M3 14 Q12 8 21 14" stroke="{s}" stroke-width="{w}"/>',
        "wind": f'<circle cx="12" cy="12" r="2" fill="{accent}"/><path d="M12 12 L12 5" stroke="{fill}" stroke-width="2" stroke-linecap="round"/><path d="M12 12 L18 16" stroke="{fill}" stroke-width="2" stroke-linecap="round"/><path d="M12 12 L6 16" stroke="{fill}" stroke-width="2" stroke-linecap="round"/>',
        "solar": f'<rect x="4" y="8" width="16" height="10" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><line x1="6" y1="11" x2="18" y2="11" stroke="{accent}"/><line x1="6" y1="14" x2="18" y2="14" stroke="{accent}"/>',
        "nuclear": f'<path d="M12 4 C8 8 8 12 12 20 C16 12 16 8 12 4 Z" fill="{fill}" stroke="{s}" stroke-width="{w}"/><circle cx="12" cy="11" r="2" fill="{accent}"/>',
        "bus": f'<rect x="5" y="8" width="14" height="9" rx="2" fill="{fill}" stroke="{s}" stroke-width="{w}"/><circle cx="8" cy="18" r="1.5" fill="{accent}"/><circle cx="16" cy="18" r="1.5" fill="{accent}"/>',
        "airport": f'<path d="M4 14 L20 14" stroke="{fill}" stroke-width="3" stroke-linecap="round"/><path d="M12 6 L10 14 L14 14 Z" fill="{accent}" stroke="{s}" stroke-width="{w}"/>',
        "harbor": f'<path d="M4 16 L20 16" stroke="{fill}" stroke-width="2"/><path d="M8 16 L10 8 L14 8 L16 16" fill="{accent}" stroke="{s}" stroke-width="{w}"/>',
        "mine": f'<path d="M6 18 L12 6 L18 18 Z" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="10" y="12" width="4" height="6" fill="{accent}"/>',
        "factory": f'<rect x="5" y="10" width="14" height="8" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="8" y="5" width="3" height="5" fill="{accent}"/><rect x="13" y="7" width="3" height="3" fill="{accent}"/>',
        "farm": f'<rect x="4" y="12" width="16" height="6" fill="{fill}" stroke="{s}" stroke-width="{w}"/><path d="M8 12 L8 7 L12 12" fill="{accent}" stroke="{s}" stroke-width="{w}"/>',
        "park": f'<circle cx="12" cy="14" r="4" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="11" y="6" width="2" height="8" fill="{accent}"/>',
        "warehouse": f'<rect x="5" y="8" width="14" height="11" rx="1" fill="{fill}" stroke="{s}" stroke-width="{w}"/><rect x="10" y="12" width="4" height="7" fill="{accent}"/>',
        "landmark": f'<polygon points="12,4 16,10 14,20 10,20 8,10" fill="{fill}" stroke="{s}" stroke-width="{w}"/>',
    }
    if shape in shapes:
        return shapes[shape]
    return f'<rect x="6" y="6" width="12" height="12" rx="2" fill="{fill}" stroke="{s}" stroke-width="{w}"/><circle cx="12" cy="12" r="3" fill="{accent}"/>'


def variation_overlay(seed: str, accent: str) -> str:
    digest = hashlib.md5(seed.encode()).hexdigest()
    idx = int(digest[:2], 16) % 4
    overlays = [
        f'<rect x="16" y="5" width="3" height="3" rx="0.5" fill="{accent}"/>',
        f'<circle cx="7" cy="7" r="1.5" fill="{accent}"/>',
        f'<path d="M17 17 L20 20" stroke="{accent}" stroke-width="1.5" stroke-linecap="round"/>',
        f'<rect x="5" y="16" width="4" height="2" rx="0.5" fill="{accent}"/>',
    ]
    return overlays[idx]


def slugify(text: str) -> str:
    mapping = {
        "低密住宅": "low_density_housing",
        "中密住宅": "mid_density_housing",
        "高密住宅": "high_density_housing",
        "高级住宅": "luxury_housing",
        "零售": "retail",
        "市场": "market",
        "商场": "mall",
        "交易中心": "trade_center",
        "诊所": "clinic",
        "医院": "hospital",
        "急救中心": "emergency",
        "公共卫生": "public_health",
        "小学": "elementary",
        "中学": "middle_school",
        "大学": "university",
        "研究所": "research",
        "火力发电": "coal_power",
        "水力发电": "hydro_power",
        "天然气发电": "gas_power",
        "风力发电": "wind_power",
        "太阳能发电": "solar_power",
        "地热发电": "geo_power",
        "核能发电": "nuclear_power",
        "输配电与储能": "grid_storage",
        "取水": "water_intake",
        "净水": "water_purify",
        "排污": "sewage_outlet",
        "污水处理": "sewage_treatment",
        "独立管线": "pipeline",
        "小型道路": "road_small",
        "中型道路": "road_medium",
        "大型道路": "road_large",
        "快速路": "expressway",
        "特殊道路": "road_special",
        "公交": "bus",
        "客运铁路": "passenger_rail",
        "货运铁路": "freight_rail",
        "港口": "harbor",
        "机场": "airport",
        "枢纽": "transport_hub",
        "资源采集": "extraction",
        "加工制造": "manufacturing",
        "高级制造": "advanced_mfg",
        "污染控制": "pollution_control",
        "农场": "farm",
        "畜牧": "ranch",
        "渔业": "fishery",
        "温室": "greenhouse",
        "农业加工": "agri_processing",
        "行政": "administration",
        "警察": "police",
        "消防": "fire",
        "垃圾处理": "waste",
        "行政服务": "admin_service",
        "仓库": "warehouse",
        "物流中心": "logistics_center",
        "货运站": "freight_station",
        "配送中心": "distribution",
        "公园": "park",
        "体育馆": "stadium",
        "广场": "plaza",
        "文化设施": "culture",
        "地标": "landmark",
        "纪念建筑": "monument",
        "剧情建筑": "story",
    }
    return mapping.get(text, re.sub(r"[^a-z0-9]+", "_", text.lower()))


def write_svg(path: Path, body: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(svg_wrap(body), encoding="utf-8")


def write_import(path: Path) -> None:
    import_path = path.with_suffix(path.suffix + ".import")
    rel = path.as_posix().replace(str(ROOT.as_posix()) + "/", "res://")
    imported = f"res://.godot/imported/{path.name}-{hashlib.md5(rel.encode()).hexdigest()[:16]}.ctex"
    content = f"""[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://{hashlib.md5(rel.encode()).hexdigest()[:13]}"
path="{imported}"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{rel}"
dest_files=["{imported}"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
svg/scale=4.0
editor/scale_with_editor_scale=false
editor/convert_colors_with_editor_theme=false
"""
    import_path.write_text(content, encoding="utf-8")


def generate_lock_icon() -> None:
    body = (
        f'<rect x="8" y="11" width="8" height="9" rx="1.2" fill="#FFD166" stroke="{STROKE}" stroke-width="{STROKE_W}"/>'
        f'<path d="M9.5 11 V9.5 C9.5 7.5 11 6 12 6 C13 6 14.5 7.5 14.5 9.5 V11" '
        f'stroke="{STROKE}" stroke-width="{STROKE_W}" stroke-linecap="round" fill="none"/>'
        f'<circle cx="12" cy="15.5" r="1.2" fill="#8B6914"/>'
    )
    path = UI_ICON_DIR / "lock.svg"
    write_svg(path, body)
    write_import(path)


def generate_subcategory_icons() -> dict[str, str]:
    slug_map: dict[str, str] = {}
    for name, shape in SUBCATEGORY_SHAPES.items():
        slug = slugify(name)
        slug_map[name] = slug
        fill = "#6EC6FF"
        accent = "#EAF4FF"
        body = shape_paths(shape, fill, accent)
        path = SUBCATEGORY_ICON_DIR / f"{slug}.svg"
        write_svg(path, body)
        write_import(path)
    return slug_map


def parse_building(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    def grab(pattern: str, default: str = "") -> str:
        m = re.search(pattern, text, re.M)
        return m.group(1) if m else default
    return {
        "id": grab(r'^id = "(.+?)"'),
        "category": int(grab(r"^category = (\d+)", "2")),
        "subcategory": grab(r'^subcategory = "(.+?)"'),
    }


def generate_building_icons() -> None:
    for path in sorted(BUILDINGS_DIR.glob("*.tres")):
        info = parse_building(path)
        building_id = info["id"]
        if not building_id:
            continue
        category = info["category"]
        subcategory = info["subcategory"]
        fill = CATEGORY_COLORS.get(category, "#A0AEC0")
        accent = "#EAF4FF"
        shape = SUBCATEGORY_SHAPES.get(subcategory, "house_small")
        body = shape_paths(shape, fill, accent) + variation_overlay(building_id, accent)
        out = BUILDING_ICON_DIR / f"{building_id}.svg"
        write_svg(out, body)
        write_import(out)


def main() -> None:
    generate_lock_icon()
    generate_subcategory_icons()
    generate_building_icons()
    print(f"Generated icons under {BUILDING_ICON_DIR.parent}")


if __name__ == "__main__":
    main()
