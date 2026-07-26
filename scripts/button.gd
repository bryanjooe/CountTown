extends Label

# Toggle this in the Inspector to choose between quitting or changing scenes
@export var is_exit_button: bool = false

# Export the path to the target scene (only needed if is_exit_button is false)
@export_file("*.tscn") var target_scene_path: String

# Colors for hover states
@export var normal_color: Color = Color.WHITE
@export var hover_color: Color = Color.YELLOW

func _ready() -> void:
	# Ensure mouse filter accepts inputs
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate = normal_color
	
	# Connect mouse hover signals automatically
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)

func _on_gui_input(event: InputEvent) -> void:
	# Detect left mouse button click
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_click_action()

func _on_mouse_entered() -> void:
	# Hover animation: Scale up slightly and change color
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate", hover_color, 0.15)

func _on_mouse_exited() -> void:
	# Un-hover animation: Return to original scale and color
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)
	tween.tween_property(self, "modulate", normal_color, 0.15)

func _click_action() -> void:
	# Click press animation: Shrink and pop back
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.08)
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.08)
	
	# Wait for animation to finish before performing the action
	await tween.finished
	
	if is_exit_button:
		# Close the game window/application
		get_tree().quit()
	elif target_scene_path != "":
		# Go to specified scene
		get_tree().change_scene_to_file(target_scene_path)
	else:
		print("Warning: Target scene path is not set in the Inspector!")
