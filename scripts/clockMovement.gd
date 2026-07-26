extends PathFollow2D

@export var moneyMultiplier: int = 2
@export var speed: float = 25.0
@export var minSpeed: float = 5.0
@export var maxSpeed: float = 50.0
@export var count_down_time: float = 10.0
@export var explosion_scene: PackedScene

var timeRemaining: float = 0.0
var slowAmount = 0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer

func _ready() -> void:
	reset_timer()

func _process(delta: float) -> void:
	progress += clamp(speed-slowAmount,minSpeed,maxSpeed) * delta
	timeRemaining = timer.time_left
	
	if sprite.sprite_frames:
		sprite.frame = int(timeRemaining)+1

func add_time(amount: float) -> void:
	var new_time: float = clamp(timeRemaining + amount, 0.0, count_down_time)
	reset_timer(new_time)

func reset_timer(time: float = -1.0) -> void:
	var target_time: float = time if time >= 0.0 else count_down_time
	timeRemaining = target_time
	$AnimationPlayer.play("rewind")
	$HitSound.play()
	
	if target_time > 0.0:
		timer.start(target_time)
	else:
		_on_timer_timeout()

func reachedEnd() -> void:
	var base_earned = timeRemaining * moneyMultiplier
	var weight = 1.0 + (1.0 / (timeRemaining + 1.0))
	var max_multiplier_cap = 10
	var weighted_bonus = min(weight, max_multiplier_cap)
	Global.addMoney(base_earned * weighted_bonus)
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("bullet"):
		var damage: float = body.get("damage") if "damage" in body else 0.0
		if body.isFollow:
			if body.target == $Area2D:
				add_time(damage)
				body.queue_free()
		else:
			add_time(damage)
			body.queue_free()

func _on_area_2d_body_exited(body: Node2D) -> void:
	
	pass # Replace with function body.

func _on_timer_timeout() -> void:
	timeRemaining = 0.0
	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate() as Node2D
		explosion.global_position = global_position
		get_tree().current_scene.add_child(explosion)
	
	get_parent().spawnCrack(global_position)
	queue_free()


func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("crack"):
		slowAmount += area.get_meta("slowAmount")
		print(slowAmount)
	pass


func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.is_in_group("crack"):
		slowAmount -= area.get_meta("slowAmount")
	pass # Replace with function body.
