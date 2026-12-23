extends CharacterBody3D

@export var walk_speed: float = 1.15
var home_position: Vector3
var destination: Vector3
var pause_timer: float = 0.0
var rng := RandomNumberGenerator.new()
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var display_name: String = "Local resident"

func _ready() -> void:
	home_position = global_position
	rng.randomize()
	_pick_destination()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if pause_timer > 0.0:
		pause_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 4.0 * delta)
	else:
		var direction := destination - global_position
		direction.y = 0.0
		if direction.length() < 1.2:
			pause_timer = rng.randf_range(1.5, 4.0)
			_pick_destination()
		else:
			direction = direction.normalized()
			velocity.x = move_toward(velocity.x, direction.x * walk_speed, 3.0 * delta)
			velocity.z = move_toward(velocity.z, direction.z * walk_speed, 3.0 * delta)
			rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 4.0 * delta)
	move_and_slide()

func _pick_destination() -> void:
	destination = home_position + Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-8.0, 8.0))
