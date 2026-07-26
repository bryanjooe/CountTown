extends CharacterBody2D

var target: Node2D = null
@export var isFollow: bool = false
@export var speed: float = 400.0
@export var damage: int = 3

func _ready() -> void:
	# If NOT homing, rotate bullet once to face its initial travel direction (transform.x)
	if not isFollow:
		rotation = transform.x.angle()

func _process(delta: float) -> void:
	if isFollow:
		if is_instance_valid(target):
			global_position = global_position.move_toward(target.global_position, speed * delta)
			look_at(target.global_position)
		else:
			queue_free()
	else:
		global_position += transform.x * speed * delta
