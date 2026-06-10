# -*- coding: utf-8 -*-

import json
import os
import sys
import time

from _bootstrap import ensure_vod_sdk


credential = None
TencentCloudSDKException = Exception
ClientProfile = None
HttpProfile = None
vod_client = None
models = None

VALID_SCENE_TYPES = ("sfx", "music")
VALID_STORAGE_MODES = ("Temporary", "Permanent", "Url")
VALID_AUDIO_FORMATS = ("mp3", "wav")

TASK_STATUS_FINISH = "FINISH"
TASK_STATUS_FAIL = "FAIL"
POLLING_STATUSES = {"", "WAITING", "PROCESSING", "RUN", "WAIT"}


def load_sdk():
    global credential
    global TencentCloudSDKException
    global ClientProfile
    global HttpProfile
    global vod_client
    global models

    ensure_vod_sdk()

    from tencentcloud.common import credential as credential_module
    from tencentcloud.common.exception.tencent_cloud_sdk_exception import (
        TencentCloudSDKException as TencentCloudSDKExceptionClass,
    )
    from tencentcloud.common.profile.client_profile import ClientProfile as ClientProfileClass
    from tencentcloud.common.profile.http_profile import HttpProfile as HttpProfileClass
    from tencentcloud.vod.v20180717 import vod_client as vod_client_module
    from tencentcloud.vod.v20180717 import models as models_module

    credential = credential_module
    TencentCloudSDKException = TencentCloudSDKExceptionClass
    ClientProfile = ClientProfileClass
    HttpProfile = HttpProfileClass
    vod_client = vod_client_module
    models = models_module


def get_credentials():
    secret_id = os.getenv("TENCENTCLOUD_SECRET_ID")
    secret_key = os.getenv("TENCENTCLOUD_SECRET_KEY")

    if not secret_id or not secret_key:
        error_msg = {
            "error": "CREDENTIALS_NOT_CONFIGURED",
            "message": (
                "Tencent Cloud API credentials not found in environment variables. "
                "Please set TENCENTCLOUD_SECRET_ID and TENCENTCLOUD_SECRET_KEY."
            ),
            "guide": {
                "step1": "开通云点播服务: https://console.cloud.tencent.com/vod/overview",
                "step2": "获取 API 密钥: https://console.cloud.tencent.com/cam/capi",
                "step3_linux": (
                    'export TENCENTCLOUD_SECRET_ID="your_id" && '
                    'export TENCENTCLOUD_SECRET_KEY="your_key"'
                ),
                "step3_windows": (
                    '$env:TENCENTCLOUD_SECRET_ID="your_id"; '
                    '$env:TENCENTCLOUD_SECRET_KEY="your_key"'
                ),
                "sub_app_id": (
                    "2023-12-25 后开通点播需设置 TENCENTCLOUD_VOD_SUB_APP_ID 或传 --sub-app-id"
                ),
            },
        }
        print(json.dumps(error_msg, ensure_ascii=False, indent=2))
        sys.exit(1)

    token = os.getenv("TENCENTCLOUD_TOKEN")
    if token:
        return credential.Credential(secret_id, secret_key, token)
    return credential.Credential(secret_id, secret_key)


def resolve_sub_app_id(sub_app_id=None):
    if sub_app_id is not None:
        return int(sub_app_id)
    env_value = os.getenv("TENCENTCLOUD_VOD_SUB_APP_ID", "").strip()
    if env_value:
        return int(env_value)
    return None


def build_vod_client(cred, region="ap-guangzhou"):
    http_profile = HttpProfile()
    http_profile.endpoint = "vod.tencentcloudapi.com"

    client_profile = ClientProfile()
    client_profile.httpProfile = http_profile

    return vod_client.VodClient(cred, region, client_profile)


def parse_json_arg(value, field_name):
    if not value:
        return None
    if isinstance(value, (list, dict)):
        return value
    try:
        return json.loads(value)
    except json.JSONDecodeError as err:
        raise ValueError(f"{field_name} must be valid JSON: {err}") from err


def build_submit_params(args):
    params = {}

    sub_app_id = resolve_sub_app_id(getattr(args, "sub_app_id", None))
    if sub_app_id is not None:
        params["SubAppId"] = sub_app_id

    if args.model_name:
        params["ModelName"] = args.model_name
    if args.model_version:
        params["ModelVersion"] = args.model_version
    if args.scene_type:
        params["SceneType"] = args.scene_type
    if args.prompt:
        params["Prompt"] = args.prompt
    if args.negative_prompt:
        params["NegativePrompt"] = args.negative_prompt
    if args.enhance_prompt:
        params["EnhancePrompt"] = True

    video_infos = parse_json_arg(getattr(args, "video_infos", None), "video_infos")
    if video_infos:
        params["VideoInfos"] = video_infos

    audio_infos = parse_json_arg(getattr(args, "audio_infos", None), "audio_infos")
    if audio_infos:
        params["AudioInfos"] = audio_infos

    output_config = {}
    if args.storage_mode:
        output_config["StorageMode"] = args.storage_mode
    if args.output_audio_format:
        output_config["OutputAudioFormat"] = args.output_audio_format
    if args.duration is not None:
        output_config["Duration"] = args.duration
    if args.media_name:
        output_config["MediaName"] = args.media_name
    if args.class_id is not None:
        output_config["ClassId"] = args.class_id
    if args.expire_time:
        output_config["ExpireTime"] = args.expire_time
    if output_config:
        params["OutputConfig"] = output_config

    additional = getattr(args, "additional_parameters", None)
    lyrics = getattr(args, "lyrics", None)
    if lyrics and not additional:
        additional = json.dumps({"lyrics": lyrics}, ensure_ascii=False)
    elif isinstance(additional, dict):
        additional = json.dumps(additional, ensure_ascii=False)
    if additional:
        params["AdditionalParameters"] = additional

    return params


