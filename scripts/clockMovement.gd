extends PathFollow2D

@export var speed = 25
@export var countDownTime = 10

@export var explosionscene:PackedScene

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	progress += speed*delta
	
	$AnimatedSprite2D.frame = $Timer.time_left+1

func addTime(time=0):
	resetTimer(clamp($Timer.time_left+time,0,countDownTime))

func resetTimer(time = null):
	if time:
		$Timer.wait_time = time
	else:
		$Timer.wait_time = countDownTime
	$Timer.start()

func reachedEnd():
	Global.addMoney($Timer.time_left)
	queue_free()
	pass

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("bullet"):
		addTime(body.damage)
		body.queue_free()
		


func _on_timer_timeout() -> void:
	var explosion = explosionscene.instantiate()
	explosion.global_position = global_position
	get_tree().root.add_child(explosion)
	queue_free()
	pass
