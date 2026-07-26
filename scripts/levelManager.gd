extends Node2D

@export var startingMoney = 120

func _ready() -> void:
	Global.money = startingMoney
	
	pass

func _process(delta: float) -> void:
	$UI.updateWave($Path2D.current_wave,$Path2D.remaining_waves)
	pass


func spawnCrack(point: Vector2):
	var tile_coords = $Crack.local_to_map($Crack.to_local(point))
	
	# 1. Check if a tile exists at this coordinate
	if $Crack.get_cell_source_id(tile_coords) != -1:
		
		# 2. Look for the instanced scene node at these tile coordinates
		for child in $Crack.get_children():
			var child_coords = $Crack.local_to_map(child.position)
			
			if child_coords == tile_coords:
				# Check if it has a destroy function and call it
				if child.has_method("destroy"):
					child.destroy()
				else:
					child.queue_free() # Fallback if no destroy method exists
				break
	
	# 3. Spawn/place the new cell
	$Crack.set_cell(
		tile_coords,
		0,
		Vector2i(0, 0),
		3
	)
