extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for turret in $TurretSelector/HBoxContainer.get_children():
		turret.get_node("Label").text = str(turret.get_meta("price"))+"$"
	pass

func _process(delta: float) -> void:
	$Feedback/Score.text = "$"+str(Global.money)
	pass
