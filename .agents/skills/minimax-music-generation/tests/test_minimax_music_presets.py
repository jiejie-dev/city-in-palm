"""Tests for minimax-music-generation presets and path resolution."""

from pathlib import Path
import sys
import unittest


SKILL_SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SKILL_SCRIPTS))

from _download import (  # noqa: E402
    apply_preset_to_prompt,
    derive_asset_slug,
    preset_info,
    res_path_for,
    resolve_output_path,
)
from _presets import get_preset, list_presets  # noqa: E402


class MinimaxMusicPresetTests(unittest.TestCase):
    def test_list_presets_contains_bgm_main_menu(self):
        presets = list_presets()
        self.assertIn("bgm_main_menu", presets)
        self.assertIn("main_menu_theme.mp3", presets["bgm_main_menu"]["output_path"])

    def test_bgm_main_menu_output_path(self):
        preset = get_preset("bgm_main_menu")
        self.assertEqual(
            preset.output_path,
            "assets/audio/music/main_menu_theme.mp3",
        )
        self.assertTrue(preset.is_instrumental)

    def test_apply_preset_appends_suffix(self):
        preset = get_preset("bgm_gameplay")
        merged = apply_preset_to_prompt("Calm piano", preset)
        self.assertIn("loopable", merged.lower())
        self.assertIn("Calm piano", merged)

    def test_derive_asset_slug_from_prompt(self):
        self.assertEqual(derive_asset_slug(prompt="主菜单背景音乐"), "main_menu")

    def test_resolve_output_path_for_bgm(self):
        root = Path(__file__).resolve().parents[3]
        path = resolve_output_path(
            preset_id="bgm_main_menu",
            asset_slug="bgm_main_menu",
            task_id="task123",
            project_root=root,
        )
        self.assertTrue(str(path).endswith("assets/audio/music/main_menu_theme.mp3"))

    def test_preset_info_includes_used_by(self):
        info = preset_info("bgm_main_menu")
        self.assertIn("main_menu_theme", info["used_by"])
        self.assertTrue(info["example_res_path"].startswith("res://"))

    def test_res_path_for_relative_file(self):
        root = Path(__file__).resolve().parents[3]
        rel = root / "assets/audio/music/gameplay_theme.mp3"
        self.assertEqual(
            res_path_for(rel, root),
            "res://assets/audio/music/gameplay_theme.mp3",
        )

    def test_bgm_and_ambient_presets_are_instrumental(self):
        for preset_id in ("bgm_main_menu", "bgm_gameplay", "ambient_nature"):
            preset = get_preset(preset_id)
            self.assertTrue(preset.is_instrumental)


if __name__ == "__main__":
    unittest.main()
