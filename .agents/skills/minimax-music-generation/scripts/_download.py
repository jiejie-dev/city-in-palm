# -*- coding: utf-8 -*-

import json
import re
import shutil
from pathlib import Path
from typing import List, Optional
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen

from _presets import AudioPreset, get_preset


DEFAULT_OUTPUT_ROOT = Path("assets") / "audio" / "generated" / "minimax"
USER_AGENT = "city-in-palm-minimax-music-skill/1.0"
DEFAULT_ASSET_SLUG = "track"


class DownloadError(Exception):
    pass


def find_project_root(start=None):
    starts = []
    if start:
        starts.append(Path(start).expanduser().resolve())
    starts.append(Path.cwd().resolve())
    starts.append(Path(__file__).resolve())

    for item in starts:
        current = item if item.is_dir() else item.parent
        for candidate in (current, *current.parents):
            if (candidate / "project.godot").exists():
                return candidate

    return Path.cwd().resolve()


def derive_asset_slug(asset_name=None, prompt=None, preset_id=None):
    for value in (asset_name, _slug_from_prompt(prompt), preset_id):
        slug = _safe_slug(value)
        if slug and slug not in ("generic", "bgm", "sfx"):
            return slug
    if preset_id:
        slug = _safe_slug(preset_id)
        if slug:
            return slug
    return DEFAULT_ASSET_SLUG


def resolve_output_path(
    preset_id=None,
    output_dir=None,
    output_file=None,
    asset_slug=None,
    task_id=None,
    project_root=None,
):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    task = _safe_name(task_id or "latest")

    if output_file:
        target = Path(output_file).expanduser()
        if not target.is_absolute():
            target = root / target
        return target.resolve()

    if output_dir:
        target_dir = Path(output_dir).expanduser()
        if not target_dir.is_absolute():
            target_dir = root / target_dir
        target_dir.mkdir(parents=True, exist_ok=True)
        return (target_dir / f"{slug}.mp3").resolve()

    preset = get_preset(preset_id or "generic")
    rel = preset.output_path.format(asset_slug=slug, task_id=task)
    return (root / rel).resolve()


def save_audio(
    audio_payload,
    *,
    output_format,
    output_path,
    project_root=None,
):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target = Path(output_path).expanduser().resolve()
    target.parent.mkdir(parents=True, exist_ok=True)

    if output_format == "hex":
        _write_hex_audio(audio_payload, target)
    else:
        _download_url(audio_payload, target)

    return {
        "local_path": str(target.resolve()),
        "res_path": res_path_for(target, root),
    }


def write_asset_manifest(
    output_dir,
    result,
    asset_slug,
    task_id,
    prompt=None,
    preset_id=None,
    project_root=None,
):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target_dir = Path(output_dir).expanduser().resolve()
    target_dir.mkdir(parents=True, exist_ok=True)

    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    manifest_path = target_dir / f"{slug}.minimax.json"
    preset = None
    try:
        preset = get_preset(preset_id or "generic")
    except ValueError:
        preset = None

    manifest = {
        "asset_slug": slug,
        "task_id": str(task_id or ""),
        "prompt": prompt or "",
        "preset": preset_id or "generic",
        "preset_display_name": preset.display_name if preset else "",
        "used_by": preset.used_by if preset else "",
        "output_dir": str(target_dir),
        "output_res_dir": res_path_for(target_dir, root),
        "saved_files": result.get("saved_files", []),
        "generation": result.get("generation", {}),
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")

    manifest_info = {"local_path": str(manifest_path.resolve())}
    manifest_res_path = res_path_for(manifest_path, root)
    if manifest_res_path:
        manifest_info["res_path"] = manifest_res_path
    return manifest_info


def preset_info(preset_id: str) -> dict:
    preset = get_preset(preset_id)
    root = find_project_root()
    slug = "example"
    resolved = resolve_output_path(
        preset_id=preset.id,
        asset_slug=slug,
        task_id="task_id",
        project_root=root,
    )
    return {
        "id": preset.id,
        "display_name": preset.display_name,
        "template_output_path": preset.output_path,
        "example_output_path": str(resolved),
        "example_res_path": res_path_for(resolved, root),
        "used_by": preset.used_by,
        "is_instrumental": preset.is_instrumental,
        "default_model": preset.default_model,
    }


def res_path_for(path, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    resolved = Path(path).expanduser().resolve()
    try:
        rel = resolved.relative_to(root)
    except ValueError:
        return ""
    return "res://" + rel.as_posix()


def apply_preset_to_prompt(prompt: str, preset: AudioPreset) -> str:
    text = (prompt or "").strip()
    suffix = (preset.prompt_suffix or "").strip()
    if suffix and suffix.lower() not in text.lower():
        if text:
            return f"{text}, {suffix}"
        return suffix
    return text


def _write_hex_audio(hex_data: str, target_path: Path):
    import binascii

    payload = hex_data.strip()
    if payload.startswith("0x"):
        payload = payload[2:]
    payload = re.sub(r"\s+", "", payload)
    try:
        raw = binascii.unhexlify(payload)
    except binascii.Error as err:
        raise DownloadError(f"hex 音频解码失败: {err}") from err

    if not target_path.suffix:
        target_path = target_path.with_suffix(".mp3")
    target_path.parent.mkdir(parents=True, exist_ok=True)
    target_path.write_bytes(raw)


def _download_url(url, target_path):
    parsed = urlparse(url)
    try:
        if parsed.scheme == "file":
            shutil.copyfile(Path(unquote(parsed.path)), target_path)
            return

        request = Request(url, headers={"User-Agent": USER_AGENT})
        with urlopen(request, timeout=300) as response:
            with target_path.open("wb") as output:
                shutil.copyfileobj(response, output)
    except Exception as err:
        raise DownloadError(f"下载失败: {url} -> {target_path}: {err}") from err


def _slug_from_prompt(prompt):
    if not prompt:
        return ""

    keyword_map = (
        ("主菜单", "main_menu"),
        ("main menu", "main_menu"),
        ("游戏内", "gameplay"),
        ("gameplay", "gameplay"),
        ("夜间", "night"),
        ("night", "night"),
        ("庆典", "celebration"),
        ("celebration", "celebration"),
        ("自然", "nature"),
        ("nature", "nature"),
        ("城市", "city"),
        ("traffic", "city_traffic"),
        ("建造", "build"),
        ("build", "build"),
        ("升级", "upgrade"),
        ("upgrade", "upgrade"),
        ("点击", "ui_click"),
        ("click", "ui_click"),
        ("收集", "collect"),
        ("collect", "collect"),
    )
    text = str(prompt).lower()
    for keyword, slug in keyword_map:
        if keyword in text:
            return slug

    ascii_words = []
    current = []
    for ch in text:
        if ch.isascii() and (ch.isalnum() or ch in "-_ "):
            current.append(ch)
        elif current:
            ascii_words.append("".join(current))
            current = []
    if current:
        ascii_words.append("".join(current))
    return "_".join(ascii_words[:4])


def _safe_name(value):
    cleaned = "".join(ch if ch.isalnum() or ch in "._-" else "_" for ch in str(value))
    return cleaned.strip("._") or "artifact"


def _safe_slug(value):
    if not value:
        return ""
    cleaned = []
    previous_underscore = False
    for ch in str(value).strip().lower():
        if ch.isascii() and ch.isalnum():
            cleaned.append(ch)
            previous_underscore = False
        elif ch in "-_ " and not previous_underscore:
            cleaned.append("_")
            previous_underscore = True
    return "".join(cleaned).strip("_")
