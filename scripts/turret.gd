extends Node2D

var closest
var isactive = true

var level = 0
var lvlDamage = [3,6,9]

@export var bulletscene : PackedScene
@export var turn_speed: float = 8.0

func _ready() -> void:
	pass


func _process(delta: float) -> void:
	$Joint/Mantle.frame = level
	$Joint/MantleSelect.frame = level
	
	if isactive == false:
		return
	
	var angle = wrapf($Joint.rotation_degrees, -180, 180)
	$Joint.scale.y = -1 if abs(angle) > 90 else 1
	
	closest = null
	for body in $ShootRadius.get_overlapping_areas():
		if body.is_in_group("clock"):
			if closest:
				if global_position.distance_to(body.global_position) < global_position.distance_to(closest.global_position):
					closest = body
			else:
				closest = body
	
	if closest:
		var target_angle = $Joint.global_position.angle_to_point(closest.global_position)
		$Joint.global_rotation = lerp_angle($Joint.global_rotation, target_angle, turn_speed * delta)
		#$Sprite2D.look_at(get_global_mouse_position())
		if $Cooldown.is_stopped():
			$Cooldown.start()
			print("started")
	pass

func shoot():
	if closest:
		var bullet = bulletscene.instantiate()
		bullet.global_position = $Joint/Barrel.global_position
		get_tree().root.add_child(bullet)
		bullet.target = closest
		bullet.damage = lvlDamage[level]
		$AnimationPlayer.play("recoil")
	pass

func _on_cooldown_timeout() -> void:
	shoot()
	pass


func _on_turret_area_mouse_entered() -> void:
	$Base.visible = false
	$BaseSelect.visible = true
	$Joint/Mantle.visible = false
	$Joint/MantleSelect.visible = true


func _on_turret_area_mouse_exited() -> void:
	$Base.visible = true
	$BaseSelect.visible = false
	$Joint/Mantle.visible = true
	$Joint/MantleSelect.visible = false
