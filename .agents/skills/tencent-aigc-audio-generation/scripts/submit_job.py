# -*- coding: utf-8 -*-
"""
Submit a Tencent Cloud VOD CreateAigcAudioTask and return TaskId.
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
    get_credentials,
    load_sdk,
    submit_task,
)
from _download import derive_asset_slug
from _presets import list_presets


def parse_args():
    import argparse

    parser = argparse.ArgumentParser(description="Submit VOD CreateAigcAudioTask")
    parser.add_argument("--prompt", type=str, default=None, help="音频生成描述")
    parser.add_argument(
        "--scene-type",
        type=str,
        default="auto",
        choices=["auto", *VALID_SCENE_TYPES],
    )
    parser.add_argument("--preset", type=str, default="generic")
    parser.add_argument("--model-name", type=str, default=None)
    parser.add_argument("--model-version", type=str, default=None)
    parser.add_argument("--sub-app-id", type=int, default=None)
    parser.add_argument("--negative-prompt", type=str, default=None)
    parser.add_argument("--enhance-prompt", action="store_true")
    parser.add_argument("--lyrics", type=str, default=None)
    parser.add_argument("--additional-parameters", type=str, default=None)
    parser.add_argument("--video-infos", type=str, default=None)
    parser.add_argument("--audio-infos", type=str, default=None)
    parser.add_argument("--storage-mode", type=str, default="Temporary", choices=VALID_STORAGE_MODES)
    parser.add_argument("--output-audio-format", type=str, default="mp3", choices=VALID_AUDIO_FORMATS)
    parser.add_argument("--duration", type=int, default=None)
    parser.add_argument("--media-name", type=str, default=None)
    parser.add_argument("--class-id", type=int, default=None)
    parser.add_argument("--expire-time", type=str, default=None)
    parser.add_argument("--asset-name", type=str, default=None)
    parser.add_argument("--stdin", action="store_true")
    parser.add_argument("--list-presets", action="store_true")
    parser.add_argument("--region", default="ap-guangzhou")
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
            "message": "请提供 --prompt。",
        }, ensure_ascii=False, indent=2))
        sys.exit(1)
    if not args.scene_type:
        args.scene_type = "sfx"
    if not args.model_name:
        args.model_name = "Kling"
    if not args.model_version:
        args.model_version = "1.0"
    return args


def main():
    args = parse_args()
    load_sdk()
    cred = get_credentials()
    client = build_vod_client(cred, args.region)

    try:
        submit_resp = submit_task(client, args)
        task_id = submit_resp.get("TaskId", "")
        if not task_id:
            print(json.dumps({
                "error": "NO_TASK_ID",
                "message": "CreateAigcAudioTask 未返回 TaskId。",
                "response": submit_resp,
            }, ensure_ascii=False, indent=2))
            sys.exit(1)

        asset_slug = derive_asset_slug(
            asset_name=args.asset_name,
            prompt=args.prompt,
            preset_id=args.preset,
            task_id=task_id,
        )
        print(json.dumps({
            "task_id": task_id,
            "request_id": submit_resp.get("RequestId", ""),
            "asset_slug": asset_slug,
            "scene_type": args.scene_type,
            "message": "Task submitted successfully. Use query_job.py to poll for results.",
        }, ensure_ascii=False, indent=2))
    except TencentCloudSDKException as err:
        print(json.dumps({
            "error": "VOD_API_ERROR",
            "code": err.code if hasattr(err, "code") else "UNKNOWN",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)
    except ValueError as err:
        print(json.dumps({
            "error": "INVALID_INPUT",
            "message": str(err),
        }, ensure_ascii=False, indent=2))
        sys.exit(1)


if __name__ == "__main__":
    main()
