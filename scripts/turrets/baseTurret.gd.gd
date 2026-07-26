class_name BaseTurret
extends Node2D

var target: Node2D = null
var isactive: bool = true

var is_hovered: bool = false
var is_hoveredUI: bool = false
var is_selected: bool = false

@export var turretName: String = "Turret"
@export var level: int = 0
@export var lvlDamage: Array[int] = [3, 6, 9]
@export var lvlRadius: Array[float] = [150.0, 200.0, 250.0]
@export var lvlCooldown: Array[float] = [2.0, 1.6, 1.2]
@export var lvlCost: Array[int] = [20, 30, 40]

@export var bulletscene: PackedScene
@export var turn_speed: float = 8.0

@export var upgrade_ui: Control
var ui_default_pos = Vector2(0, -142.0)

func _ready() -> void:
	if upgrade_ui:
		ui_default_pos = upgrade_ui.position
		upgrade_ui.visible = false
	$UpgradeUI.visible = false
	
	ensure_unique_shape()
	
	if not $UpgradeUI/Upgrade.pressed.is_connected(_on_upgrade_pressed):
		$UpgradeUI/Upgrade.pressed.connect(_on_upgrade_pressed)
		
	if not $UpgradeUI.is_connected("mouse_entered", _on_ui_mouse_entered):
		$UpgradeUI.mouse_entered.connect(_on_ui_mouse_entered)
	if not $UpgradeUI.is_connected("mouse_exited", _on_ui_mouse_exited):
		$UpgradeUI.mouse_exited.connect(_on_ui_mouse_exited)
		
	update_ui_text()
	update_radius()
	update_cooldown() # <--- Set initial timer wait time

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_hovered:
			# Clicked ON the turret: toggle UI menu
			is_selected = !is_selected
			update_visuals()
		elif is_selected and not is_hoveredUI:
			# Clicked AWAY from turret and UI: close UI menu
			is_selected = false
			update_visuals()

func ensure_unique_shape() -> void:
	var col_shape = $ShootRadius/CollisionShape2D
	if col_shape and col_shape.shape:
		col_shape.shape = col_shape.shape.duplicate()

func _process(delta: float) -> void:
	$Joint/Mantle.frame = level
	$Joint/MantleSelect.frame = level
	
	if not isactive:
		return
	
	var angle = wrapf($Joint.rotation_degrees, -180, 180)
	$Joint.scale.y = -1 if abs(angle) > 90 else 1
	
	target = select_target()
	
	if target:
		var target_angle = $Joint.global_position.angle_to_point(target.global_position)
		$Joint.global_rotation = lerp_angle($Joint.global_rotation, target_angle, turn_speed * delta)
		
		if $Cooldown.is_stopped():
			$Cooldown.start()

func shoot() -> void:
	if target:
		var bullet = bulletscene.instantiate()
		bullet.global_position = $Joint/Barrel.global_position
		get_tree().root.add_child(bullet)
		bullet.target = target
		bullet.damage = lvlDamage[level]
		$AnimationPlayer.play("recoil")
		$ShootSound.play()

func select_target() -> Node2D:
	return null

func update_radius() -> void:
	var col_shape = $ShootRadius/CollisionShape2D
	if col_shape and col_shape.shape:
		if not col_shape.shape.is_local_to_scene():
			col_shape.shape = col_shape.shape.duplicate()
			
		if col_shape.shape is CircleShape2D:
			col_shape.shape.radius = lvlRadius[level]

func update_cooldown() -> void:
	# Updates the Timer node's wait time based on current level
	if $Cooldown:
		$Cooldown.wait_time = lvlCooldown[level]

