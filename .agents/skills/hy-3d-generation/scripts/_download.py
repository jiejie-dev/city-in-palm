# -*- coding: utf-8 -*-

import os
from pathlib import Path
import shutil
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen


DEFAULT_OUTPUT_ROOT = Path("assets") / "models" / "generated" / "hy3d"
USER_AGENT = "city-in-palm-hy3d-skill/1.0"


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


def resolve_output_dir(output_dir, job_id, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()

    if output_dir:
        target = Path(output_dir).expanduser()
        if not target.is_absolute():
            target = root / target
        return target.resolve()

    return (root / DEFAULT_OUTPUT_ROOT / _safe_name(job_id)).resolve()


def download_result_files(result_files, output_dir, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    target_dir = Path(output_dir).expanduser().resolve()
    target_dir.mkdir(parents=True, exist_ok=True)

    downloaded = []
    used_paths = set()

    for index, item in enumerate(result_files):
        model_path = None
        url = item.get("url")
        if url:
            fallback_ext = item.get("type", "bin").lower() or "bin"
            filename = _filename_from_url(url, f"model_{index}.{fallback_ext}")
            model_path = _unique_path(target_dir / filename, used_paths)
            _download_url(url, model_path)
            _attach_paths(item, model_path, root, "local_path", "res_path")
            downloaded.append(_download_entry(item.get("type", "model"), url, model_path, root))

        preview_url = item.get("preview_image_url")
        if preview_url:
            preview_fallback = f"preview_{model_path.stem if model_path else index}.png"
            filename = _filename_from_url(preview_url, preview_fallback)
            preview_path = _unique_path(target_dir / filename, used_paths)
            _download_url(preview_url, preview_path)
            _attach_paths(
                item,
                preview_path,
                root,
                "preview_image_local_path",
                "preview_image_res_path",
            )
            downloaded.append(_download_entry("preview_image", preview_url, preview_path, root))

    return downloaded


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


def _safe_name(value):
    cleaned = "".join(ch if ch.isalnum() or ch in "._-" else "_" for ch in str(value))
    return cleaned.strip("._") or "artifact"


def _unique_path(path, used_paths):
    candidate = path
    index = 1
    while candidate in used_paths:
        candidate = path.with_name(f"{path.stem}_{index}{path.suffix}")
        index += 1
    used_paths.add(candidate)
    return candidate
