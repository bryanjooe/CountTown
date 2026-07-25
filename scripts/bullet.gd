extends CharacterBody2D

var target
@export var speed = 400.0
@export var damage = 3

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	if target:
		global_position = global_position.move_toward(target.global_position, speed * delta)
		look_at(target.global_position)
	pass
