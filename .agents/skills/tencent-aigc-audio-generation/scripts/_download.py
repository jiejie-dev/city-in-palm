# -*- coding: utf-8 -*-

import json
import shutil
from pathlib import Path
from typing import List, Optional
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen

from _presets import AudioPreset, get_preset


DEFAULT_OUTPUT_ROOT = Path("assets") / "audio" / "generated" / "vod"
USER_AGENT = "city-in-palm-vod-aigc-audio-skill/1.0"
DEFAULT_ASSET_SLUG = "audio_track"
MANIFEST_SUFFIX = ".vod-aigc.json"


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


def derive_asset_slug(asset_name=None, prompt=None, preset_id=None, task_id=None, project_root=None):
    for value in (
        asset_name,
        _slug_from_prompt(prompt),
        preset_id,
        _slug_from_existing_task(task_id, project_root),
    ):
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
    file_type="mp3",
):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    task = _safe_name(task_id or "latest")
    extension = _normalize_extension(file_type)

    if output_file:
        target = Path(output_file).expanduser()
        if not target.is_absolute():
            target = root / target
        if not target.suffix:
            target = target.with_suffix(extension)
        return target.resolve()

    if output_dir:
        target_dir = Path(output_dir).expanduser()
        if not target_dir.is_absolute():
            target_dir = root / target_dir
        target_dir.mkdir(parents=True, exist_ok=True)
        return (target_dir / f"{slug}{extension}").resolve()

    preset = get_preset(preset_id or "generic")
    rel = preset.output_path.format(asset_slug=slug, task_id=task)
    if not Path(rel).suffix:
        rel = f"{rel}{extension}"
    return (root / rel).resolve()


def resolve_output_dir(output_dir, task_id, project_root=None, asset_slug=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()

    if output_dir:
        target = Path(output_dir).expanduser()
        if not target.is_absolute():
            target = root / target
        return target.resolve()

    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    return (root / DEFAULT_OUTPUT_ROOT / f"{slug}_{_safe_name(task_id)}").resolve()


def download_result_files(result_files, output_dir=None, output_path=None, project_root=None, asset_slug=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    downloaded = []

    for index, item in enumerate(result_files):
        url = item.get("url") or item.get("file_url")
        if not url:
            continue

        file_type = item.get("type") or item.get("file_type") or "mp3"
        if output_path and index == 0:
            target_path = Path(output_path).expanduser().resolve()
        elif output_dir:
            target_dir = Path(output_dir).expanduser().resolve()
            target_dir.mkdir(parents=True, exist_ok=True)
            suffix = "" if index == 0 else f"_{index + 1:02d}"
            target_path = target_dir / f"{slug}{suffix}{_normalize_extension(file_type)}"
        else:
            raise DownloadError("download_result_files 需要 output_dir 或 output_path")

        target_path.parent.mkdir(parents=True, exist_ok=True)
        _download_url(url, target_path)
        _attach_paths(item, target_path, root)
        downloaded.append(_download_entry(file_type, url, target_path, root))

    return downloaded


def save_audio_to_path(url, output_path, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target = Path(output_path).expanduser().resolve()
    target.parent.mkdir(parents=True, exist_ok=True)
    _download_url(url, target)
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
    manifest_path = target_dir / f"{slug}{MANIFEST_SUFFIX}"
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
        "result_files": result.get("result_files", []),
        "downloaded_files": result.get("downloaded_files", []),
        "scene_type": result.get("scene_type", ""),
        "model_name": result.get("model_name", ""),
        "model_version": result.get("model_version", ""),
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
        "scene_type": preset.scene_type,
        "model_name": preset.model_name,
        "model_version": preset.model_version,
        "default_duration": preset.default_duration,
    }


def res_path_for(path, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    resolved = Path(path).expanduser().resolve()
    try:
        rel = resolved.relative_to(root)
    except ValueError:
        return ""
    return "res://" + rel.as_posix()


def _attach_paths(item, local_path, project_root, local_key="local_path", res_key="res_path"):
    item[local_key] = str(local_path.resolve())
    res_path = res_path_for(local_path, project_root)
    if res_path:
        item[res_key] = res_path


def _download_entry(file_type, url, local_path, project_root):
    entry = {
        "type": file_type,
        "url": url,
        "local_path": str(local_path.resolve()),
    }
    res_path = res_path_for(local_path, project_root)
    if res_path:
        entry["res_path"] = res_path
    return entry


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


def _normalize_extension(file_type):
    extension = str(file_type or "mp3").lower().strip()
    if extension.startswith("."):
        return extension
    return f".{extension}"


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
        ("烟花", "fireworks"),
        ("fireworks", "fireworks"),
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


def _slug_from_existing_task(task_id, project_root=None):
    if not task_id:
        return ""

    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    output_root = root / DEFAULT_OUTPUT_ROOT
    if not output_root.exists():
        return ""

    suffix = "_" + _safe_name(task_id)
    for candidate in output_root.glob(f"*{suffix}"):
        if not candidate.is_dir():
            continue
        for manifest_path in candidate.glob(f"*{MANIFEST_SUFFIX}"):
            try:
                data = json.loads(manifest_path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                continue
            if str(data.get("task_id", "")) == str(task_id) and data.get("asset_slug"):
                return data["asset_slug"]
        name = candidate.name
        if name.endswith(suffix):
            return name[:-len(suffix)]

    return ""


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
