extends Area2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	rotation = [0,90,180,180+90].pick_random()
	pass


func _process(delta: float) -> void:
	pass
