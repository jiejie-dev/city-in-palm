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


func test_high_xp_low_population_caps_at_level_one() -> void:
	var previous_xp := CityLevelManager.development_xp
	var previous_population := GameManager.population
	var previous_city_level := GameManager.city_level

	CityLevelManager.development_xp = 1_200_000
	GameManager.population = 100
	GameManager.city_level = 1

	assert_eq(
		CityLevelManager.get_highest_qualified_level(),
		1,
		"100人口即使发展度达标终局也不应超过1级"
	)
	assert_eq(
		CityLevelManager.try_advance_city_level(1),
		1,
		"仅靠发展度不应晋升"
	)

	CityLevelManager.development_xp = previous_xp
	GameManager.population = previous_population
	GameManager.city_level = previous_city_level


func test_high_population_low_xp_caps_below_population_tier() -> void:
	var previous_xp := CityLevelManager.development_xp
	var previous_population := GameManager.population

	CityLevelManager.development_xp = 0
	GameManager.population = 55_000

	assert_eq(
		CityLevelManager.get_highest_qualified_level(),
		1,
		"人口达13级门槛但发展度不足时应停在1级"
	)

	CityLevelManager.development_xp = 69_999
	assert_eq(
		CityLevelManager.get_highest_qualified_level(),
		12,
		"发展度差1点时不应进入13级"
	)

	CityLevelManager.development_xp = 70_000
	assert_eq(
		CityLevelManager.get_highest_qualified_level(),
		13,
		"人口与发展度同时达标才应进入13级"
	)

	CityLevelManager.development_xp = previous_xp
	GameManager.population = previous_population


func test_sync_clamps_legacy_inflated_city_level() -> void:
	var previous_xp := CityLevelManager.development_xp
	var previous_population := GameManager.population
	var previous_city_level := GameManager.city_level

	GameManager.city_level = CityLevelManager.migrate_legacy_city_level(7)
	GameManager.population = 100
	CityLevelManager.development_xp = 200_000

	CityLevelManager.sync_and_try_advance()
	assert_eq(
		GameManager.city_level,
		1,
		"旧档映射的13级在人口不足时应回落到1级"
	)

	CityLevelManager.development_xp = previous_xp
	GameManager.population = previous_population
	GameManager.city_level = previous_city_level


func test_milestone_threshold_numerical_table() -> void:
	var cases: Array[Dictionary] = [
		{"pop": 0, "xp": 0, "expected": 1},
		{"pop": 199, "xp": 400, "expected": 1},
		{"pop": 200, "xp": 399, "expected": 1},
		{"pop": 200, "xp": 400, "expected": 2},
		{"pop": 499, "xp": 900, "expected": 2},
		{"pop": 500, "xp": 900, "expected": 3},
		{"pop": 100, "xp": 1_200_000, "expected": 1},
		{"pop": 55_000, "xp": 70_000, "expected": 13},
		{"pop": 1_000_000, "xp": 1_200_000, "expected": 20},
	]
	var previous_xp := CityLevelManager.development_xp
	var previous_population := GameManager.population

	for case_data in cases:
		GameManager.population = int(case_data.get("pop", 0))
		CityLevelManager.development_xp = int(case_data.get("xp", 0))
		var expected: int = int(case_data.get("expected", 1))
		assert_eq(
			CityLevelManager.get_highest_qualified_level(),
			expected,
			"人口%d+发展度%d应判定为Lv.%d" % [
				GameManager.population,
				CityLevelManager.development_xp,
				expected,
			]
		)

	CityLevelManager.development_xp = previous_xp
	GameManager.population = previous_population
