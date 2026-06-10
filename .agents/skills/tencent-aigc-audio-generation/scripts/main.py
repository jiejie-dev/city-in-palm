# -*- coding: utf-8 -*-
"""
Tencent Cloud VOD AIGC Audio Generation — submit + poll + download.
"""

import json
import sys

from _api import (
    TencentCloudSDKException,
    VALID_AUDIO_FORMATS,
    VALID_SCENE_TYPES,
    VALID_STORAGE_MODES,
    apply_preset_defaults,
    build_vod_client,
    format_result_files,
    get_credentials,
    load_sdk,
    poll_task,
    submit_task,
)
from _download import (
    DownloadError,
    derive_asset_slug,
    download_result_files,
    preset_info,
    resolve_output_path,
    write_asset_manifest,
)
from _presets import list_presets


def parse_args():
    import argparse

    parser = argparse.ArgumentParser(
        description="Tencent Cloud VOD AIGC Audio (submit + auto-poll)"
    )
    parser.add_argument("--prompt", type=str, default=None, help="音频生成描述")
    parser.add_argument(
        "--scene-type",
        type=str,
        default="auto",
        choices=["auto", *VALID_SCENE_TYPES],
        help="场景类型：sfx（音效）/ music（音乐），auto 时由 preset 决定",
    )
    parser.add_argument("--preset", type=str, default="generic", help="游戏音频预设，见 --list-presets")
    parser.add_argument("--model-name", type=str, default=None, help="模型名称，如 Kling / MiniMaxMusic")
    parser.add_argument("--model-version", type=str, default=None, help="模型版本，如 1.0 / 2.0")
    parser.add_argument("--sub-app-id", type=int, default=None, help="点播 SubAppId，也可用环境变量")
    parser.add_argument("--negative-prompt", type=str, default=None, help="负面提示词")
    parser.add_argument("--enhance-prompt", action="store_true", help="自动优化 Prompt")
    parser.add_argument("--lyrics", type=str, default=None, help="音乐歌词（music 场景，写入 AdditionalParameters）")
    parser.add_argument(
        "--additional-parameters",
        type=str,
        default=None,
        help='额外 JSON 参数，如 \'{"bgm_prompt":"..."}\'',
    )
    parser.add_argument("--video-infos", type=str, default=None, help="参考视频 JSON 数组")
    parser.add_argument("--audio-infos", type=str, default=None, help="参考音频 JSON 数组")
    parser.add_argument(
        "--storage-mode",
        type=str,
        default="Temporary",
        choices=VALID_STORAGE_MODES,
        help="输出存储模式，默认 Temporary",
    )
    parser.add_argument(
        "--output-audio-format",
        type=str,
        default="mp3",
        choices=VALID_AUDIO_FORMATS,
        help="输出音频格式，默认 mp3",
    )
    parser.add_argument("--duration", type=int, default=None, help="生成时长（秒），sfx 常用 2-30")
    parser.add_argument("--media-name", type=str, default=None, help="输出文件名（Permanent 模式）")
    parser.add_argument("--class-id", type=int, default=None, help="分类 ID（Permanent 模式）")
    parser.add_argument("--expire-time", type=str, default=None, help="过期时间 ISO8601")
    parser.add_argument("--stdin", action="store_true", help="从 stdin 读取 JSON 参数")
    parser.add_argument("--poll-interval", type=int, default=10, help="轮询间隔秒数，默认 10")
    parser.add_argument("--max-poll-time", type=int, default=600, help="最大轮询秒数，默认 600")
    parser.add_argument("--no-poll", action="store_true", help="仅提交任务，返回 TaskId")
    parser.add_argument("--asset-name", type=str, default=None, help="英文资产名")
    parser.add_argument("--output-dir", type=str, default=None, help="下载目录（相对项目根）")
    parser.add_argument("--output-file", type=str, default=None, help="下载到指定文件（相对项目根）")
    parser.add_argument("--no-download", action="store_true", help="成功后不下载")
    parser.add_argument("--list-presets", action="store_true", help="列出所有音频预设")
    parser.add_argument("--region", default="ap-guangzhou", help="腾讯云地域")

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

    if args.scene_type == "auto":
        args.scene_type = None

    args = apply_preset_defaults(args)

    if not args.prompt:
        print(json.dumps({
            "error": "NO_PROMPT",
            "message": "请提供 --prompt 音频描述。",
            "usage": {
                "sfx": 'python3 main.py --scene-type sfx --prompt "春节庆祝时的烟花声" --duration 6',
                "music": 'python3 main.py --preset bgm_main_menu --prompt "温暖钢琴，希望感城市建造 BGM"',
                "list": "python3 main.py --list-presets",
            },
        }, ensure_ascii=False, indent=2))
        sys.exit(1)

    if not args.scene_type:
        args.scene_type = "sfx"
    if not args.model_name:
        args.model_name = "Kling"
    if not args.model_version:
        args.model_version = "1.0"

    return args


