"""Tests for minimax-image-generation presets and path resolution."""

from pathlib import Path
import sys
import unittest


SKILL_SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SKILL_SCRIPTS))

from _download import (  # noqa: E402
    apply_preset_to_prompt,
    build_output_paths_for_batch,
    derive_asset_slug,
    preset_info,
    res_path_for,
)
from _presets import get_preset, list_presets  # noqa: E402


class MinimaxImagePresetTests(unittest.TestCase):
    def test_list_presets_contains_grass(self):
        presets = list_presets()
        self.assertIn("grass", presets)
        self.assertIn("grass_albedo.png", presets["grass"]["output_path"])

    def test_grass_output_path(self):
        preset = get_preset("grass")
        self.assertEqual(
            preset.output_path,
            "assets/textures/terrain/grass_albedo.png",
        )

    def test_apply_preset_appends_suffix(self):
        preset = get_preset("grass")
        merged = apply_preset_to_prompt("自然短草", preset)
        self.assertIn("seamless tileable", merged.lower())
        self.assertIn("自然短草", merged)

    def test_derive_asset_slug_from_prompt(self):
        self.assertEqual(derive_asset_slug(prompt="生成草皮贴图"), "grass")

    def test_build_output_paths_for_grass(self):
        paths = build_output_paths_for_batch(
            preset_id="grass",
            asset_slug="grass",
            task_id="task123",
            count=1,
            project_root=Path(__file__).resolve().parents[3],
        )
        self.assertTrue(str(paths[0]).endswith("assets/textures/terrain/grass_albedo.png"))

    def test_preset_info_includes_used_by(self):
        info = preset_info("grass")
        self.assertIn("grid_visualizer", info["used_by"])
        self.assertTrue(info["example_res_path"].startswith("res://"))

    def test_res_path_for_relative_file(self):
        root = Path(__file__).resolve().parents[3]
        rel = root / "assets/textures/terrain/grass_albedo.png"
        self.assertEqual(
            res_path_for(rel, root),
            "res://assets/textures/terrain/grass_albedo.png",
        )


if __name__ == "__main__":
    unittest.main()
