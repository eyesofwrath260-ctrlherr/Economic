extends CharacterBody3D
## Third-person controller with camera-relative movement and vehicle handoff.

@export var walk_speed := 5.4
@export var sprint_speed := 8.8
@export var acceleration := 22.0
@export var air_control := 5.0
@export var jump_velocity := 5.4
@export var mouse_sensitivity := 0.0021
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_yaw := 0.0
var camera_pitch := -0.16
var in_vehicle := false
var vehicle: Node3D
var health := 100.0
var armor := 50.0

@onready var pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not in_vehicle:
		camera_yaw -= event.relative.x * mouse_sensitivity
		camera_pitch = clamp(camera_pitch - event.relative.y * mouse_sensitivity, -0.78, 0.28)
		pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if in_vehicle:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := pivot.global_transform.basis
	var direction := basis.x * input_dir.x + basis.z * input_dir.y
	direction.y = 0
	direction = direction.normalized()
	var target_speed := sprint_speed if Input.is_action_pressed("run") else walk_speed
	var accel := acceleration if is_on_floor() else air_control
	velocity.x = move_toward(velocity.x, direction.x * target_speed, accel * delta)
	velocity.z = move_toward(velocity.z, direction.z * target_speed, accel * delta)
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 11.0 * delta)
	pivot.global_rotation = Vector3(camera_pitch, camera_yaw, 0)
	move_and_slide()

func enter_vehicle(car: Node3D) -> void:
	in_vehicle = true
	vehicle = car
	visible = false
	set_physics_process(false)
	camera.reparent(car.get_node("CameraMount"), false)
	camera.position = Vector3(0, 2.25, 7.2)
	camera.rotation = Vector3(-0.13, 0, 0)
	camera.current = true

func exit_vehicle(exit_position: Vector3) -> void:
	if not in_vehicle:
		return
	camera.reparent(spring_arm, false)
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	global_position = exit_position
	visible = true
	in_vehicle = false
	vehicle = null
	set_physics_process(true)
