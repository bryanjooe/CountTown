extends PathFollow2D

@export var speed = 0.04

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	progress_ratio += speed*delta
	$AnimatedSprite2D.frame = $Timer.time_left


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("bullet"):
		body.queue_free()