def attach_downloads(result, result_files, args, task_id, asset_slug):
    output_path = resolve_output_path(
        preset_id=args.preset,
        output_dir=args.output_dir,
        output_file=args.output_file,
        asset_slug=asset_slug,
        task_id=task_id,
        file_type=result_files[0].get("type", args.output_audio_format),
    )
    downloaded_files = download_result_files(
        result_files,
        output_path=output_path,
        asset_slug=asset_slug,
    )
    result["primary_local_path"] = downloaded_files[0]["local_path"]
    result["primary_res_path"] = downloaded_files[0].get("res_path", "")
    result["output_path"] = str(output_path)
    result["downloaded_files"] = downloaded_files
    result["manifest"] = write_asset_manifest(
        output_path.parent,
        result,
        asset_slug,
        task_id,
        prompt=args.prompt,
        preset_id=args.preset,
    )
    try:
        result["used_by"] = preset_info(args.preset)["used_by"]
    except ValueError:
        result["used_by"] = ""


def main():
    args = parse_args()
    load_sdk()
    cred = get_credentials()
    client = build_vod_client(cred, args.region)

    try:
        print(f"[INFO] Submitting AIGC audio task: {args.prompt[:80]}...", file=sys.stderr)
        submit_resp = submit_task(client, args)

        task_id = submit_resp.get("TaskId", "")
        if not task_id:
            print(json.dumps({
                "error": "NO_TASK_ID",
                "message": "CreateAigcAudioTask 未返回 TaskId。",
                "response": submit_resp,
            }, ensure_ascii=False, indent=2))
            sys.exit(1)

        print(f"[INFO] Task submitted, TaskId: {task_id}", file=sys.stderr)
        asset_slug = derive_asset_slug(
            asset_name=args.asset_name,
            prompt=args.prompt,
            preset_id=args.preset,
            task_id=task_id,
        )

        if args.no_poll:
            print(json.dumps({
                "task_id": task_id,
                "request_id": submit_resp.get("RequestId", ""),
                "asset_slug": asset_slug,
                "scene_type": args.scene_type,
                "model_name": args.model_name,
                "model_version": args.model_version,
                "message": "Task submitted. Use query_job.py to poll for results.",
            }, ensure_ascii=False, indent=2))
            return

        print(
            f"[INFO] Polling for results (interval={args.poll_interval}s, max={args.max_poll_time}s)...",
            file=sys.stderr,
        )
        response = poll_task(
            client,
            task_id,
            args.poll_interval,
            args.max_poll_time,
            sub_app_id=args.sub_app_id,
        )

        result_files = format_result_files(response)
        result = {
            "task_id": task_id,
            "status": "success",
            "asset_slug": asset_slug,
            "preset": args.preset,
            "scene_type": args.scene_type,
            "model_name": args.model_name,
            "model_version": args.model_version,
            "result_files": result_files,
        }

        if not args.no_download and result_files:
            attach_downloads(result, result_files, args, task_id, asset_slug)

        print(json.dumps(result, ensure_ascii=False, indent=2))

        print("\n[INFO] Audio generated successfully!", file=sys.stderr)
        for item in result_files:
            print(f"[INFO]   {item['type']}: {item['url']}", file=sys.stderr)
        if result.get("primary_res_path"):
            print(f"[INFO] Primary res_path: {result['primary_res_path']}", file=sys.stderr)
        print(
            "[INFO] Note: Temporary storage URLs are valid for up to 7 days. "
            "Downloaded local files are not affected.",
            file=sys.stderr,
        )

    except TencentCloudSDKException as err:
        print(json.dumps({
            "error": "VOD_API_ERROR",
            "code": err.code if hasattr(err, "code") else "UNKNOWN",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)
    except DownloadError as err:
        print(json.dumps({
            "error": "DOWNLOAD_FAILED",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)
    except ValueError as err:
        print(json.dumps({
            "error": "INVALID_INPUT",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)
    except Exception as err:
        print(json.dumps({
            "error": "UNEXPECTED_ERROR",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)


if __name__ == "__main__":
    main()
