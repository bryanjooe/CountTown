extends Area2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	rotation = [0,90,180,180+90].pick_random()
	pass
	
func destroy():
	$AnimatedSprite2D.play("destroy")

func _process(delta: float) -> void:
	pass


func _on_animated_sprite_2d_animation_finished() -> void:
	if $AnimatedSprite2D.animation == "destroy":
		get_tree().reload_current_scene()
	
	pass
