extends BaseTurret

@export_group("Shotgun Projectile")
@export var shotgun_bullet_scene: PackedScene 

@export_group("Shotgun Settings")
@export var lvl_pellet_count: Array[int] = [3, 5, 7]
@export var spread_angle_degrees: float = 30.0

func _ready() -> void:
	if shotgun_bullet_scene:
		bulletscene = shotgun_bullet_scene

	turretName = "Spread"
	level = 0
	lvlDamage = [1, 2, 3]
	lvlRadius = [90.0, 130.0, 160.0]
	lvlCost = [40, 60, 100]
	
	super._ready()

func select_target() -> Node2D:
	var closest_enemy: Node2D = null
	var shortest_dist: float = INF
	
	var overlapping_areas = $ShootRadius.get_overlapping_areas()
	
	for area in overlapping_areas:
		if is_instance_valid(area) and area.is_in_group("clock"):
			var dist = global_position.distance_to(area.global_position)
			if dist < shortest_dist:
				shortest_dist = dist
				closest_enemy = area
				
	return closest_enemy

func shoot() -> void:
	$ShootSound.play()
	target = select_target()
	if not target or not bulletscene:
		return

	var spawn_pos = $Joint/Barrel.global_position
	var base_angle = $Joint.global_rotation
	
	# Fetch current pellet count based on level
	var current_pellets = lvl_pellet_count[clampi(level, 0, lvl_pellet_count.size() - 1)]
	
	var spread_rad = deg_to_rad(spread_angle_degrees)
	var angle_step = spread_rad / float(current_pellets - 1) if current_pellets > 1 else 0.0
	var start_angle = base_angle - (spread_rad / 2.0)

	for i in range(current_pellets):
		var current_angle = start_angle + (angle_step * i)
		
		var bullet = bulletscene.instantiate()
		bullet.global_position = spawn_pos
		bullet.global_rotation = current_angle
		
		bullet.damage = lvlDamage[level]
		get_tree().root.add_child(bullet)

	if $AnimationPlayer and $AnimationPlayer.has_animation("recoil"):
		$AnimationPlayer.play("recoil")

# Overrides UI text to display pellet count upgrades
func update_ui_text() -> void:
	super.update_ui_text()
	
	var cur_pellets = lvl_pellet_count[clampi(level, 0, lvl_pellet_count.size() - 1)]
	if level < lvlDamage.size() - 1:
		var next_pellets = lvl_pellet_count[level + 1]
		$UpgradeUI/VBoxContainer/Damage.text += " (" + str(cur_pellets) + " -> " + str(next_pellets) + " pellets)"
	else:
		$UpgradeUI/VBoxContainer/Damage.text += " (" + str(cur_pellets) + " pellets)"
