# -*- coding: utf-8 -*-

import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys


PACKAGE_NAME = "tencentcloud-sdk-python"
SDK_MODULE = "tencentcloud.vod.v20180717"
BOOTSTRAP_MARK_ENV = "VOD_AIGC_AUDIO_BOOTSTRAPPED_PYTHON"
DEFAULT_INDEX_URL = "https://pypi.org/simple"


def ensure_vod_sdk():
    if _module_available(SDK_MODULE):
        return

    current_python = str(Path(sys.executable).resolve())
    if os.getenv(BOOTSTRAP_MARK_ENV) == current_python:
        _exit_json({
            "error": "SDK_IMPORT_FAILED_AFTER_BOOTSTRAP",
            "message": (
                f"{SDK_MODULE} is still unavailable after dependency bootstrap. "
                "Please remove the cached environment and retry."
            ),
            "venv_python": current_python,
        })

    venv_dir = _venv_dir()
    venv_python = _venv_python(venv_dir)

    print(f"[INFO] {PACKAGE_NAME} not found. Preparing isolated environment: {venv_dir}", file=sys.stderr)
    _create_venv(venv_dir)
    _install_sdk(venv_python)

    env = os.environ.copy()
    env[BOOTSTRAP_MARK_ENV] = str(venv_python.resolve())
    print(f"[INFO] Re-running with isolated Python: {venv_python}", file=sys.stderr)
    os.execve(str(venv_python), [str(venv_python), *sys.argv], env)


def _module_available(module_name):
    try:
        return importlib.util.find_spec(module_name) is not None
    except (ImportError, ModuleNotFoundError):
        return False


def _venv_dir():
    custom_dir = os.getenv("VOD_AIGC_AUDIO_VENV_DIR")
    if custom_dir:
        return Path(custom_dir).expanduser().resolve()
    return (Path.home() / ".cache" / "codex" / "tencent-aigc-audio-generation" / "venv").resolve()


def _venv_python(venv_dir):
    if os.name == "nt":
        return venv_dir / "Scripts" / "python.exe"
    return venv_dir / "bin" / "python"


def _create_venv(venv_dir):
    if _venv_python(venv_dir).exists():
        return

    venv_dir.parent.mkdir(parents=True, exist_ok=True)
    uv = shutil.which("uv")
    if uv:
        result = _run([
            uv,
            "venv",
            "--no-project",
            "--allow-existing",
            "--python",
            sys.executable,
            str(venv_dir),
        ])
        if result.returncode == 0:
            return
        print("[WARN] uv venv failed; falling back to python -m venv.", file=sys.stderr)
        _print_process_output(result)

    result = _run([sys.executable, "-m", "venv", str(venv_dir)])
    if result.returncode != 0:
        _exit_process_error("VENV_CREATE_FAILED", result)


def _install_sdk(venv_python):
    if not venv_python.exists():
        _exit_json({
            "error": "VENV_PYTHON_NOT_FOUND",
            "message": f"Python executable not found in virtual environment: {venv_python}",
        })

    if _module_available_in_python(venv_python, SDK_MODULE):
        return

    index_url = os.getenv("VOD_AIGC_AUDIO_PIP_INDEX_URL", DEFAULT_INDEX_URL)
    uv = shutil.which("uv")
    if uv:
        result = _run([
            uv,
            "pip",
            "install",
            "--python",
            str(venv_python),
            "--default-index",
            index_url,
            PACKAGE_NAME,
            "-q",
        ])
        if result.returncode == 0:
            return
        print("[WARN] uv pip install failed; falling back to pip in venv.", file=sys.stderr)
        _print_process_output(result)

    result = _run([
        str(venv_python),
        "-m",
        "pip",
        "install",
        "--disable-pip-version-check",
        "--index-url",
        index_url,
        PACKAGE_NAME,
        "-q",
    ])
    if result.returncode != 0:
        _exit_process_error("SDK_INSTALL_FAILED", result)


def _module_available_in_python(python, module_name):
    code = (
        "import importlib.util, sys; "
        f"sys.exit(0 if importlib.util.find_spec({module_name!r}) else 1)"
    )
    result = _run([str(python), "-c", code])
    return result.returncode == 0


def _run(cmd):
    return subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )


def _exit_process_error(error, result):
    _exit_json({
        "error": error,
        "command": _safe_command(result.args),
        "stdout": _truncate(result.stdout),
        "stderr": _truncate(result.stderr),
    })


def _print_process_output(result):
    if result.stdout:
        print(_truncate(result.stdout), file=sys.stderr)
    if result.stderr:
        print(_truncate(result.stderr), file=sys.stderr)


def _safe_command(args):
    return " ".join(str(arg) for arg in args)


def _truncate(text, limit=4000):
    if not text:
        return ""
    if len(text) <= limit:
        return text
    return text[:limit] + "...[truncated]"


def _exit_json(payload):
    print(json.dumps(payload, ensure_ascii=False, indent=2))
    sys.exit(1)
