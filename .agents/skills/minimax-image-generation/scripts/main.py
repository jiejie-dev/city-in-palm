# -*- coding: utf-8 -*-
"""
MiniMax Image Generation — 文生图 / 图生图，并下载到 Godot 项目预设路径。
"""

from __future__ import annotations

import argparse
import base64
import json
import mimetypes
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from _download import (
    DownloadError,
    apply_preset_to_prompt,
    build_output_paths_for_batch,
    derive_asset_slug,
    find_project_root,
    preset_info,
    res_path_for,
    save_images,
    write_asset_manifest,
)
from _presets import get_preset, list_presets


API_URL = "https://api.minimaxi.com/v1/image_generation"
DEFAULT_MODEL = "image-01"
VALID_MODELS = ("image-01", "image-01-live")
VALID_ASPECT_RATIOS = (
    "1:1",
    "16:9",
    "4:3",
    "3:2",
    "2:3",
    "3:4",
    "9:16",
    "21:9",
)


def get_api_key() -> str:
    import os

    api_key = os.getenv("MINIMAX_API_KEY")
    if not api_key:
        print(
            json.dumps(
                {
                    "error": "CREDENTIALS_NOT_CONFIGURED",
                    "message": "未找到环境变量 MINIMAX_API_KEY。",
                    "guide": {
                        "step1": "开通 MiniMax 开放平台: https://platform.minimaxi.com",
                        "step2": "获取 API Key: https://platform.minimaxi.com/user-center/basic-information/interface-key",
                        "step3": 'export MINIMAX_API_KEY="your_api_key"',
                    },
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)
    return api_key


def parse_args():
    parser = argparse.ArgumentParser(description="MiniMax 图片生成（文生图 / 图生图）")
    parser.add_argument("--prompt", type=str, default=None, help="图片描述，最长 1500 字符")
    parser.add_argument("--preset", type=str, default="generic", help="素材预设，见 --list-presets")
    parser.add_argument("--model", type=str, default=DEFAULT_MODEL, choices=list(VALID_MODELS))
    parser.add_argument("--aspect-ratio", type=str, default=None, help="宽高比，默认取 preset")
    parser.add_argument("--width", type=int, default=None, help="宽度（512-2048，8 的倍数）")
    parser.add_argument("--height", type=int, default=None, help="高度（512-2048，8 的倍数）")
    parser.add_argument("--n", type=int, default=1, help="生成张数 1-9")
    parser.add_argument("--seed", type=int, default=None, help="随机种子")
    parser.add_argument("--response-format", choices=("base64", "url"), default="base64")
    parser.add_argument("--prompt-optimizer", action="store_true", help="开启 prompt 自动优化")
    parser.add_argument("--aigc-watermark", action="store_true", help="添加 AIGC 水印")
    parser.add_argument("--reference-image", type=str, default=None, help="图生图参考图 URL 或本地路径")
    parser.add_argument("--reference-type", type=str, default="character", help="subject_reference.type")
    parser.add_argument("--asset-name", type=str, default=None, help="英文资产名，用于 generic/concept 路径")
    parser.add_argument("--output-dir", type=str, default=None, help="自定义输出目录（相对项目根）")
    parser.add_argument("--output-file", type=str, default=None, help="自定义输出文件（相对项目根）")
    parser.add_argument("--no-download", action="store_true", help="仅返回 API 结果，不保存文件")
    parser.add_argument("--list-presets", action="store_true", help="列出所有素材预设及落盘位置")
    parser.add_argument("--stdin", action="store_true", help="从 stdin 读取 JSON 参数")
    args = parser.parse_args()

    if args.stdin:
        raw = sys.stdin.read().strip()
        if raw:
            data = json.loads(raw)
            for key, value in data.items():
                attr = key.replace("-", "_")
                if hasattr(args, attr):
                    setattr(args, attr, value)

    if args.list_presets:
        print(json.dumps({"presets": list_presets()}, ensure_ascii=False, indent=2))
        sys.exit(0)

    if not args.prompt:
        print(
            json.dumps(
                {
                    "error": "NO_PROMPT",
                    "message": "请提供 --prompt。",
                    "usage": {
                        "grass": 'python3 main.py --preset grass --prompt "自然短草，浅绿到中绿"',
                        "list": "python3 main.py --list-presets",
                    },
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)

    return args


def load_reference_image(reference: str) -> str:
    if reference.startswith(("http://", "https://", "data:")):
        return reference

    path = Path(reference).expanduser().resolve()
    if not path.exists():
        raise ValueError(f"参考图不存在: {reference}")

    mime = mimetypes.guess_type(path.name)[0] or "image/png"
    encoded = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{encoded}"


def build_payload(args) -> Dict[str, Any]:
    preset = get_preset(args.preset)
    prompt = apply_preset_to_prompt(args.prompt, preset)

    payload: Dict[str, Any] = {
        "model": args.model,
        "prompt": prompt,
        "response_format": args.response_format,
        "n": max(1, min(int(args.n), 9)),
    }

    aspect_ratio = args.aspect_ratio or preset.aspect_ratio
    if aspect_ratio:
        payload["aspect_ratio"] = aspect_ratio

    width = args.width if args.width is not None else preset.width
    height = args.height if args.height is not None else preset.height
    if width and height:
        payload["width"] = int(width)
        payload["height"] = int(height)

    if args.seed is not None:
        payload["seed"] = int(args.seed)
    if args.prompt_optimizer:
        payload["prompt_optimizer"] = True
    if args.aigc_watermark:
        payload["aigc_watermark"] = True

    if args.reference_image:
        payload["subject_reference"] = [
            {
                "type": args.reference_type,
                "image_file": load_reference_image(args.reference_image),
            }
        ]

    return payload


def call_api(payload: Dict[str, Any]) -> Dict[str, Any]:
    api_key = get_api_key()
    body = json.dumps(payload).encode("utf-8")
    request = Request(
        API_URL,
        data=body,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )

    try:
        with urlopen(request, timeout=180) as response:
            return json.loads(response.read().decode("utf-8"))
    except HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        print(
            json.dumps(
                {
                    "error": "HTTP_ERROR",
                    "status": err.code,
                    "message": detail,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)
    except URLError as err:
        print(
            json.dumps(
                {
                    "error": "NETWORK_ERROR",
                    "message": str(err),
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)


def extract_images(response: Dict[str, Any], response_format: str) -> List[str]:
    data = response.get("data") or {}
    if response_format == "base64":
        images = data.get("image_base64") or []
    else:
        images = data.get("image_urls") or []

    if not images:
        base_resp = response.get("base_resp") or {}
        print(
            json.dumps(
                {
                    "error": "NO_IMAGES",
                    "message": "API 未返回图片。",
                    "base_resp": base_resp,
                    "metadata": response.get("metadata"),
                    "raw_response": response,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)
    return images


def main():
    args = parse_args()
    preset = get_preset(args.preset)
    payload = build_payload(args)

    print(f"[INFO] MiniMax 图片生成 preset={args.preset} model={args.model}", file=sys.stderr)
    response = call_api(payload)

    base_resp = response.get("base_resp") or {}
    status_code = base_resp.get("status_code", -1)
    if status_code != 0:
        print(
            json.dumps(
                {
                    "error": "MINIMAX_API_ERROR",
                    "status_code": status_code,
                    "status_msg": base_resp.get("status_msg", ""),
                    "response": response,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)

    task_id = response.get("id", "")
    images = extract_images(response, args.response_format)
    asset_slug = derive_asset_slug(args.asset_name, args.prompt, args.preset)
    preset_detail = preset_info(args.preset)

    result: Dict[str, Any] = {
        "status": "success",
        "task_id": task_id,
        "asset_slug": asset_slug,
        "preset": args.preset,
        "preset_info": preset_detail,
        "generation": {
            "model": args.model,
            "prompt": payload["prompt"],
            "aspect_ratio": payload.get("aspect_ratio"),
            "width": payload.get("width"),
            "height": payload.get("height"),
            "n": payload.get("n"),
            "response_format": args.response_format,
        },
        "metadata": response.get("metadata"),
    }

    if args.no_download:
        if args.response_format == "base64":
            result["image_count"] = len(images)
        else:
            result["image_urls"] = images
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return

    project_root = find_project_root()
    output_paths = build_output_paths_for_batch(
        preset_id=args.preset,
        asset_slug=asset_slug,
        task_id=task_id,
        count=len(images),
        output_dir=args.output_dir,
        output_file=args.output_file,
        project_root=project_root,
    )

    saved_files = save_images(
        images,
        response_format=args.response_format,
        output_paths=output_paths,
        project_root=project_root,
    )

    primary = saved_files[0]
    result["saved_files"] = saved_files
    result["output_dir"] = str(Path(primary["local_path"]).parent)
    result["output_res_dir"] = res_path_for(result["output_dir"], project_root)
    result["primary_local_path"] = primary["local_path"]
    result["primary_res_path"] = primary["res_path"]
    result["used_by"] = preset_detail["used_by"]

    manifest_dir = Path(result["output_dir"])
    result["manifest"] = write_asset_manifest(
        manifest_dir,
        result,
        asset_slug,
        task_id,
        prompt=payload["prompt"],
        preset_id=args.preset,
        project_root=project_root,
    )

    print(json.dumps(result, ensure_ascii=False, indent=2))

    print("\n[INFO] 图片已保存", file=sys.stderr)
    for item in saved_files:
        print(f"[INFO]   {item['local_path']}", file=sys.stderr)
        print(f"[INFO]   res:// → {item['res_path']}", file=sys.stderr)
    print(f"[INFO] 引擎引用: {preset_detail['used_by']}", file=sys.stderr)
    if args.response_format == "url":
        print("[INFO] 注意: URL 有效期 24 小时，已下载到本地不受此限制。", file=sys.stderr)


if __name__ == "__main__":
    try:
        main()
    except DownloadError as err:
        print(json.dumps({"error": "DOWNLOAD_FAILED", "message": str(err)}, ensure_ascii=False, indent=2))
        sys.exit(1)
    except ValueError as err:
        print(json.dumps({"error": "INVALID_INPUT", "message": str(err)}, ensure_ascii=False, indent=2))
        sys.exit(1)
    except Exception as err:
        print(json.dumps({"error": "UNEXPECTED_ERROR", "message": str(err)}, ensure_ascii=False, indent=2))
        sys.exit(1)
