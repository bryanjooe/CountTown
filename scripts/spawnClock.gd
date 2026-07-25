extends Path2D

@export var available_scenes: Array[PackedScene] = []

@export_category("Spawn Sequence")
@export var spawn_sequence: Array[SpawnStep] = []

func _ready() -> void:
	spawn_loop()
	pass

func spawn_loop() -> void:
	if spawn_sequence.is_empty() or available_scenes.is_empty():
		return

	while true:
		for step in spawn_sequence:
			if not step:
				continue
			
			# Validate that the scene index exists in our master list
			if step.scene_index < 0 or step.scene_index >= available_scenes.size():
				continue
			
			var chosen_scene = available_scenes[step.scene_index]
			if not chosen_scene:
				continue
			
			# Spawn the configured count with the inner interval
			for i in range(step.count):
				_spawn_instance(chosen_scene)
				
				# Wait for the next item in the burst (skip wait on the very last one)
				if i < step.count - 1:
					await get_tree().create_timer(step.spawn_interval).timeout
			
			# Wait for the delay after the entire step is done before moving to the next sequence step
			await get_tree().create_timer(step.delay_after).timeout

func _spawn_instance(scene: PackedScene) -> void:
	var instance = scene.instantiate()
	add_child(instance)

	if instance is PathFollow2D:
		instance.progress = 0.0

func _on_clock_end_area_entered(area: Area2D) -> void:
	if area.is_in_group("clock"):
		area.get_parent().reachedEnd()
