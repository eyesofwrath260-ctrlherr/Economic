extends RigidBody3D

var cruise_speed := 8.0
var route: Array[Vector3] = []
var route_index := 0

func _physics_process(delta: float) -> void:
	if route.is_empty():
		return
	var target: Vector3 = route[route_index]
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() < 8.0:
		route_index = (route_index + 1) % route.size()
		target = route[route_index]
		to_target = target - global_position
		to_target.y = 0.0
	if to_target.length() > 0.1:
		var direction := to_target.normalized()
		linear_velocity.x = move_toward(linear_velocity.x, direction.x * cruise_speed, 4.0 * delta)
		linear_velocity.z = move_toward(linear_velocity.z, direction.z * cruise_speed, 4.0 * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 2.0 * delta)
