class_name BuildingEffects
extends RefCounted
## 建筑运行时特效辅助


static func create_production_smoke(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "ProductionSmoke"

	var particles := CPUParticles3D.new()
	particles.name = "SmokeParticles"
	particles.emitting = true
	particles.amount = 12
	particles.lifetime = 1.6
	particles.explosiveness = 0.0
	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 18.0
	particles.gravity = Vector3(0.0, 0.35, 0.0)
	particles.initial_velocity_min = 0.6
	particles.initial_velocity_max = 1.4
	particles.scale_amount_min = 0.35
	particles.scale_amount_max = 0.75
	particles.color = Color(0.75, 0.78, 0.82, 0.55)
	root.add_child(particles)
	parent.add_child(root)
	return root


static func create_upgrade_burst(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "UpgradeBurst"

	var particles := CPUParticles3D.new()
	particles.name = "BurstParticles"
	particles.one_shot = true
	particles.emitting = true
	particles.amount = 24
	particles.lifetime = 0.8
	particles.explosiveness = 0.95
	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 45.0
	particles.initial_velocity_min = 1.5
	particles.initial_velocity_max = 3.0
	particles.gravity = Vector3(0.0, -2.0, 0.0)
	particles.scale_amount_min = 0.2
	particles.scale_amount_max = 0.5
	particles.color = Color(1.0, 0.86, 0.2, 0.9)
	root.add_child(particles)
	parent.add_child(root)

	var cleanup := Timer.new()
	cleanup.one_shot = true
	cleanup.wait_time = 1.2
	cleanup.timeout.connect(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)
	root.add_child(cleanup)
	if root.is_inside_tree():
		cleanup.start()
	return root
