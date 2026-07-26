extends Node

var money : int = 150

func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func addMoney(amount: int):
	money += amount

func removeMoney(amount: int):
	money -= amount
