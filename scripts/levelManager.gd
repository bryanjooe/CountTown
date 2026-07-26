extends Node2D

@export var startingMoney = 120

func _ready() -> void:
	Global.money = startingMoney
	pass

func _process(delta: float) -> void:
	$UI.updateWave($Path2D.current_wave,$Path2D.remaining_waves)
	pass


func spawnCrack(point:Vector2):
	var tile_coords = $Crack.local_to_map($Crack.to_local(point))
	
	if $Crack.get_cell_source_id(tile_coords) != -1:
		return
	
	$Crack.set_cell(
		tile_coords,
		0,
		Vector2i(0, 0),
		3
	)
