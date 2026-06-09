@tool
extends McpTestSuite

const CARD_SCENE := "res://resources/ui/components/ui_building_card.tscn"


func suite_name() -> String:
	return "ui_building_card"


func test_building_card_shows_locked_state() -> void:
	var scene: PackedScene = load(CARD_SCENE)
	assert_true(scene != null, "BuildingCard 场景应存在")
	var card = scene.instantiate()
	assert_true(card != null, "BuildingCard 应可实例化")
	assert_true(card.has_method("setup_locked"), "BuildingCard 应提供 setup_locked")
	assert_true(card.has_method("is_locked"), "BuildingCard 应提供 is_locked")
	card.call("setup_locked", "核电站", "城市等级 10")
	assert_true(bool(card.call("is_locked")), "应处于锁定态")
	card.queue_free()


func test_building_card_shows_recommended_badge() -> void:
	var scene: PackedScene = load(CARD_SCENE)
	assert_true(scene != null, "BuildingCard 场景应存在")
	var card = scene.instantiate()
	assert_true(card != null, "BuildingCard 应可实例化")
	assert_true(card.has_method("setup_available"), "BuildingCard 应提供 setup_available")
	assert_true(card.has_method("is_recommended"), "BuildingCard 应提供 is_recommended")
	card.call("setup_available", "石砌小屋", "1×1", true)
	assert_true(bool(card.call("is_recommended")), "应显示推荐态")
	card.queue_free()
