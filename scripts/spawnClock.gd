extends Path2D

@export_category("Level Transition")
@export var next_level_scene: PackedScene 

@export_category("Spawn Sequence")
@export var available_scenes: Array[PackedScene] = []
@export var spawn_sequence: Array[SpawnStep] = []

var current_wave: int = 0
var remaining_waves: int = 0
var skip_requested: bool = false # Tracks if a skip was triggered

func _ready() -> void:
	spawn_loop()

func _physics_process(delta: float) -> void:
	if remaining_waves == 0 and get_child_count() == 0:
		_go_to_next_level()

func skipWave() -> void:
	skip_requested = true
	print("Skipping Wave: ", current_wave)

func spawn_loop() -> void:
	if spawn_sequence.is_empty() or available_scenes.is_empty():
		return
		
	remaining_waves = spawn_sequence.size()
	current_wave = 0

	for step in spawn_sequence:
		skip_requested = false
		
		current_wave += 1
		remaining_waves -= 1
		
		print("Starting Wave: ", current_wave, " | Waves Remaining: ", remaining_waves)
		
		if not step:
			continue
		
		if step.scene_index < 0 or step.scene_index >= available_scenes.size():
			continue
		
		var chosen_scene = available_scenes[step.scene_index]
		if not chosen_scene:
			continue
		
		for i in range(step.count):
			if skip_requested:
				break # Stop spawning remaining enemies in this wave
				
			_spawn_instance(chosen_scene)
			
			if i < step.count - 1:
				await _interruptible_wait(step.spawn_interval)
		
		if not skip_requested:
			await _interruptible_wait(step.delay_after)


func _interruptible_wait(seconds: float) -> void:
	if seconds <= 0.0 or skip_requested:
		return
		
	var timer = get_tree().create_timer(seconds)
	
	while timer.time_left > 0.0:
		if skip_requested:
			return
		await get_tree().process_frame


func _go_to_next_level() -> void:
	if next_level_scene:
		print("Transitioning to next level...")
		get_tree().change_scene_to_packed(next_level_scene)
	else:
		print("WARNING: All waves finished, but no Next Level Scene is assigned in the Inspector!")


func _spawn_instance(scene: PackedScene) -> void:
	var instance = scene.instantiate()
	add_child(instance)

	if instance is PathFollow2D:
		instance.progress = 0.0

func spawnCrack(point:Vector2):
	get_parent().spawnCrack(point)

func _on_clock_end_area_entered(area: Area2D) -> void:
	if area.is_in_group("clock"):
		area.get_parent().reachedEnd()
