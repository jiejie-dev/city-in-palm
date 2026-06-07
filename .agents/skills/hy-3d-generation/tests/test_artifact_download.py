# -*- coding: utf-8 -*-

import tempfile
import unittest
from pathlib import Path
import sys


SCRIPT_DIR = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SCRIPT_DIR))

from _download import derive_asset_slug, download_result_files, resolve_output_dir, write_asset_manifest


class ArtifactDownloadTest(unittest.TestCase):
    def test_default_output_dir_uses_project_assets_slug_and_job_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")

            output_dir = resolve_output_dir(
                None,
                "job-123",
                project_root=project_root,
                asset_slug="city_house",
            )

            self.assertEqual(
                output_dir,
                (project_root / "assets" / "models" / "generated" / "hy3d" / "city_house_job-123").resolve(),
            )

    def test_download_result_files_uses_meaningful_names_and_saves_all_previews(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")
            source_dir = project_root / "source"
            source_dir.mkdir()
            model_file = source_dir / "city_house.glb"
            preview_file = source_dir / "city_house.png"
            side_preview_file = source_dir / "city_house_side.png"
            model_file.write_bytes(b"glb-data")
            preview_file.write_bytes(b"png-data")
            side_preview_file.write_bytes(b"side-png-data")

            result_files = [{
                "type": "GLB",
                "url": model_file.as_uri(),
                "preview_image_url": preview_file.as_uri(),
                "preview_images": [
                    {"url": preview_file.as_uri(), "view_type": "front"},
                    {"url": side_preview_file.as_uri(), "view_type": "left"},
                ],
            }]

            output_dir = resolve_output_dir(
                None,
                "job-abc",
                project_root=project_root,
                asset_slug="city_house",
            )
            downloaded_files = download_result_files(
                result_files,
                output_dir,
                project_root=project_root,
                asset_slug="city_house",
            )

            model_target = output_dir / "city_house.glb"
            preview_target = output_dir / "city_house_preview_front.png"
            side_preview_target = output_dir / "city_house_preview_left.png"
            self.assertEqual(model_target.read_bytes(), b"glb-data")
            self.assertEqual(preview_target.read_bytes(), b"png-data")
            self.assertEqual(side_preview_target.read_bytes(), b"side-png-data")
            self.assertEqual(result_files[0]["local_path"], str(model_target.resolve()))
            self.assertEqual(result_files[0]["res_path"], "res://assets/models/generated/hy3d/city_house_job-abc/city_house.glb")
            self.assertEqual(result_files[0]["preview_image_local_path"], str(preview_target.resolve()))
            self.assertEqual(result_files[0]["preview_image_res_path"], "res://assets/models/generated/hy3d/city_house_job-abc/city_house_preview_front.png")
            self.assertEqual(result_files[0]["preview_images"][1]["res_path"], "res://assets/models/generated/hy3d/city_house_job-abc/city_house_preview_left.png")
            self.assertEqual(len(downloaded_files), 3)

    def test_prompt_derives_meaningful_english_asset_slug(self):
        self.assertEqual(
            derive_asset_slug(prompt="测试用：一个简单的方形城市小屋白模"),
            "city_house",
        )

    def test_manifest_links_human_name_to_job_id(self):
        with tempfile.TemporaryDirectory() as tmp:
            project_root = Path(tmp)
            (project_root / "project.godot").write_text("", encoding="utf-8")
            output_dir = resolve_output_dir(
                None,
                "job-xyz",
                project_root=project_root,
                asset_slug="city_hall",
            )
            result = {
                "result_files": [],
                "downloaded_files": [],
            }

            manifest = write_asset_manifest(
                output_dir,
                result,
                "city_hall",
                "job-xyz",
                prompt="一座市政厅",
                project_root=project_root,
            )

            manifest_path = Path(manifest["local_path"])
            self.assertTrue(manifest_path.exists())
            self.assertEqual(manifest_path.name, "city_hall.hy3d.json")
            self.assertEqual(manifest["res_path"], "res://assets/models/generated/hy3d/city_hall_job-xyz/city_hall.hy3d.json")

            self.assertEqual(
                derive_asset_slug(job_id="job-xyz", project_root=project_root),
                "city_hall",
            )


if __name__ == "__main__":
    unittest.main()
