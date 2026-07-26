extends Button

# Array of speeds to toggle through
@export var speed_options: Array[float] = [1.0, 1.5, 2.0]

var current_speed_index: int = 0

func _ready() -> void:
	# Connect the button's pressed signal to our toggle function
	pressed.connect(_on_speed_button_pressed)
	
	# Set initial speed and text
	_update_game_speed()

func _on_speed_button_pressed() -> void:
	# Move to the next speed option in the list
	current_speed_index = (current_speed_index + 1) % speed_options.size()
	_update_game_speed()

func _update_game_speed() -> void:
	var new_speed = speed_options[current_speed_index]
	
	# Set game engine speed scale
	Engine.time_scale = new_speed
	
	# Formats 1.0 as "1", 1.5 as "1.5", and 2.0 as "2"
	var formatted_speed = str(new_speed).trim_suffix(".0")
	
	# Set button text to "1x", "1.5x", or "2x"
	text = "%sx" % formatted_speed

func _on_pressed() -> void:
	pass # Replace with function body.
