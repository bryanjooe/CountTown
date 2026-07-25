extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#$AnimatedSprite2D.rotation_degrees = randi_range(0,360)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_animated_sprite_2d_animation_finished() -> void:
	queue_free()
	pass # Replace with function body.
