extends Node2D

@export var target_terrain_set: Array[int] = [0,2]

@onready var ground_layer: TileMapLayer = get_parent().get_node("Tiles")
@onready var turret_layer: TileMapLayer = $TurretLayer
@onready var ghost_turret_layer: TileMapLayer = $TurretGhost

@export var turret_buttons: Array[Button] = []

@export var turret_source_id: int = 0

var selected_turret_scene_id: int = -1
var selected_turret_price: int = -1

var mouseplayable = false

func _ready() -> void:
	for button in turret_buttons:
		if button and button.has_meta("scene_id"):
			var scene_id: int = button.get_meta("scene_id")
			var scene_price: int = button.get_meta("price")
			button.pressed.connect(func(): select_turret(scene_id,scene_price))

func select_turret(scene_id: int,price:int) -> void:
	if selected_turret_scene_id == scene_id:
		deselect_turret()
	else:
		selected_turret_scene_id = scene_id
		selected_turret_price = price

func deselect_turret() -> void:
	selected_turret_scene_id = -1
	selected_turret_price = -1
	ghost_turret_layer.clear()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if selected_turret_scene_id != -1 and is_mouse_over_terrain_set(target_terrain_set) and selected_turret_price <= Global.money:
				# Call place_turret directly; money is now deducted inside place_turret() if valid
				place_turret()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			deselect_turret()

func _physics_process(delta: float) -> void:
	if selected_turret_scene_id != -1 and is_mouse_over_terrain_set(target_terrain_set):
		place_ghost()
	else:
		ghost_turret_layer.clear()

func is_mouse_over_terrain_set(terrain_set_id: Array[int]) -> bool:
	var global_mouse_pos = get_global_mouse_position()
	var tile_coords = ground_layer.local_to_map(ground_layer.to_local(global_mouse_pos))
	
	var tile_data: TileData = ground_layer.get_cell_tile_data(tile_coords)
	return tile_data != null and tile_data.terrain_set in terrain_set_id and mouseplayable

func place_turret() -> void:
	var global_mouse_pos = get_global_mouse_position()
	var tile_coords = ground_layer.local_to_map(ground_layer.to_local(global_mouse_pos))
	
	# Prevent placement if a turret already exists on this tile
	if turret_layer.get_cell_source_id(tile_coords) != -1:
		return

	# Deduct money only when placement is confirmed
	Global.money -= selected_turret_price

	turret_layer.set_cell(
		tile_coords,
		turret_source_id,
		Vector2i(0, 0),
		selected_turret_scene_id
	)
	
	deselect_turret()

func place_ghost() -> void:
	ghost_turret_layer.clear()
	
	var global_mouse_pos = get_global_mouse_position()
	var tile_coords = ground_layer.local_to_map(ground_layer.to_local(global_mouse_pos))
	
	if ghost_turret_layer.get_cell_source_id(tile_coords) != -1 or turret_layer.get_cell_source_id(tile_coords) != -1:
		return
	
	ghost_turret_layer.set_cell(
		tile_coords,
		turret_source_id,
		Vector2i(0, 0),
		selected_turret_scene_id
	)
	
	await get_tree().process_frame
	
	if ghost_turret_layer.get_child_count() > 0:
		var ghost_node = ghost_turret_layer.get_child(ghost_turret_layer.get_child_count() - 1)
		ghost_node.isactive = false

func _on_playable_mouse_entered() -> void:
	mouseplayable = true

func _on_playable_mouse_exited() -> void:
	mouseplayable = false
