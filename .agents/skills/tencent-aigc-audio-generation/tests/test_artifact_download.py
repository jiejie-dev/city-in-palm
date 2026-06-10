# -*- coding: utf-8 -*-

import tempfile
import unittest
from pathlib import Path
import sys


SCRIPT_DIR = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SCRIPT_DIR))

from _download import (
    derive_asset_slug,
    download_result_files,
    resolve_output_dir,
    resolve_output_path,
    write_asset_manifest,
)


class ArtifactDownloadTest(unittest.TestCase):
    def test_default_output_dir_uses_project_assets_slug_and_task_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")

            output_dir = resolve_output_dir(
                None,
                "251441341-AigcAudioTask-abc",
                project_root=project_root,
                asset_slug="fireworks_sfx",
            )

            self.assertEqual(
                output_dir,
                (
                    project_root
                    / "assets"
                    / "audio"
                    / "generated"
                    / "vod"
                    / "fireworks_sfx_251441341-AigcAudioTask-abc"
                ).resolve(),
            )

    def test_preset_output_path_for_sfx_ui_click(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")

            output_path = resolve_output_path(
                preset_id="sfx_ui_click",
                asset_slug="ui_click",
                task_id="task-1",
                project_root=project_root,
            )

            self.assertEqual(
                output_path,
                (project_root / "assets" / "audio" / "sfx" / "button_click.mp3").resolve(),
            )

    def test_download_result_files_writes_audio_with_res_path(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")
            source_file = project_root / "source.mp3"
            source_file.write_bytes(b"mp3-data")

            result_files = [{
                "type": "mp3",
                "url": source_file.as_uri(),
            }]

            output_path = resolve_output_path(
                preset_id="sfx_ui_click",
                asset_slug="ui_click",
                task_id="task-abc",
                project_root=project_root,
            )
            downloaded_files = download_result_files(
                result_files,
                output_path=output_path,
                project_root=project_root,
                asset_slug="ui_click",
            )

            self.assertEqual(output_path.read_bytes(), b"mp3-data")
            self.assertEqual(
                result_files[0]["res_path"],
                "res://assets/audio/sfx/button_click.mp3",
            )
            self.assertEqual(len(downloaded_files), 1)

    def test_derive_asset_slug_from_prompt_keyword(self):
        slug = derive_asset_slug(prompt="春节庆祝时的烟花声")
        self.assertEqual(slug, "fireworks")

    def test_write_manifest_uses_vod_suffix(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")
            output_dir = project_root / "out"
            output_dir.mkdir()

            manifest = write_asset_manifest(
                output_dir,
                {"result_files": [], "downloaded_files": []},
                "fireworks_sfx",
                "task-123",
                prompt="烟花声",
                preset_id="generic",
                project_root=project_root,
            )

            manifest_path = Path(manifest["local_path"])
            self.assertTrue(manifest_path.name.endswith(".vod-aigc.json"))
            self.assertEqual(
                manifest["res_path"],
                "res://out/fireworks_sfx.vod-aigc.json",
            )


if __name__ == "__main__":
    unittest.main()