def submit_task(client, args):
    req = models.CreateAigcAudioTaskRequest()
    params = build_submit_params(args)
    req.from_json_string(json.dumps(params))
    resp = client.CreateAigcAudioTask(req)
    return json.loads(resp.to_json_string())


def describe_task(client, task_id, sub_app_id=None):
    req = models.DescribeTaskDetailRequest()
    params = {"TaskId": task_id}
    resolved_sub_app_id = resolve_sub_app_id(sub_app_id)
    if resolved_sub_app_id is not None:
        params["SubAppId"] = resolved_sub_app_id
    req.from_json_string(json.dumps(params))
    resp = client.DescribeTaskDetail(req)
    return json.loads(resp.to_json_string())


def extract_aigc_audio_task(response):
    return response.get("AigcAudioTask") or {}


def task_status_from_response(response):
    nested = extract_aigc_audio_task(response)
    return nested.get("Status") or response.get("Status", "")


def is_task_success(response):
    status = task_status_from_response(response)
    if status != TASK_STATUS_FINISH:
        return False

    nested = extract_aigc_audio_task(response)
    err_code = nested.get("ErrCode")
    if err_code not in (None, 0):
        return False
    err_code_ext = nested.get("ErrCodeExt", "")
    if err_code_ext:
        return False
    return True


def is_task_failed(response):
    status = task_status_from_response(response)
    if status == TASK_STATUS_FAIL or "FAIL" in str(status).upper():
        return True

    nested = extract_aigc_audio_task(response)
    if nested.get("Status") == TASK_STATUS_FAIL:
        return True
    err_code = nested.get("ErrCode")
    if nested.get("Status") == TASK_STATUS_FINISH and err_code not in (None, 0):
        return True
    if nested.get("ErrCodeExt"):
        return True
    return False


def format_result_files(response):
    nested = extract_aigc_audio_task(response)
    output = nested.get("Output") or {}
    files = []

    for key in ("AudioInfos", "VideoInfos"):
        for item in output.get(key) or []:
            file_url = item.get("FileUrl") or item.get("Url")
            if not file_url:
                continue
            files.append({
                "type": item.get("FileType") or ("mp3" if key == "AudioInfos" else "mp4"),
                "url": file_url,
                "file_id": item.get("FileId", ""),
                "duration": item.get("Duration"),
                "storage_mode": item.get("StorageMode", ""),
                "media_name": item.get("MediaName", ""),
                "source": key,
            })
    return files


def poll_task(client, task_id, poll_interval, max_poll_time, sub_app_id=None):
    start_time = time.time()

    while True:
        elapsed = time.time() - start_time
        if elapsed > max_poll_time:
            print(json.dumps({
                "error": "POLL_TIMEOUT",
                "message": f"Task {task_id} did not complete within {max_poll_time}s.",
                "task_id": task_id,
            }, ensure_ascii=False, indent=2))
            sys.exit(1)

        response = describe_task(client, task_id, sub_app_id=sub_app_id)

        if is_task_success(response):
            return response
        if is_task_failed(response):
            nested = extract_aigc_audio_task(response)
            print(json.dumps({
                "error": "TASK_FAILED",
                "task_id": task_id,
                "status": task_status_from_response(response),
                "error_code": nested.get("ErrCode", ""),
                "error_code_ext": nested.get("ErrCodeExt", ""),
                "error_message": nested.get("Message", response.get("Message", "")),
            }, ensure_ascii=False, indent=2))
            sys.exit(1)

        status = task_status_from_response(response) or "PROCESSING"
        progress = nested.get("Progress") if (nested := extract_aigc_audio_task(response)) else None
        progress_text = f", progress={progress}%" if progress is not None else ""
        print(
            f"[INFO] Task {task_id} status: {status}{progress_text}, "
            f"elapsed: {int(elapsed)}s, next poll in {poll_interval}s...",
            file=sys.stderr,
        )
        time.sleep(poll_interval)


def apply_preset_defaults(args):
    from _presets import apply_preset_to_prompt, get_preset

    preset_id = getattr(args, "preset", None) or "generic"
    try:
        preset = get_preset(preset_id)
    except ValueError:
        return args

    if not args.scene_type or args.scene_type == "auto":
        args.scene_type = preset.scene_type
    if not args.model_name:
        args.model_name = preset.model_name
    if not args.model_version:
        args.model_version = preset.model_version
    if args.duration is None and preset.default_duration:
        args.duration = preset.default_duration
    if args.prompt:
        args.prompt = apply_preset_to_prompt(args.prompt, preset)
    elif preset.prompt_suffix:
        args.prompt = preset.prompt_suffix

    return args
