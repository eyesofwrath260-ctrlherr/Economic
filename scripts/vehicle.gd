extends VehicleBody3D

var driver: CharacterBody3D

func set_driver(player: CharacterBody3D) -> void:
	driver = player
	if is_instance_valid(driver):
		driver.enter_vehicle(self)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(driver) or not driver.in_vehicle:
		brake = 0.0
		engine_force = 0.0
		return

	var throttle := Input.get_axis("move_back", "move_forward")
	engine_force = throttle * 900.0
	brake = 260.0 if Input.is_action_pressed("brake") else 0.0
	var steering_input := Input.get_axis("move_right", "move_left")
	steering = move_toward(steering, -steering_input * 0.42, 1.8 * delta)
