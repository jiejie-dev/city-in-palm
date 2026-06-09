# -*- coding: utf-8 -*-
"""
MiniMax Music Generation — 歌词/音乐/翻唱生成，并下载到 Godot 项目预设路径。
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, Optional
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from _download import (
    DownloadError,
    apply_preset_to_prompt,
    derive_asset_slug,
    find_project_root,
    preset_info,
    res_path_for,
    resolve_output_path,
    save_audio,
    write_asset_manifest,
)
from _presets import get_preset, list_presets


MUSIC_API_URL = "https://api.minimaxi.com/v1/music_generation"
LYRICS_API_URL = "https://api.minimaxi.com/v1/lyrics_generation"
COVER_PREPROCESS_URL = "https://api.minimaxi.com/v1/music_cover_preprocess"

DEFAULT_MODEL = "music-2.6"
VALID_MODELS = (
    "music-2.6",
    "music-2.6-free",
    "music-cover",
    "music-cover-free",
)
VALID_OUTPUT_FORMATS = ("url", "hex")
DEFAULT_AUDIO_SETTING = {
    "sample_rate": 44100,
    "bitrate": 256000,
    "format": "mp3",
}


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
    parser = argparse.ArgumentParser(description="MiniMax 音乐生成（Music 2.6 / 翻唱）")
    parser.add_argument(
        "--mode",
        choices=("generate", "lyrics", "cover", "cover-preprocess"),
        default="generate",
        help="generate=音乐生成（默认）; lyrics=仅歌词; cover=一步翻唱; cover-preprocess=翻唱前处理",
    )
    parser.add_argument("--prompt", type=str, default=None, help="音乐风格/情绪/场景描述")
    parser.add_argument("--preset", type=str, default="generic", help="音频预设，见 --list-presets")
    parser.add_argument("--model", type=str, default=None, choices=list(VALID_MODELS))
    parser.add_argument("--lyrics", type=str, default=None, help="歌词文本（含 [Verse]/[Chorus] 等标签）")
    parser.add_argument("--lyrics-file", type=str, default=None, help="从文件读取歌词")
    parser.add_argument("--generate-lyrics", action="store_true", help="先调用歌词接口再生成音乐")
    parser.add_argument("--lyrics-theme", type=str, default=None, help="歌词生成主题（配合 --generate-lyrics）")
    parser.add_argument("--lyrics-mode", type=str, default="write_full_song", help="歌词生成 mode")
    parser.add_argument("--instrumental", action="store_true", default=None, help="纯音乐（无演唱）")
    parser.add_argument("--vocal", action="store_true", help="带演唱（覆盖 preset 默认 instrumental）")
    parser.add_argument("--lyrics-optimizer", action="store_true", help="无歌词时由 API 自动生成歌词")
    parser.add_argument("--output-format", choices=VALID_OUTPUT_FORMATS, default="url")
    parser.add_argument("--sample-rate", type=int, default=44100)
    parser.add_argument("--bitrate", type=int, default=256000)
    parser.add_argument("--audio-format", type=str, default="mp3", choices=("mp3", "wav", "pcm"))
    parser.add_argument("--audio-url", type=str, default=None, help="翻唱参考音频 URL（cover 模式）")
    parser.add_argument("--cover-feature-id", type=str, default=None, help="两步翻唱特征 ID")
    parser.add_argument("--asset-name", type=str, default=None, help="英文资产名，用于 generic 路径")
    parser.add_argument("--output-dir", type=str, default=None, help="自定义输出目录（相对项目根）")
    parser.add_argument("--output-file", type=str, default=None, help="自定义输出文件（相对项目根）")
    parser.add_argument("--no-download", action="store_true", help="仅返回 API 结果，不保存文件")
    parser.add_argument("--list-presets", action="store_true", help="列出所有音频预设及落盘位置")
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

    if args.mode in ("generate", "cover") and not args.prompt and args.mode != "cover":
        print(
            json.dumps(
                {
                    "error": "NO_PROMPT",
                    "message": "请提供 --prompt（音乐风格描述）。",
                    "usage": {
                        "bgm": 'python3 main.py --preset bgm_main_menu --prompt "Warm piano, hopeful city planning"',
                        "list": "python3 main.py --list-presets",
                    },
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)

    if args.mode == "cover" and not args.audio_url and not args.cover_feature_id:
        print(
            json.dumps(
                {
                    "error": "NO_COVER_INPUT",
                    "message": "翻唱模式需要 --audio-url 或 --cover-feature-id。",
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)

    if args.mode == "lyrics" and not args.prompt and not args.lyrics_theme:
        print(
            json.dumps(
                {
                    "error": "NO_LYRICS_THEME",
                    "message": "歌词模式需要 --prompt 或 --lyrics-theme。",
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)

    return args


def load_lyrics(args) -> Optional[str]:
    if args.lyrics_file:
        path = Path(args.lyrics_file).expanduser().resolve()
        if not path.exists():
            raise ValueError(f"歌词文件不存在: {args.lyrics_file}")
        return path.read_text(encoding="utf-8").strip()
    if args.lyrics:
        return args.lyrics.strip()
    return None


def call_api(url: str, payload: Dict[str, Any]) -> Dict[str, Any]:
    api_key = get_api_key()
    body = json.dumps(payload).encode("utf-8")
    request = Request(
        url,
        data=body,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )

    try:
        with urlopen(request, timeout=300) as response:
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


def check_base_resp(response: Dict[str, Any]) -> None:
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


def generate_lyrics(args, theme: str) -> str:
    payload = {
        "mode": args.lyrics_mode,
        "prompt": theme,
    }
    print(f"[INFO] 调用歌词生成: {theme[:80]}...", file=sys.stderr)
    response = call_api(LYRICS_API_URL, payload)
    check_base_resp(response)

    lyrics = (
        response.get("lyrics")
        or response.get("formatted_lyrics")
        or (response.get("data") or {}).get("lyrics")
        or ""
    )
    if not lyrics:
        print(
            json.dumps(
                {
                    "error": "NO_LYRICS",
                    "message": "歌词接口未返回歌词。",
                    "response": response,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)
    return lyrics.strip()


def build_music_payload(args, lyrics: Optional[str]) -> Dict[str, Any]:
    preset = get_preset(args.preset)
    model = args.model or preset.default_model

    if args.mode == "cover":
        model = args.model or "music-cover"

    prompt = apply_preset_to_prompt(args.prompt or "", preset)

    payload: Dict[str, Any] = {
        "model": model,
        "audio_setting": {
            "sample_rate": int(args.sample_rate),
            "bitrate": int(args.bitrate),
            "format": args.audio_format,
        },
        "output_format": args.output_format,
    }

    if prompt:
        payload["prompt"] = prompt

    if args.mode == "cover":
        if args.cover_feature_id:
            payload["cover_feature_id"] = args.cover_feature_id
            if not lyrics:
                raise ValueError("使用 cover_feature_id 时必须提供 --lyrics（10–1000 字符）")
            payload["lyrics"] = lyrics
        elif args.audio_url:
            payload["audio_url"] = args.audio_url
    else:
        is_instrumental = preset.is_instrumental
        if args.vocal:
            is_instrumental = False
        elif args.instrumental is True:
            is_instrumental = True
        payload["is_instrumental"] = is_instrumental

        if lyrics:
            payload["lyrics"] = lyrics
        elif args.lyrics_optimizer:
            payload["lyrics_optimizer"] = True

    return payload


def build_cover_preprocess_payload(args) -> Dict[str, Any]:
    return {
        "model": args.model or "music-cover",
        "audio_url": args.audio_url,
    }


def extract_audio(response: Dict[str, Any], output_format: str) -> str:
    data = response.get("data") or {}
    if output_format == "url":
        audio = ""
        for key in ("audio_url", "url", "audio"):
            candidate = data.get(key) or ""
            if candidate and str(candidate).startswith(("http://", "https://")):
                audio = candidate
                break
    else:
        audio = data.get("audio_hex") or data.get("audio") or ""

    if not audio:
        base_resp = response.get("base_resp") or {}
        print(
            json.dumps(
                {
                    "error": "NO_AUDIO",
                    "message": "API 未返回音频。",
                    "base_resp": base_resp,
                    "metadata": response.get("metadata"),
                    "raw_response": response,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        sys.exit(1)
    return audio


def run_lyrics_only(args) -> None:
    theme = args.lyrics_theme or args.prompt
    lyrics = generate_lyrics(args, theme)
    result = {
        "status": "success",
        "mode": "lyrics",
        "theme": theme,
        "lyrics": lyrics,
    }
    print(json.dumps(result, ensure_ascii=False, indent=2))


def run_cover_preprocess(args) -> None:
    payload = build_cover_preprocess_payload(args)
    print("[INFO] 翻唱前处理（免费）...", file=sys.stderr)
    response = call_api(COVER_PREPROCESS_URL, payload)
    check_base_resp(response)

    result = {
        "status": "success",
        "mode": "cover-preprocess",
        "cover_feature_id": response.get("cover_feature_id"),
        "formatted_lyrics": response.get("formatted_lyrics"),
        "structure_result": response.get("structure_result"),
        "audio_duration": response.get("audio_duration"),
        "note": "cover_feature_id 有效期 24 小时；编辑 formatted_lyrics 后用 --cover-feature-id 生成翻唱",
    }
    print(json.dumps(result, ensure_ascii=False, indent=2))


def main():
    args = parse_args()

    if args.mode == "lyrics":
        run_lyrics_only(args)
        return

    if args.mode == "cover-preprocess":
        if not args.audio_url:
            print(
                json.dumps(
                    {"error": "NO_AUDIO_URL", "message": "cover-preprocess 需要 --audio-url"},
                    ensure_ascii=False,
                    indent=2,
                )
            )
            sys.exit(1)
        run_cover_preprocess(args)
        return

    preset = get_preset(args.preset)
    lyrics = load_lyrics(args)

    if args.generate_lyrics and not lyrics:
        theme = args.lyrics_theme or args.prompt or preset.display_name
        lyrics = generate_lyrics(args, theme)

    payload = build_music_payload(args, lyrics)
    mode_label = "翻唱" if args.mode == "cover" else "音乐"
    print(
        f"[INFO] MiniMax {mode_label}生成 preset={args.preset} model={payload['model']}",
        file=sys.stderr,
    )
    response = call_api(MUSIC_API_URL, payload)
    check_base_resp(response)

    task_id = response.get("id", "") or response.get("task_id", "")
    audio_payload = extract_audio(response, args.output_format)
    asset_slug = derive_asset_slug(args.asset_name, args.prompt, args.preset)
    preset_detail = preset_info(args.preset)

    result: Dict[str, Any] = {
        "status": "success",
        "mode": args.mode,
        "task_id": task_id,
        "asset_slug": asset_slug,
        "preset": args.preset,
        "preset_info": preset_detail,
        "generation": {
            "model": payload["model"],
            "prompt": payload.get("prompt", ""),
            "is_instrumental": payload.get("is_instrumental"),
            "has_lyrics": bool(payload.get("lyrics")),
            "output_format": args.output_format,
            "audio_setting": payload.get("audio_setting"),
        },
        "metadata": response.get("metadata"),
    }

    if lyrics and args.generate_lyrics:
        result["generated_lyrics"] = lyrics

    if args.no_download:
        if args.output_format == "url":
            result["audio_url"] = audio_payload
        else:
            result["audio_hex_length"] = len(audio_payload)
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return

    project_root = find_project_root()
    output_path = resolve_output_path(
        preset_id=args.preset,
        output_dir=args.output_dir,
        output_file=args.output_file,
        asset_slug=asset_slug,
        task_id=task_id,
        project_root=project_root,
    )

    saved = save_audio(
        audio_payload,
        output_format=args.output_format,
        output_path=output_path,
        project_root=project_root,
    )

    result["saved_files"] = [saved]
    result["output_dir"] = str(Path(saved["local_path"]).parent)
    result["output_res_dir"] = res_path_for(result["output_dir"], project_root)
    result["primary_local_path"] = saved["local_path"]
    result["primary_res_path"] = saved["res_path"]
    result["used_by"] = preset_detail["used_by"]

    manifest_dir = Path(result["output_dir"])
    result["manifest"] = write_asset_manifest(
        manifest_dir,
        result,
        asset_slug,
        task_id,
        prompt=payload.get("prompt", ""),
        preset_id=args.preset,
        project_root=project_root,
    )

    print(json.dumps(result, ensure_ascii=False, indent=2))

    print("\n[INFO] 音频已保存", file=sys.stderr)
    print(f"[INFO]   {saved['local_path']}", file=sys.stderr)
    print(f"[INFO]   res:// → {saved['res_path']}", file=sys.stderr)
    print(f"[INFO] 引擎引用: {preset_detail['used_by']}", file=sys.stderr)
    if args.output_format == "url":
        print("[INFO] 注意: URL 有效期 24 小时，已下载到本地不受此限制。", file=sys.stderr)
    print(
        "[INFO] Godot 导入: godot --headless --path <PROJECT_ROOT> --import",
        file=sys.stderr,
    )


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
