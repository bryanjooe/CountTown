extends BaseTurret

func _ready() -> void:
	turretName = "Plasma"
	level = 0
	lvlDamage = [3, 6, 9]
	lvlRadius = [150.0, 200.0, 250.0]
	lvlCost = [20, 30, 40]
	
	update_ui_text()

func select_target() -> Node2D:
	var closest_enemy: Node2D = null
	var shortest_dist: float = INF
	
	for body in $ShootRadius.get_overlapping_areas():
		if body.is_in_group("clock"):
			var dist = global_position.distance_to(body.global_position)
			if dist < shortest_dist:
				shortest_dist = dist
				closest_enemy = body
	return closest_enemy
