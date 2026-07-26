extends Path2D

@export_category("Level Transition")
@export var next_level_scene: PackedScene 

@export_category("Spawn Sequence")
@export var available_scenes: Array[PackedScene] = []
@export var spawn_sequence: Array[SpawnStep] = []

@export_category("Wave Generator Settings")
@export var force_generate_waves: bool = false
@export var generated_wave_count: int = 12
## Toggle to allow infinite waves with scaling difficulty
@export var endless_mode: bool = false

@export_group("Level Scaling")
## Current level number (1 to 30)
@export_range(1, 30) var current_level_index: int = 1
@export var total_levels: int = 30

@export_group("Budget Controls")
## Budget for Level 1, Wave 1
@export var min_wave_budget: float = 2.0
## Maximum baseline budget on Level 30, Wave 12 (Increased for higher difficulty)
@export var max_wave_budget: float = 45.0
## Percentage budget increase per wave past wave 12 in Endless Mode
@export_range(0.05, 0.5) var endless_budget_growth: float = 0.12

@export_group("Pacing")
@export var min_interval: float = 0.3
@export var max_interval: float = 2.5

# Extended rest delays for beginning waves
@export var early_wave_break: float = 25.0
@export var late_wave_break: float = 6.0

# Difficulty cost: 0 = 1.0x, 3 = 2.5x
const DIFFICULTY_WEIGHTS: Array[float] = [1.0, 1.5, 2.0, 2.5]

enum WaveArchetype { SWARM, MIXED, ELITE, STANDARD }

var current_wave: int = 0
var remaining_waves: int = 0
var skip_requested: bool = false
var _endless_wave_counter: int = 0

func _ready() -> void:
	if spawn_sequence.is_empty() or force_generate_waves:
		print("Generating dynamic mixed waves for Level %d..." % current_level_index)
		var raw_wave_data = generate_wave_data()
		spawn_sequence = convert_data_to_spawn_steps(raw_wave_data)
	
	spawn_loop()

func _physics_process(delta: float) -> void:
	# Ignore level transition if Endless Mode is active
	if not endless_mode and remaining_waves == 0 and get_child_count() == 0:
		_go_to_next_level()

# ==========================================
# DYNAMIC WAVE GENERATION
# ==========================================

func generate_wave_data() -> Array:
	var generated_waves: Array = []
	var wave_target_count = generated_wave_count
	
	var linear_level_progress: float = float(current_level_index - 1) / float(max(1, total_levels - 1))
	# Less aggressive curve than before (1.4 instead of 1.8) so mid-game difficulty catches up faster
	var curved_level_progress: float = pow(linear_level_progress, 1.4)
	
	# Determine highest unlocked enemy type (Unlocks all enemies by halfway through the campaign)
	var max_allowed_turret: int = available_scenes.size() - 1
	if not endless_mode:
		if current_level_index <= 3:
			max_allowed_turret = 0
		elif current_level_index <= 5:
			max_allowed_turret = mini(1, available_scenes.size() - 1)
		else:
			# Progress reaches 1.0 around level 15-18, allowing max tier enemies earlier
			var unlock_progress = clampf(linear_level_progress * 2.0, 0.0, 1.0)
			max_allowed_turret = mini(int(unlock_progress * available_scenes.size()), available_scenes.size() - 1)

	for i in range(wave_target_count):
		_generate_single_wave(generated_waves, i, wave_target_count, curved_level_progress, max_allowed_turret)
				
	return generated_waves


func _generate_single_wave(out_waves: Array, wave_idx: int, total_wave_count: int, curved_level_prog: float, max_turret: int) -> void:
	var wave_progress: float = float(wave_idx) / float(max(1, total_wave_count - 1))
	var total_progress: float = clampf((curved_level_prog * 0.7) + (wave_progress * 0.3), 0.0, 1.0)
	
	# Calculate minimum enemy tier based on progress to phase out Level 0 enemies
	var min_turret: int = 0
	if total_progress > 0.4:
		min_turret = mini(max(0, max_turret - 2), max_turret)
	if total_progress > 0.75:
		min_turret = mini(max(0, max_turret - 1), max_turret)
	
	var wave_break_time: float = lerp(early_wave_break, late_wave_break, total_progress)
	wave_break_time = snappedf(wave_break_time * randf_range(0.9, 1.1), 0.5)
	
	var wave_budget: float = lerp(min_wave_budget, max_wave_budget, total_progress)
	
	if endless_mode and wave_idx >= generated_wave_count:
		var extra_waves = wave_idx - generated_wave_count + 1
		wave_budget = max_wave_budget * pow(1.0 + endless_budget_growth, extra_waves)
	
	var variance: float = 0.05 if (current_level_index <= 5 and not endless_mode) else 0.15
	wave_budget *= randf_range(1.0 - variance, 1.0 + variance)
	
	var archetype: WaveArchetype = _pick_archetype(total_progress)
	if current_level_index <= 3 and not endless_mode and archetype == WaveArchetype.ELITE:
		archetype = WaveArchetype.STANDARD
	
	_build_mixed_wave_steps(out_waves, archetype, wave_budget, total_progress, max_turret, min_turret, wave_break_time)


