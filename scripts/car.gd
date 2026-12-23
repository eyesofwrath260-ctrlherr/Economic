extends CharacterBody3D
var mode := "parked" # parked, traffic, player, police
var speed := 0.0
var hp := 100.0
var target: Node3D

func _physics_process(dt: float) -> void:
	match mode:
		"player":
			var gas := Input.get_axis("move_back", "move_forward")
			speed = move_toward(speed, gas * (45.0 if gas > 0 else 12.0), (16.0 if gas else 6.0) * dt)
			if Input.is_action_pressed("brake"):
				speed = move_toward(speed, 0, 40 * dt)
			rotation.y += Input.get_axis("move_right", "move_left") * clampf(speed / 10.0, -1, 1) * 1.7 * dt
		"police":
			var d := target.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 2.5 * dt)
			speed = move_toward(speed, 24.0 if d.length() > 6 else 0.0, 14 * dt)
		"traffic":
			speed = 10.0
			var ahead := test_move(global_transform.translated(Vector3.UP * 0.3), -basis.z * 4.0)
			if ahead:
				speed = 0.0
			if absf(position.z + 80) > 560:
				position.z = -80 - signf(position.z + 80) * 558
		_:
			speed = move_toward(speed, 0, 10 * dt)
	var v := -basis.z * speed
	velocity = Vector3(v.x, -1.0 if is_on_floor() else velocity.y - 20 * dt, v.z)
	move_and_slide()
	if is_on_wall():
		speed *= 0.9
