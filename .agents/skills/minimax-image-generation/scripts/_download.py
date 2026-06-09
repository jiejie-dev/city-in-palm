# -*- coding: utf-8 -*-

import base64
import json
import mimetypes
import re
import shutil
from pathlib import Path
from typing import List, Optional
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen

from _presets import AssetPreset, get_preset


DEFAULT_OUTPUT_ROOT = Path("assets") / "textures" / "generated" / "minimax"
USER_AGENT = "city-in-palm-minimax-image-skill/1.0"
DEFAULT_ASSET_SLUG = "texture"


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
        if slug and slug != "generic":
            return slug
    return DEFAULT_ASSET_SLUG


def resolve_output_paths(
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
        return (target_dir / f"{slug}.png").resolve()

    preset = get_preset(preset_id or "generic")
    rel = preset.output_path.format(asset_slug=slug, task_id=task)
    return (root / rel).resolve()


def save_images(
    images,
    *,
    response_format,
    output_paths,
    project_root=None,
):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    if isinstance(output_paths, (str, Path)):
        output_paths = [Path(output_paths)]
    else:
        output_paths = [Path(p) for p in output_paths]

    saved = []
    for index, image in enumerate(images):
        if index < len(output_paths):
            target = output_paths[index]
        elif output_paths:
            stem = output_paths[0].stem
            suffix = output_paths[0].suffix or ".png"
            target = output_paths[0].with_name(f"{stem}_{index + 1:02d}{suffix}")
        else:
            raise DownloadError("未指定输出路径")

        target.parent.mkdir(parents=True, exist_ok=True)

        if response_format == "base64":
            _write_base64_image(image, target)
        else:
            _download_url(image, target)

        entry = {
            "index": index,
            "local_path": str(target.resolve()),
            "res_path": res_path_for(target, root),
        }
        saved.append(entry)

    return saved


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


def build_output_paths_for_batch(
    preset_id,
    asset_slug,
    task_id,
    count,
    output_dir=None,
    output_file=None,
    project_root=None,
):
    if output_file or output_dir:
        first = resolve_output_paths(
            preset_id=preset_id,
            output_dir=output_dir,
            output_file=output_file,
            asset_slug=asset_slug,
            task_id=task_id,
            project_root=project_root,
        )
        paths = [first]
        for index in range(1, count):
            paths.append(first.with_name(f"{first.stem}_{index + 1:02d}{first.suffix or '.png'}"))
        return paths

    first = resolve_output_paths(
        preset_id=preset_id,
        asset_slug=asset_slug,
        task_id=task_id,
        project_root=project_root,
    )
    if count <= 1:
        return [first]

    paths = [first]
    for index in range(1, count):
        paths.append(first.with_name(f"{first.stem}_{index + 1:02d}{first.suffix or '.png'}"))
    return paths


def preset_info(preset_id: str) -> dict:
    preset = get_preset(preset_id)
    root = find_project_root()
    slug = "example"
    resolved = resolve_output_paths(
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
        "aspect_ratio": preset.aspect_ratio,
        "width": preset.width,
        "height": preset.height,
    }


def res_path_for(path, project_root=None):
    root = Path(project_root).expanduser().resolve() if project_root else find_project_root()
    resolved = Path(path).expanduser().resolve()
    try:
        rel = resolved.relative_to(root)
    except ValueError:
        return ""
    return "res://" + rel.as_posix()


def apply_preset_to_prompt(prompt: str, preset: AssetPreset) -> str:
    text = (prompt or "").strip()
    suffix = (preset.prompt_suffix or "").strip()
    if suffix and suffix.lower() not in text.lower():
        if text:
            return f"{text}, {suffix}"
        return suffix
    return text


def _write_base64_image(data, target_path):
    payload = data
    extension = target_path.suffix.lower()

    match = re.match(r"^data:(image/[^;]+);base64,(.+)$", payload, re.DOTALL)
    if match:
        mime = match.group(1)
        payload = match.group(2)
        guessed = mimetypes.guess_extension(mime) or extension or ".png"
        if not extension:
            target_path = target_path.with_suffix(guessed)

    raw = base64.b64decode(payload)
    if not extension:
        target_path = target_path.with_suffix(_guess_extension(raw))

    target_path.parent.mkdir(parents=True, exist_ok=True)
    if _guess_extension(raw) == ".jpg" and target_path.suffix.lower() == ".png":
        _write_jpeg_as_png(raw, target_path)
        return

    target_path.write_bytes(raw)


def _write_jpeg_as_png(jpeg_bytes: bytes, target_path: Path) -> None:
    """MiniMax 常返回 JPEG 数据；Godot 需要真实 PNG 才能导入。"""
    import shutil
    import subprocess
    import tempfile

    target_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".jpg", delete=False) as temp_jpg:
        temp_jpg.write(jpeg_bytes)
        temp_jpg_path = Path(temp_jpg.name)

    try:
        sips = shutil.which("sips")
        if sips:
            result = subprocess.run(
                [sips, "-s", "format", "png", str(temp_jpg_path), "--out", str(target_path)],
                capture_output=True,
                text=True,
            )
            if result.returncode == 0 and target_path.exists():
                return

        convert = shutil.which("magick") or shutil.which("convert")
        if convert:
            result = subprocess.run(
                [convert, str(temp_jpg_path), str(target_path)],
                capture_output=True,
                text=True,
            )
            if result.returncode == 0 and target_path.exists():
                return

        # 无法转换时保留 JPEG，但改用 .jpg 扩展名避免 Godot 导入失败
        fallback = target_path.with_suffix(".jpg")
        fallback.write_bytes(jpeg_bytes)
        if target_path.exists():
            target_path.unlink()
        raise DownloadError(
            f"MiniMax 返回 JPEG，已保存为 {fallback}；请安装 sips/imagemagick 或手动转为 PNG"
        )
    finally:
        temp_jpg_path.unlink(missing_ok=True)


def _guess_extension(raw: bytes) -> str:
    if raw.startswith(b"\x89PNG"):
        return ".png"
    if raw.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    return ".png"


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


def _slug_from_prompt(prompt):
    if not prompt:
        return ""

    keyword_map = (
        ("草皮", "grass"),
        ("草地", "grass"),
        ("grass", "grass"),
        ("法线", "normal"),
        ("normal", "normal"),
        ("农田", "farmland"),
        ("farmland", "farmland"),
        ("森林", "forest"),
        ("forest", "forest"),
        ("岩石", "rock"),
        ("rock", "rock"),
        ("裸土", "dirt"),
        ("dirt", "dirt"),
        ("水面", "water"),
        ("water", "water"),
        ("图标", "ui_icon"),
        ("icon", "ui_icon"),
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
