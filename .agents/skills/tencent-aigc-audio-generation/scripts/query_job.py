# -*- coding: utf-8 -*-
"""
Query a Tencent Cloud VOD AIGC audio task via DescribeTaskDetail.
"""

import json
import sys

from _api import (
    TencentCloudSDKException,
    build_vod_client,
    describe_task,
    format_result_files,
    get_credentials,
    is_task_failed,
    is_task_success,
    load_sdk,
    poll_task,
    task_status_from_response,
)
from _download import (
    DownloadError,
    derive_asset_slug,
    download_result_files,
    preset_info,
    resolve_output_path,
    write_asset_manifest,
)


def parse_args():
    import argparse

    parser = argparse.ArgumentParser(description="Query VOD AIGC audio task (DescribeTaskDetail)")
    parser.add_argument("task_id", help="CreateAigcAudioTask 返回的 TaskId")
    parser.add_argument("--poll-interval", type=int, default=10)
    parser.add_argument("--max-poll-time", type=int, default=600)
    parser.add_argument("--no-poll", action="store_true", help="仅查询一次")
    parser.add_argument("--sub-app-id", type=int, default=None)
    parser.add_argument("--preset", type=str, default="generic")
    parser.add_argument("--asset-name", type=str, default=None)
    parser.add_argument("--output-dir", type=str, default=None)
    parser.add_argument("--output-file", type=str, default=None)
    parser.add_argument("--output-audio-format", type=str, default="mp3")
    parser.add_argument("--no-download", action="store_true")
    parser.add_argument("--region", default="ap-guangzhou")
    return parser.parse_args()


def attach_downloads(result, result_files, args, asset_slug):
    output_path = resolve_output_path(
        preset_id=args.preset,
        output_dir=args.output_dir,
        output_file=args.output_file,
        asset_slug=asset_slug,
        task_id=args.task_id,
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
        args.task_id,
        preset_id=args.preset,
    )
    try:
        result["used_by"] = preset_info(args.preset)["used_by"]
    except ValueError:
        result["used_by"] = ""


def build_result(args, response, asset_slug):
    status = task_status_from_response(response)
    result_files = format_result_files(response)
    result = {
        "task_id": args.task_id,
        "status": "success" if is_task_success(response) else status,
        "asset_slug": asset_slug,
        "preset": args.preset,
        "result_files": result_files,
    }
    if not args.no_download and result_files and is_task_success(response):
        attach_downloads(result, result_files, args, asset_slug)
    return result


def main():
    args = parse_args()
    load_sdk()
    cred = get_credentials()
    client = build_vod_client(cred, args.region)
    asset_slug = derive_asset_slug(
        asset_name=args.asset_name,
        task_id=args.task_id,
        preset_id=args.preset,
    )

    try:
        if args.no_poll:
            response = describe_task(client, args.task_id, sub_app_id=args.sub_app_id)
            if is_task_failed(response):
                from _api import extract_aigc_audio_task
                nested = extract_aigc_audio_task(response)
                print(json.dumps({
                    "error": "TASK_FAILED",
                    "task_id": args.task_id,
                    "status": task_status_from_response(response),
                    "error_code": nested.get("ErrCode", ""),
                    "error_code_ext": nested.get("ErrCodeExt", ""),
                    "error_message": nested.get("Message", ""),
                }, ensure_ascii=False, indent=2))
                sys.exit(1)

            result = build_result(args, response, asset_slug)
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return

        print(f"[INFO] Polling task {args.task_id}...", file=sys.stderr)
        response = poll_task(
            client,
            args.task_id,
            args.poll_interval,
            args.max_poll_time,
            sub_app_id=args.sub_app_id,
        )
        result = build_result(args, response, asset_slug)
        print(json.dumps(result, ensure_ascii=False, indent=2))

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


if __name__ == "__main__":
    main()
