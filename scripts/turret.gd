extends Node2D

var closest

@export var bulletscene : PackedScene

func _ready() -> void:
	pass


func _process(delta: float) -> void:
	closest = null
	for body in $Area2D.get_overlapping_areas():
		if body.is_in_group("clock"):
			if closest:
				if global_position.distance_to(body) < global_position.distance_to(closest):
					closest = body
			else:
				closest = body
	
	if closest:
		look_at(closest.get_global_position())
		if $Cooldown.is_stopped():
			$Cooldown.start()
			print("started")
	pass

func shoot():
	if closest:
		var bullet = bulletscene.instantiate()
		bullet.global_position = $Sprite2D/Barrel.global_position
		get_tree().root.add_child(bullet)
		bullet.target = closest
	pass

func _on_cooldown_timeout() -> void:
	shoot()
	pass
