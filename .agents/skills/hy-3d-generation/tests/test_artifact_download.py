# -*- coding: utf-8 -*-

import tempfile
import unittest
from pathlib import Path
import sys


SCRIPT_DIR = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SCRIPT_DIR))

from _download import download_result_files, resolve_output_dir


class ArtifactDownloadTest(unittest.TestCase):
    def test_default_output_dir_uses_project_assets_job_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")

            output_dir = resolve_output_dir(None, "job-123", project_root=project_root)

            self.assertEqual(
                output_dir,
                (project_root / "assets" / "models" / "generated" / "hy3d" / "job-123").resolve(),
            )

    def test_download_result_files_adds_local_and_res_paths(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")
            source_dir = project_root / "source"
            source_dir.mkdir()
            model_file = source_dir / "city_house.glb"
            preview_file = source_dir / "city_house.png"
            model_file.write_bytes(b"glb-data")
            preview_file.write_bytes(b"png-data")

            result_files = [{
                "type": "GLB",
                "url": model_file.as_uri(),
                "preview_image_url": preview_file.as_uri(),
            }]

            output_dir = resolve_output_dir(None, "job-abc", project_root=project_root)
            downloaded_files = download_result_files(
                result_files,
                output_dir,
                project_root=project_root,
            )

            model_target = output_dir / "city_house.glb"
            preview_target = output_dir / "city_house.png"
            self.assertEqual(model_target.read_bytes(), b"glb-data")
            self.assertEqual(preview_target.read_bytes(), b"png-data")
            self.assertEqual(result_files[0]["local_path"], str(model_target.resolve()))
            self.assertEqual(result_files[0]["res_path"], "res://assets/models/generated/hy3d/job-abc/city_house.glb")
            self.assertEqual(result_files[0]["preview_image_local_path"], str(preview_target.resolve()))
            self.assertEqual(result_files[0]["preview_image_res_path"], "res://assets/models/generated/hy3d/job-abc/city_house.png")
            self.assertEqual(len(downloaded_files), 2)


if __name__ == "__main__":
    unittest.main()
