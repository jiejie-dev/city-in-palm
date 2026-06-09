@tool
extends McpTestSuite

func suite_name() -> String:
	return "city_level_system"


func test_level_two_requires_population_and_development_xp() -> void:
	var evaluation: Dictionary = CityLevelManager.evaluate_level(2)
	assert_true(evaluation.has("checks"), "等级2应返回检查项")
	assert_eq(evaluation.get("checks", []).size(), 2, "等级2应有人口与发展度两项检查")
	assert_true(str(evaluation.get("description", "")).contains("人口"), "等级2应要求人口")
	assert_true(str(evaluation.get("description", "")).contains("发展度"), "等级2应要求发展度")


func test_progress_report_for_max_level() -> void:
	var report: Dictionary = CityLevelManager.get_progress_report(CityLevelManager.MAX_CITY_LEVEL)
	assert_true(report.get("is_max_level", false), "最高等级应标记为已满级")


func test_try_advance_without_conditions_stays_at_level_one() -> void:
	var previous_xp := CityLevelManager.development_xp
	var previous_population := GameManager.population
	CityLevelManager.development_xp = 0
	GameManager.population = 0

	var new_level: int = CityLevelManager.try_advance_city_level(1)
	assert_eq(new_level, 1, "无条件时不应升级")

	CityLevelManager.development_xp = previous_xp
	GameManager.population = previous_population


func test_development_xp_from_building_category() -> void:
	var previous_xp := CityLevelManager.development_xp
	CityLevelManager.development_xp = 0

	var road_base: int = int(CityLevelManager.XP_BY_CATEGORY.get(Constants.BuildingCategory.ROAD, 0))
	var road_xp: int = road_base * CityLevelManager.DEVELOPMENT_XP_BUILDING_SCALE
	assert_true(road_xp >= 160, "道路完工发展度应随 20 级标尺放大")

	CityLevelManager.add_development_xp(road_xp)
	assert_eq(CityLevelManager.development_xp, road_xp, "发展度应正确累加")

	CityLevelManager.development_xp = previous_xp


func test_legacy_city_level_migration() -> void:
	assert_eq(CityLevelManager.migrate_legacy_city_level(12), 20, "旧12级应映射到新20级")
	assert_eq(CityLevelManager.migrate_legacy_city_level(2), 3, "旧2级应映射到新3级")