func _build_mixed_wave_steps(out_waves: Array, archetype: WaveArchetype, budget: float, progress: float, max_turret: int, min_turret: int, final_break: float) -> void:
	var speed_multiplier: float = 1.8 if (current_level_index <= 5 and not endless_mode) else 1.0
	
	match archetype:
		WaveArchetype.SWARM:
			# Swarms are slightly weaker units, but still respect the floor
			var cheap_turret: int = randi_range(min_turret, mini(min_turret + 1, max_turret))
			var cheap_weight: float = DIFFICULTY_WEIGHTS[cheap_turret]
			
			var swarm_count: int = max(2, int((budget * 0.8) / cheap_weight))
			out_waves.append([cheap_turret, swarm_count, randf_range(0.6, 1.2) * speed_multiplier, 1.0])
			
			var lead_turret: int = max_turret # Swarm anchor is always highest available
			var lead_weight: float = DIFFICULTY_WEIGHTS[lead_turret]
			var lead_count: int = max(1, int((budget * 0.2) / lead_weight))
			out_waves.append([lead_turret, lead_count, 1.2 * speed_multiplier, final_break])

		WaveArchetype.MIXED:
			# A is the heavy unit, B is the escort
			var turret_a: int = randi_range(max(min_turret, max_turret - 1), max_turret)
			var turret_b: int = randi_range(min_turret, max(min_turret, turret_a - 1))
			
			var count_a: int = max(1, int((budget * 0.5) / DIFFICULTY_WEIGHTS[turret_a]))
			var count_b: int = max(1, int((budget * 0.5) / DIFFICULTY_WEIGHTS[turret_b]))
			
			out_waves.append([turret_b, count_b, 1.0 * speed_multiplier, 1.5])
			out_waves.append([turret_a, count_a, 0.8 * speed_multiplier, final_break])

		WaveArchetype.ELITE:
			var elite_turret: int = max_turret
			var trash_turret: int = min_turret # Escorts scale up too
			
			var elite_count: int = max(1, int((budget * 0.7) / DIFFICULTY_WEIGHTS[elite_turret]))
			var trash_count: int = max(1, int((budget * 0.3) / DIFFICULTY_WEIGHTS[trash_turret]))
			
			out_waves.append([trash_turret, trash_count, 0.8 * speed_multiplier, 1.0])
			out_waves.append([elite_turret, elite_count, 2.0 * speed_multiplier, final_break])

		WaveArchetype.STANDARD:
			var primary_turret: int = randi_range(max(min_turret, max_turret - 1), max_turret)
			var count_p: int = max(1, int(budget / DIFFICULTY_WEIGHTS[primary_turret]))
			
			out_waves.append([primary_turret, count_p, 1.0 * speed_multiplier, final_break])


func _pick_archetype(progress: float) -> WaveArchetype:
	var roll = randf()
	if progress < 0.25:
		if roll < 0.35: return WaveArchetype.SWARM
		elif roll < 0.85: return WaveArchetype.STANDARD
		else: return WaveArchetype.MIXED
	else:
		if roll < 0.15: return WaveArchetype.SWARM
		elif roll < 0.55: return WaveArchetype.MIXED
		elif roll < 0.70: return WaveArchetype.STANDARD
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
	if available_scenes.is_empty():
		print("WARNING: Cannot start spawn_loop. available_scenes is empty.")
		return

	current_wave = 0
	_endless_wave_counter = 0

	while true:
		if endless_mode and spawn_sequence.size() < 3:
			_generate_and_append_endless_wave()

		if spawn_sequence.is_empty():
			break

		var step = spawn_sequence.pop_front()
		remaining_waves = spawn_sequence.size()
		skip_requested = false
		
		current_wave += 1
		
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


func _generate_and_append_endless_wave() -> void:
	_endless_wave_counter += 1
	var wave_data: Array = []
	var max_turret = available_scenes.size() - 1
	
	_generate_single_wave(
		wave_data, 
		generated_wave_count + _endless_wave_counter, 
		generated_wave_count, 
		1.0, 
		max_turret
	)
	
	var new_steps = convert_data_to_spawn_steps(wave_data)
	spawn_sequence.append_array(new_steps)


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
