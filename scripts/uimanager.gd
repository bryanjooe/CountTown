extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for turret in $TurretSelector/HBoxContainer.get_children():
		turret.get_node("Label").text = str(turret.get_meta("price"))+"$"
	pass

func _process(delta: float) -> void:
	$Feedback/Score.text = "$"+str(Global.money)
	pass

func updateWave(current,remaning):
	if remaning > 0:
		$Feedback/WaveCount.text = "Current Wave - " + str(current)
		$Feedback/RemainingWave.text =  "Remaining Wave - " + str(remaning)
	else:
		$Feedback/WaveCount.visible = false
		$Feedback/RemainingWave.visible = false
		$Feedback/FinalWave.visible = true
		$Feedback/SkipWave.visible = false
		



func _on_skip_wave_pressed() -> void:
	get_parent().skipWave()
	pass