func update_ui_text() -> void:
	$UpgradeUI/VBoxContainer/Title.text = turretName + " Lv. " + str(level + 1)
	
	if level < lvlDamage.size() - 1:
		$UpgradeUI/VBoxContainer/Damage.text = "Damage: " + str(lvlDamage[level]) + " -> " + str(lvlDamage[level + 1])
		$UpgradeUI/VBoxContainer/Radius.text = "Radius: " + str(lvlRadius[level]) + " -> " + str(lvlRadius[level + 1])
		
		# Added Cooldown display to UI (if you have a Cooldown label node)
		if $UpgradeUI/VBoxContainer.has_node("Cooldown"):
			$UpgradeUI/VBoxContainer/Cooldown.text = "Attack Speed: " + str(lvlCooldown[level]) + "s -> " + str(lvlCooldown[level + 1]) + "s"
			
		$UpgradeUI/Upgrade.text = "Upgrade: " + str(lvlCost[level]) + "$"
		$UpgradeUI/Upgrade.disabled = false
	else:
		$UpgradeUI/VBoxContainer/Damage.text = "Damage: " + str(lvlDamage[level])
		$UpgradeUI/VBoxContainer/Radius.text = "Radius: " + str(lvlRadius[level])
		
		if $UpgradeUI/VBoxContainer.has_node("Cooldown"):
			$UpgradeUI/VBoxContainer/Cooldown.text = "Attack Speed: " + str(lvlCooldown[level]) + "s"
			
		$UpgradeUI/Upgrade.text = "MAX LEVEL"
		$UpgradeUI/Upgrade.disabled = true

func _on_upgrade_pressed() -> void:
	if Global.money >= lvlCost[level]:
		Global.removeMoney(lvlCost[level])
		if level < lvlDamage.size() - 1:
			level += 1
			update_radius()
			update_cooldown() # <--- Update the timer on level up
			update_ui_text()
			queue_redraw()

func _on_cooldown_timeout() -> void:
	shoot()

func clamp_ui_to_screen() -> void:
	await get_tree().process_frame
	if not $UpgradeUI.visible:
		return
		
	$UpgradeUI.position = ui_default_pos
	
	var viewport_rect = get_viewport().get_visible_rect()
	var ui_rect = $UpgradeUI.get_global_rect()
	var current_pos = $UpgradeUI.global_position
	
	if ui_rect.end.x > viewport_rect.size.x:
		current_pos.x -= (ui_rect.end.x - viewport_rect.size.x)
	if ui_rect.position.x < viewport_rect.position.x:
		current_pos.x += (viewport_rect.position.x - ui_rect.position.x)
	if ui_rect.end.y > viewport_rect.size.y:
		current_pos.y -= (ui_rect.end.y - viewport_rect.size.y)
	if ui_rect.position.y < viewport_rect.position.y:
		current_pos.y += (viewport_rect.position.y - ui_rect.position.y)
		
	$UpgradeUI.global_position = current_pos

func _draw() -> void:
	if is_hovered or is_hoveredUI or is_selected:
		var radius = lvlRadius[level]
		draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(1, 1, 1, 0.6), 2.0)
		draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, 0.08))

func update_visuals() -> void:
	var show_highlight = is_hovered or is_hoveredUI or is_selected
	
	$Base.visible = not show_highlight
	$BaseSelect.visible = show_highlight
	$Joint/Mantle.visible = not show_highlight
	$Joint/MantleSelect.visible = show_highlight
	
	$UpgradeUI.visible = is_selected
	
	if is_selected:
		clamp_ui_to_screen()
		
	queue_redraw()

func _on_turret_area_mouse_entered() -> void:
	is_hovered = true
	update_visuals()

func _on_turret_area_mouse_exited() -> void:
	is_hovered = false
	_check_mouse_exit_buffer()

func _on_ui_mouse_entered() -> void:
	is_hoveredUI = true
	update_visuals()

func _on_ui_mouse_exited() -> void:
	is_hoveredUI = false
	_check_mouse_exit_buffer()

func _check_mouse_exit_buffer() -> void:
	get_tree().create_timer(0.05).timeout.connect(func():
		if not is_hovered and not is_hoveredUI:
			is_selected = false
			update_visuals()
	)
	
