extends BaseTurret

func _ready() -> void:
	turretName = "Heat"
	level = 0
	lvlDamage = [3, 6, 9]
	lvlRadius = [150.0, 200.0, 250.0]
	lvlCost = [40, 50, 60]
	
	update_ui_text()

func select_target() -> Node2D:
	var priority_enemy: Node2D = null
	var lowest_time: float = INF
	
	for body in $ShootRadius.get_overlapping_areas():
		if body.is_in_group("clock"):
			var parent = body.get_parent()
			
			if parent and "timeRemaining" in parent:
				if parent.timeRemaining < lowest_time:
					lowest_time = parent.timeRemaining
					priority_enemy = body
					
	return priority_enemy
