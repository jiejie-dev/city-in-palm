# -*- coding: utf-8 -*-

import json
import os
from pathlib import Path
import shutil
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen


DEFAULT_OUTPUT_ROOT = Path("assets") / "models" / "generated" / "hy3d"
USER_AGENT = "city-in-palm-hy3d-skill/1.0"
DEFAULT_ASSET_SLUG = "hy3d_model"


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


def derive_asset_slug(asset_name=None, prompt=None, image_url=None, job_id=None, project_root=None):
    for value in (
        asset_name,
        _slug_from_prompt(prompt),
        _slug_from_image_url(image_url),
        _slug_from_existing_job(job_id, project_root),
    ):
        slug = _safe_slug(value)
        if slug:
            return slug
    return DEFAULT_ASSET_SLUG


def resolve_output_dir(output_dir, job_id, project_root=None, asset_slug=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()

    if output_dir:
        target = Path(output_dir).expanduser()
        if not target.is_absolute():
            target = root / target
        return target.resolve()

    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG
    return (root / DEFAULT_OUTPUT_ROOT / f"{slug}_{_safe_name(job_id)}").resolve()


def download_result_files(result_files, output_dir, project_root=None, asset_slug=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target_dir = Path(output_dir).expanduser().resolve()
    target_dir.mkdir(parents=True, exist_ok=True)
    slug = _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG

    downloaded = []
    used_paths = set()

    for index, item in enumerate(result_files):
        model_path = None
        url = item.get("url")
        if url:
            filename = _model_filename(item, url, slug, index)
            model_path = _unique_path(target_dir / filename, used_paths)
            _download_url(url, model_path)
            _attach_paths(item, model_path, root, "local_path", "res_path")
            downloaded.append(_download_entry(item.get("type", "model"), url, model_path, root))

        preview_images = _normalize_preview_images(item)
        for preview_index, preview in enumerate(preview_images):
            preview_url = preview["url"]
            filename = _preview_filename(preview_url, slug, preview_index, preview.get("view_type", ""))
            preview_path = _unique_path(target_dir / filename, used_paths)
            _download_url(preview_url, preview_path)
            preview["local_path"] = str(preview_path.resolve())
            preview_res_path = res_path_for(preview_path, root)
            if preview_res_path:
                preview["res_path"] = preview_res_path
            if preview_index == 0:
                _attach_paths(
                    item,
                    preview_path,
                    root,
                    "preview_image_local_path",
                    "preview_image_res_path",
                )
            downloaded.append(_download_entry("preview_image", preview_url, preview_path, root))

        if preview_images:
            item["preview_images"] = preview_images

    return downloaded


def write_asset_manifest(output_dir, result, asset_slug, job_id, prompt=None, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target_dir = Path(output_dir).expanduser().resolve()
    target_dir.mkdir(parents=True, exist_ok=True)

    manifest_path = target_dir / f"{_safe_slug(asset_slug) or DEFAULT_ASSET_SLUG}.hy3d.json"
    manifest = {
        "asset_slug": _safe_slug(asset_slug) or DEFAULT_ASSET_SLUG,
        "job_id": str(job_id),
        "prompt": prompt or "",
        "output_dir": str(target_dir),
        "output_res_dir": res_path_for(target_dir, root),
        "result_files": result.get("result_files", []),
        "downloaded_files": result.get("downloaded_files", []),
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")

    manifest_info = {
        "local_path": str(manifest_path.resolve()),
    }
    manifest_res_path = res_path_for(manifest_path, root)
    if manifest_res_path:
        manifest_info["res_path"] = manifest_res_path
    return manifest_info


def res_path_for(path, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    resolved = Path(path).expanduser().resolve()
    try:
        rel = resolved.relative_to(root)
    except ValueError:
        return ""
    return "res://" + rel.as_posix()


def _attach_paths(item, local_path, project_root, local_key, res_key):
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
        with urlopen(request, timeout=120) as response:
            with target_path.open("wb") as output:
                shutil.copyfileobj(response, output)
    except Exception as err:
        raise DownloadError(f"下载失败: {url} -> {target_path}: {err}") from err


def _filename_from_url(url, fallback):
    parsed = urlparse(url)
    name = Path(unquote(parsed.path)).name
    return _safe_name(name or fallback)


def _model_filename(item, url, asset_slug, index):
    extension = _extension_from_url(url)
    if not extension:
        file_type = str(item.get("type", "bin")).lower()
        extension = f".{file_type or 'bin'}"
    suffix = "" if index == 0 else f"_{index + 1:02d}"
    return _safe_name(f"{asset_slug}{suffix}{extension}")


def _preview_filename(url, asset_slug, index, view_type):
    extension = _extension_from_url(url) or ".png"
    view = _safe_slug(view_type)
    if view and view not in ("preview", "image"):
        suffix = f"preview_{view}"
    elif index == 0:
        suffix = "preview"
    else:
        suffix = f"preview_{index + 1:02d}"
    return _safe_name(f"{asset_slug}_{suffix}{extension}")


def _extension_from_url(url):
    suffix = Path(unquote(urlparse(url).path)).suffix.lower()
    if suffix and len(suffix) <= 12:
        return suffix
    return ""


def _normalize_preview_images(item):
    previews = []
    seen_urls = set()

    def add(url, view_type=""):
        if not url or url in seen_urls:
            return
        seen_urls.add(url)
        preview = {"url": url}
        if view_type:
            preview["view_type"] = _safe_slug(view_type)
        previews.append(preview)

    for preview in item.get("preview_images", []) or []:
        if isinstance(preview, str):
            add(preview)
        elif isinstance(preview, dict):
            add(
                preview.get("url") or preview.get("Url") or preview.get("PreviewImageUrl"),
                preview.get("view_type") or preview.get("ViewType") or preview.get("view") or preview.get("View"),
            )

    for key in ("preview_image_urls", "preview_urls"):
        for url in item.get(key, []) or []:
            add(url)

    add(item.get("preview_image_url"), item.get("preview_image_view_type", "preview"))

    return previews


def _slug_from_prompt(prompt):
    if not prompt:
        return ""

    text = str(prompt).lower()
    keyword_map = (
        ("市政厅", "city_hall"),
        ("城市小屋", "city_house"),
        ("小屋", "house"),
        ("住宅", "house"),
        ("房子", "house"),
        ("公寓", "apartment_building"),
        ("办公", "office_building"),
        ("工厂", "factory"),
        ("仓库", "warehouse"),
        ("商店", "shop"),
        ("市场", "market"),
        ("农场", "farm"),
        ("发电站", "power_plant"),
        ("太阳能", "solar_panel"),
        ("风车", "windmill"),
        ("医院", "hospital"),
        ("学校", "school"),
        ("消防", "fire_station"),
        ("警察", "police_station"),
        ("港口", "harbor"),
        ("车站", "station"),
        ("公园", "park"),
        ("水塔", "water_tower"),
        ("道路", "road"),
        ("桥", "bridge"),
        ("城堡", "castle"),
        ("高楼", "tower"),
        ("树", "tree"),
        ("机器人", "robot"),
        ("茶壶", "teapot"),
        ("猫", "cat"),
        ("跑车", "sports_car"),
        ("汽车", "car"),
        ("建筑", "building"),
    )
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


def _slug_from_image_url(image_url):
    if not image_url:
        return ""
    return Path(unquote(urlparse(image_url).path)).stem


def _slug_from_existing_job(job_id, project_root=None):
    if not job_id:
        return ""

    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    output_root = root / DEFAULT_OUTPUT_ROOT
    if not output_root.exists():
        return ""

    suffix = "_" + _safe_name(job_id)
    for candidate in output_root.glob(f"*{suffix}"):
        if not candidate.is_dir():
            continue
        for manifest_path in candidate.glob("*.hy3d.json"):
            try:
                data = json.loads(manifest_path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                continue
            if str(data.get("job_id", "")) == str(job_id) and data.get("asset_slug"):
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


def _unique_path(path, used_paths):
    candidate = path
    index = 1
    while candidate in used_paths:
        candidate = path.with_name(f"{path.stem}_{index}{path.suffix}")
        index += 1
    used_paths.add(candidate)
    return candidate
