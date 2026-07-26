extends Path2D

@export_category("Level Transition")
@export var next_level_scene: PackedScene 

@export_category("Spawn Sequence")
@export var available_scenes: Array[PackedScene] = []
@export var spawn_sequence: Array[SpawnStep] = []

@export_category("Wave Generator Settings")
@export var force_generate_waves: bool = false
@export var generated_wave_count: int = 12

@export_group("Level Scaling")
## Current level number (1 to 30)
@export_range(1, 30) var current_level_index: int = 1
@export var total_levels: int = 30

@export_group("Budget Controls")
## Budget for Level 1, Wave 1
@export var min_wave_budget: float = 3.0
## Maximum possible budget on Level 30, Final Wave
@export var max_wave_budget: float = 25.0

@export_group("Pacing")
@export var min_interval: float = 0.3
@export var max_interval: float = 2.5
@export var min_break: float = 4.0
@export var max_break: float = 20.0

# Difficulty cost: 0 = 1.0x, 3 = 2.5x
const DIFFICULTY_WEIGHTS: Array[float] = [1.0, 1.5, 2.0, 2.5]

enum WaveArchetype { SWARM, MIXED, ELITE, STANDARD }

var current_wave: int = 0
var remaining_waves: int = 0
var skip_requested: bool = false

func _ready() -> void:
	if spawn_sequence.is_empty() or force_generate_waves:
		print("Generating dynamic procedural waves for Level %d..." % current_level_index)
		var raw_wave_data = generate_wave_data()
		spawn_sequence = convert_data_to_spawn_steps(raw_wave_data)
	
	spawn_loop()

func _physics_process(delta: float) -> void:
	if remaining_waves == 0 and get_child_count() == 0:
		_go_to_next_level()

# ==========================================
# DYNAMIC WAVE GENERATION
# ==========================================

func generate_wave_data() -> Array:
	var generated_waves: Array = []
	var max_turret_type = max(0, available_scenes.size() - 1)
	
	# Overall level progression (0.0 at Level 1, 1.0 at Level 30)
	var level_progress: float = float(current_level_index - 1) / float(max(1, total_levels - 1))
	
	for i in range(generated_wave_count):
		# Progress within this specific level (0.0 to 1.0)
		var wave_progress: float = float(i) / float(max(1, generated_wave_count - 1))
		
		# Combined difficulty factor (mixes overall campaign level + wave progression)
		var total_progress: float = clampf((level_progress * 0.7) + (wave_progress * 0.3), 0.0, 1.0)
		
		# 1. Dynamic Budget Calculation
		var wave_budget: float = lerp(min_wave_budget, max_wave_budget, total_progress)
		# Add a ±20% budget variation so waves feel distinct in size
		wave_budget *= randf_range(0.8, 1.2)
		
		# 2. Pick Wave Archetype
		var archetype: WaveArchetype = _pick_archetype(total_progress)
		
		# 3. Build wave steps based on Archetype
		match archetype:
			WaveArchetype.SWARM:
				# High-density, cheap units (usually type 0 or 1)
				var turret: int = randi_range(0, mini(1, max_turret_type))
				var weight: float = DIFFICULTY_WEIGHTS[turret]
				var count: int = max(3, int(wave_budget / weight))
				var interval: float = randf_range(min_interval, 0.6)
				var delay: float = randf_range(6.0, 12.0)
				generated_waves.append([turret, count, interval, delay])
				
			WaveArchetype.MIXED:
				# Primary group + secondary escort step split budget
				var main_turret: int = randi_range(0, mini(int(total_progress * (max_turret_type + 1)), max_turret_type))
				var secondary_turret: int = randi_range(0, main_turret)
				
				var main_weight: float = DIFFICULTY_WEIGHTS[main_turret]
				var sec_weight: float = DIFFICULTY_WEIGHTS[secondary_turret]
				
				var main_count: int = max(1, int((wave_budget * 0.65) / main_weight))
				var sec_count: int = max(1, int((wave_budget * 0.35) / sec_weight))
				
				var main_interval: float = snappedf(randf_range(0.5, 1.2) * (main_weight / 1.2), 0.1)
				var sec_interval: float = snappedf(randf_range(0.4, 0.8), 0.1)
				
				# Main wave step with short pause before escort
				generated_waves.append([main_turret, main_count, main_interval, 1.5])
				# Escort wave step
				generated_waves.append([secondary_turret, sec_count, sec_interval, randf_range(min_break, max_break)])
				
			WaveArchetype.ELITE:
				# Single or pair of heavy units
				var max_unlocked = mini(int(total_progress * (max_turret_type + 1)) + 1, max_turret_type)
				var elite_turret: int = randi_range(max(0, max_unlocked - 1), max_unlocked)
				var weight: float = DIFFICULTY_WEIGHTS[elite_turret]
				
				var count: int = max(1, int(wave_budget / (weight * 1.5)))
				var interval: float = snappedf(randf_range(1.5, 2.5), 0.1)
				var delay: float = randf_range(8.0, 15.0)
				generated_waves.append([elite_turret, count, interval, delay])
				
			WaveArchetype.STANDARD:
				# Balanced spawn step
				var turret: int = randi_range(0, mini(int(total_progress * (max_turret_type + 1)), max_turret_type))
				var weight: float = DIFFICULTY_WEIGHTS[turret]
				var count: int = max(1, int(wave_budget / weight))
				
				var raw_interval: float = lerp(max_interval, min_interval, total_progress) * (weight / 1.2)
				var interval: float = snappedf(clampf(raw_interval, min_interval, max_interval), 0.1)
				var delay: float = snappedf(randf_range(min_break, max_break), 0.5)
				
				generated_waves.append([turret, count, interval, delay])
				
	return generated_waves


func _pick_archetype(progress: float) -> WaveArchetype:
	var roll = randf()
	if progress < 0.25:
		# Early levels: mostly Swarm and Standard, with occasional Mixed
		if roll < 0.4: return WaveArchetype.SWARM
		elif roll < 0.8: return WaveArchetype.STANDARD
		else: return WaveArchetype.MIXED
	else:
		# Mid-to-late levels: more Mixed and Elite encounters
		if roll < 0.25: return WaveArchetype.SWARM
		elif roll < 0.55: return WaveArchetype.MIXED
		elif roll < 0.80: return WaveArchetype.STANDARD
		else: return WaveArchetype.ELITE


func convert_data_to_spawn_steps(data_list: Array) -> Array[SpawnStep]:
	var result_array: Array[SpawnStep] = []
	
	for entry in data_list:
		if entry is Array and entry.size() >= 4:
			var step := SpawnStep.new()
			step.scene_index = entry[0]
			step.count = entry[1]
			step.spawn_interval = entry[2]
			step.delay_after = entry[3]
			
			result_array.append(step)
			
	return result_array

# ==========================================
# LOOP & GAMEPLAY LOGIC
# ==========================================

func skipWave() -> void:
	skip_requested = true
	print("Skipping Wave: ", current_wave)

func spawn_loop() -> void:
	if spawn_sequence.is_empty() or available_scenes.is_empty():
		print("WARNING: Cannot start spawn_loop. Sequence or available_scenes is empty.")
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
				break
				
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

func spawnCrack(point: Vector2):
	get_parent().spawnCrack(point)

func _on_clock_end_area_entered(area: Area2D) -> void:
	if area.is_in_group("clock"):
		area.get_parent().reachedEnd()
