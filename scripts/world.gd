extends Node3D

const CITY_SEED: int = 74129
var player: CharacterBody3D
var player_car: RigidBody3D
var pedestrians: Array[Node3D] = []
var traffic: Array[Node3D] = []
var hud_prompt: Label
var hud_location: Label
var hud_speed: Label
var hud_money: Label
var hud_time: Label
var hud_dialogue: Label
var health_bar: ProgressBar
var minimap: MiniMap
var money: int = 1250
var game_clock: float = 8.0
var dialogue_timer: float = 0.0
var current_location: String = "DOWNTOWN ATLANTA"

func _ready() -> void:
	_build_environment()
	_build_terrain()
	_build_city()
	_build_player()
	_build_player_vehicle()
	_build_pedestrians()
	_build_traffic()
	_build_hud()

func _process(delta: float) -> void:
	if player == null:
		return
	game_clock = fposmod(game_clock + delta * 0.035, 24.0)
	if dialogue_timer > 0.0:
		dialogue_timer -= delta
	else:
		hud_dialogue.text = ""
	if player.in_vehicle:
		hud_prompt.text = "E  EXIT VEHICLE     W/S DRIVE     A/D STEER     SPACE BRAKE"
		hud_speed.text = "%03d  KM/H" % int(player_car.linear_velocity.length() * 3.6)
	else:
		var car_distance := player.global_position.distance_to(player_car.global_position)
		var nearest_ped := _nearest_pedestrian(3.0)
		if car_distance < 4.0:
			hud_prompt.text = "E  ENTER VEHICLE"
		elif nearest_ped != null:
			hud_prompt.text = "E  TALK  •  " + str(nearest_ped.get("display_name"))
		else:
			hud_prompt.text = "WASD MOVE     SHIFT SPRINT     SPACE JUMP     E INTERACT"
		hud_speed.text = ""
	if Input.is_action_just_pressed("interact") and not player.in_vehicle:
		var distance := player.global_position.distance_to(player_car.global_position)
		if distance < 4.0:
			player_car.call("set_driver", player)
		else:
			var npc := _nearest_pedestrian(3.0)
			if npc != null:
				var lines := ["Morning. Roads are busy today.", "You visiting Atlanta? Welcome.", "Watch the traffic around these blocks.", "The skyline looks good this time of day."]
				hud_dialogue.text = str(npc.get("display_name")) + ":  " + lines[randi_range(0, lines.size() - 1)]
				dialogue_timer = 4.5
			else:
				hud_dialogue.text = "There is nothing to interact with nearby."
				dialogue_timer = 2.0
	_update_location()
	hud_time.text = "%02d:%02d" % [int(game_clock), int(fposmod(game_clock * 60.0, 60.0))]
	minimap.queue_redraw()

func _nearest_pedestrian(max_distance: float) -> Node3D:
	var nearest: Node3D = null
	var best := max_distance
	for npc in pedestrians:
		if not is_instance_valid(npc):
			continue
		var d := player.global_position.distance_to(npc.global_position)
		if d < best:
			best = d
			nearest = npc
	return nearest

func _update_location() -> void:
	var p := player.global_position
	if p.length() < 34.0:
		current_location = "DOWNTOWN ATLANTA"
	elif p.x > 35.0:
		current_location = "EASTSIDE DISTRICT"
	elif p.x < -35.0:
		current_location = "WEST END"
	elif p.z < -35.0:
		current_location = "MIDTOWN"
	else:
		current_location = "ATLANTA METRO"
	hud_location.text = current_location + "  /  GEORGIA"

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.24, 0.39)
	sky_mat.sky_horizon_color = Color(0.66, 0.72, 0.76)
	sky_mat.ground_bottom_color = Color(0.10, 0.12, 0.11)
	sky_mat.ground_horizon_color = Color(0.42, 0.47, 0.43)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.ssr_enabled = true
	env.ssil_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0008
	env.volumetric_fog_sky_affect = 0.18
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 22, 0)
	fill.light_color = Color(0.63, 0.72, 0.86)
	fill.light_energy = 0.18
	fill.omni_range = 90.0
	add_child(fill)

func _build_terrain() -> void:
	var grass := _mat(Color(0.19, 0.25, 0.17), 1.0)
	_box("Georgia ground", Vector3(0, -1.0, 0), Vector3(620, 2.0, 620), grass, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = CITY_SEED + 8
	var hill_mat := _mat(Color(0.16, 0.22, 0.15), 1.0)
	for i in range(42):
		var x := rng.randf_range(-270.0, 270.0)
		var z := rng.randf_range(-270.0, 270.0)
		if absf(x) < 145.0 and absf(z) < 145.0:
			continue
		var hill := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(12.0, 26.0)
		mesh.height = mesh.radius * 0.7
		hill.mesh = mesh
		hill.position = Vector3(x, -3.0, z)
		hill.material_override = hill_mat
		add_child(hill)

func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CITY_SEED
	var asphalt := _mat(Color(0.055, 0.061, 0.066), 0.93)
	var sidewalk := _mat(Color(0.39, 0.39, 0.36), 0.96)
	var yellow := _mat(Color(0.88, 0.68, 0.22), 0.72)
	var white := _mat(Color(0.78, 0.79, 0.76), 0.8)
	var curb := _mat(Color(0.55, 0.55, 0.51), 0.9)
	# Arterial road grid, lane dividers, sidewalks and crosswalks.
	for x in [-90.0, -30.0, 30.0, 90.0]:
		_box("North south arterial", Vector3(x, -0.02, 0), Vector3(14, 0.16, 360), asphalt, true)
		_box("Sidewalk", Vector3(x - 9.2, 0.03, 0), Vector3(3.8, 0.24, 360), sidewalk, true)
		_box("Sidewalk", Vector3(x + 9.2, 0.03, 0), Vector3(3.8, 0.24, 360), sidewalk, true)
		_box("Double yellow centerline", Vector3(x, 0.075, 0), Vector3(0.12, 0.018, 360), yellow, false)
		for z in range(-160, 161, 18):
			_box("Lane dash", Vector3(x - 3.4, 0.078, z), Vector3(0.10, 0.018, 7), white, false)
			_box("Lane dash", Vector3(x + 3.4, 0.078, z), Vector3(0.10, 0.018, 7), white, false)
	for z in [-90.0, -30.0, 30.0, 90.0]:
		_box("Cross street", Vector3(0, -0.015, z), Vector3(360, 0.16, 12), asphalt, true)
		_box("Sidewalk", Vector3(0, 0.03, z - 8.4), Vector3(360, 0.24, 3.0), sidewalk, true)
		_box("Sidewalk", Vector3(0, 0.03, z + 8.4), Vector3(360, 0.24, 3.0), sidewalk, true)
		_box("Double yellow centerline", Vector3(0, 0.075, z), Vector3(360, 0.018, 0.12), yellow, false)
		for x in range(-160, 161, 18):
			_box("Lane dash", Vector3(x, 0.078, z - 3.0), Vector3(7, 0.018, 0.10), white, false)
			_box("Lane dash", Vector3(x, 0.078, z + 3.0), Vector3(7, 0.018, 0.10), white, false)
	# Block buildings: varied footprints, roof parapets, storefront glass and window grids.
	var palette := [Color(0.40,0.42,0.41), Color(0.55,0.49,0.40), Color(0.31,0.37,0.41), Color(0.66,0.63,0.56), Color(0.35,0.34,0.32)]
	var glass := _mat(Color(0.075,0.15,0.19), 0.16, 0.45)
	var trim := _mat(Color(0.20,0.21,0.20), 0.72, 0.18)
	for ix in range(-4, 5, 2):
		for iz in range(-4, 5, 2):
			if abs(ix) <= 1 and abs(iz) <= 1:
				continue
			var px := float(ix) * 30.0 + rng.randf_range(-3.0, 3.0)
			var pz := float(iz) * 30.0 + rng.randf_range(-3.0, 3.0)
			var h := rng.randf_range(9.0, 32.0) if rng.randf() > 0.3 else rng.randf_range(4.0, 7.0)
			var w := rng.randf_range(10.0, 16.0)
			var d := rng.randf_range(10.0, 16.0)
			var facade := _mat(palette[rng.randi_range(0, palette.size() - 1)], rng.randf_range(0.72, 0.95))
			_box("Building shell", Vector3(px, h * 0.5, pz), Vector3(w, h, d), facade, true)
			_box("Roof parapet", Vector3(px, h + 0.22, pz), Vector3(w + 0.25, 0.42, d + 0.25), trim, false)
			for floor_index in range(1, int(h / 3.0)):
				for col in range(2, 5):
					var wx := px - w * 0.5 + float(col) * w / 5.0
					_box("Facade window", Vector3(wx, floor_index * 2.85, pz - d * 0.501), Vector3(w * 0.13, 1.15, 0.045), glass, false)
			if h < 8.0:
				_box("Shopfront", Vector3(px, 1.65, pz - d * 0.502), Vector3(w * 0.76, 2.3, 0.055), glass, false)
	# Central skyline marker and recognizable Atlanta-style civic signage.
	_box("Civic tower", Vector3(0, 27, -18), Vector3(18, 54, 15), _mat(Color(0.43,0.48,0.49),0.28,0.25), true)
	for y in range(4, 53, 4):
		_box("Tower glass band", Vector3(0, y, -25.58), Vector3(15, 1.4, 0.05), glass, false)
	var sign := Label3D.new()
	sign.text = "ATLANTA"
	sign.font_size = 72
	sign.pixel_size = 0.012
	sign.position = Vector3(0, 55, -18)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)
	# Tree canopy, trunks, lamp posts and benches.
	var trunk_mat := _mat(Color(0.20,0.12,0.07), 1.0)
	var leaf_mat := _mat(Color(0.10,0.23,0.12), 0.98)
	for i in range(115):
		var tx := rng.randf_range(-155, 155)
		var tz := rng.randf_range(-155, 155)
		if absf(fposmod(tx + 30.0, 60.0) - 30.0) < 10.0 or absf(fposmod(tz + 30.0, 60.0) - 30.0) < 9.0:
			continue
		_box("Tree trunk", Vector3(tx, 1.3, tz), Vector3(0.42, 2.6, 0.42), trunk_mat, true)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = rng.randf_range(1.5, 2.5)
		crown_mesh.height = crown_mesh.radius * 1.8
		crown.mesh = crown_mesh
		crown.position = Vector3(tx, 3.4, tz)
		crown.material_override = leaf_mat
		add_child(crown)
	for x in [-100.0, -40.0, 20.0, 80.0]:
		for z in range(-140, 141, 42):
			_build_streetlight(Vector3(x + 8.8, 0.0, float(z)))

func _build_streetlight(pos: Vector3) -> void:
	var metal := _mat(Color(0.12,0.14,0.15), 0.38, 0.72)
	_box("Streetlight pole", pos + Vector3(0,3.2,0), Vector3(0.14,6.4,0.14), metal, true)
	_box("Streetlight arm", pos + Vector3(0.75,6.25,0), Vector3(1.5,0.12,0.12), metal, false)
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3(1.35,6.0,0)
	lamp.light_color = Color(1.0,0.82,0.58)
	lamp.light_energy = 0.0
	lamp.omni_range = 12.0
	add_child(lamp)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(4, 1.2, 5)
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.38
	capsule_shape.height = 1.75
	var collision := CollisionShape3D.new()
	collision.name = "PlayerCollision"
	collision.shape = capsule_shape
	player.add_child(collision)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.75
	body.mesh = capsule
	body.material_override = _mat(Color(0.12,0.22,0.34),0.76)
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0,0.94,0)
	head.material_override = _mat(Color(0.66,0.48,0.36),0.9)
	player.add_child(head)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = Vector3(0,1.45,0)
	player.add_child(pivot)
	var spring_arm := SpringArm3D.new()
	spring_arm.name = "SpringArm3D"
	spring_arm.spring_length = 5.8
	spring_arm.margin = 0.25
	spring_arm.rotation.y = 0.0
	pivot.add_child(spring_arm)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.rotation.y = 0.0
	camera.fov = 72.0
	camera.near = 0.08
	camera.far = 650.0
	spring_arm.add_child(camera)
	player.set_script(load("res://scripts/player.gd"))
	add_child(player)

func _build_player_vehicle() -> void:
	var car := VehicleBody3D.new()
	car.name = "Player Sedan"
	car.position = Vector3(7.2, 0.85, 5.0)
	car.mass = 1420.0
	car.linear_damp = 0.08
	car.angular_damp = 0.55
	car.continuous_cd = true
	car.can_sleep = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95, 0.72, 4.25)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.38
	car.add_child(collision)
	_box_child(car, "Body", Vector3(1.95,0.72,4.25), Vector3(0,0.38,0), _mat(Color(0.10,0.22,0.42),0.24,0.48))
	_box_child(car, "Cabin", Vector3(1.62,0.76,2.0), Vector3(0,1.04,-0.18), _mat(Color(0.035,0.075,0.09),0.12,0.5))
	_box_child(car, "Front windshield", Vector3(1.48,0.55,0.055), Vector3(0,1.09,-1.15), _mat(Color(0.12,0.22,0.27),0.12,0.35))
	_box_child(car, "Rear windshield", Vector3(1.45,0.48,0.055), Vector3(0,1.10,0.82), _mat(Color(0.10,0.17,0.21),0.14,0.3))
	for x in [-0.99, 0.99]:
		for z in [-1.38, 1.38]:
			var wheel := VehicleWheel3D.new()
			wheel.name = "Wheel_%s_%s" % [str(x), str(z)]
			wheel.position = Vector3(x, -0.25, z)
			wheel.wheel_radius = 0.38
			wheel.wheel_rest_length = 0.18
			wheel.suspension_stiffness = 28.0
			wheel.damping_compression = 4.4
			wheel.damping_relaxation = 5.2
			wheel.wheel_friction_slip = 3.2
			wheel.use_as_traction = true
			wheel.use_as_steering = z < 0.0
			car.add_child(wheel)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.top_radius = 0.38
			tire_mesh.bottom_radius = 0.38
			tire_mesh.height = 0.24
			tire.mesh = tire_mesh
			tire.rotation.z = PI * 0.5
			tire.position = Vector3(x, -0.25, z)
			tire.material_override = _mat(Color(0.018,0.019,0.021),0.94)
			car.add_child(tire)
	var mount := Node3D.new()
	mount.name = "CameraMount"
	mount.position = Vector3(0,1.0,0)
	car.add_child(mount)
	car.set_script(load("res://scripts/vehicle.gd"))
	add_child(car)
	player_car = car

func _create_car(car_name: String, pos: Vector3, paint: Color, is_player: bool) -> RigidBody3D:
	var car := RigidBody3D.new()
	car.name = car_name
	car.position = pos
	car.mass = 1420.0
	car.linear_damp = 0.08
	car.angular_damp = 1.7
	car.continuous_cd = true
	car.can_sleep = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95,0.72,4.25)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.48
	car.add_child(collision)
	var paint_mat := _mat(paint,0.24,0.48)
	_box_child(car,"Body",Vector3(1.95,0.72,4.25),Vector3(0,0.48,0),paint_mat)
	_box_child(car,"Cabin",Vector3(1.62,0.76,2.0),Vector3(0,1.12,-0.18),_mat(Color(0.035,0.075,0.09),0.12,0.5))
	_box_child(car,"Front windshield",Vector3(1.48,0.55,0.055),Vector3(0,1.17,-1.15),_mat(Color(0.12,0.22,0.27),0.12,0.35))
	_box_child(car,"Rear windshield",Vector3(1.45,0.48,0.055),Vector3(0,1.18,0.82),_mat(Color(0.10,0.17,0.21),0.14,0.3))
	for x in [-0.99,0.99]:
		for z in [-1.38,1.38]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x,0.10,z)
			wheel.material_override = _mat(Color(0.018,0.019,0.021),0.94)
			car.add_child(wheel)
	for x in [-0.62,0.62]:
		_box_child(car,"Headlamp",Vector3(0.38,0.16,0.045),Vector3(x,0.52,-2.14),_mat(Color(0.92,0.88,0.72),0.2))
		_box_child(car,"Tail lamp",Vector3(0.38,0.16,0.045),Vector3(x,0.52,2.14),_mat(Color(0.65,0.035,0.025),0.25))
	var mount := Node3D.new()
	mount.name = "CameraMount"
	mount.position = Vector3(0,1.0,0)
	car.add_child(mount)
	if is_player:
		car.set_script(load("res://scripts/vehicle.gd"))
	else:
		car.set_script(load("res://scripts/traffic_car.gd"))
		car.set("cruise_speed", randf_range(7.0,11.0))
		var traffic_route: Array[Vector3] = [Vector3(pos.x,0,pos.z-120), Vector3(pos.x,0,pos.z+120)]
		car.set("route", traffic_route)
	add_child(car)
	return car

func _box_child(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func _build_pedestrians() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CITY_SEED + 19
	var names := ["Jordan", "Alex", "Morgan", "Taylor", "Casey", "Riley", "Jamie", "Sam"]
	for i in range(14):
		var npc := CharacterBody3D.new()
		npc.name = "Pedestrian_%02d" % i
		npc.add_to_group("pedestrians")
		npc.position = Vector3(rng.randf_range(-20,20),1.0,rng.randf_range(-20,20))
		if npc.position.length() < 8.0:
			npc.position.x += 12.0
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.32
		capsule.height = 1.65
		var collision := CollisionShape3D.new()
		collision.shape = capsule
		npc.add_child(collision)
		var visual := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.32
		mesh.height = 1.65
		visual.mesh = mesh
		visual.material_override = _mat(Color.from_hsv(rng.randf(),0.42,0.72),0.85)
		npc.add_child(visual)
		npc.set_script(load("res://scripts/pedestrian.gd"))
		npc.set("display_name", names[i % names.size()])
		add_child(npc)
		pedestrians.append(npc)

func _build_traffic() -> void:
	for i in range(5):
		var x: float = [-90.0,-30.0,30.0,90.0,30.0][i]
		var z := -110.0 + float(i) * 43.0
		var paint: Color = [Color(0.48,0.12,0.08),Color(0.65,0.65,0.62),Color(0.08,0.10,0.12),Color(0.55,0.42,0.18),Color(0.12,0.34,0.22)][i]
		var car := _create_car("Traffic_%02d" % i, Vector3(x + 4.0,1.0,z), paint, false)
		traffic.append(car)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top_panel := _panel(root,Vector2(24,20),Vector2(440,72),Color(0.025,0.035,0.04,0.78))
	hud_location = _label(top_panel,"DOWNTOWN ATLANTA  /  GEORGIA",Vector2(18,10),20,Color(1,1,1))
	hud_time = _label(top_panel,"08:00",Vector2(18,39),15,Color(0.72,0.82,0.78))
	var wanted_panel := _panel(root,Vector2(1260,20),Vector2(300,62),Color(0.025,0.035,0.04,0.68))
	var wanted := _label(wanted_panel,"WANTED  ☆  ☆  ☆  ☆  ☆",Vector2(16,14),19,Color(0.95,0.83,0.48))
	var status_panel := _panel(root,Vector2(24,790),Vector2(430,82),Color(0.025,0.035,0.04,0.82))
	_label(status_panel,"HEALTH",Vector2(16,12),13,Color(0.78,0.84,0.82))
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(16,34)
	health_bar.size = Vector2(190,14)
	health_bar.max_value = 100
	health_bar.value = 100
	health_bar.show_percentage = false
	status_panel.add_child(health_bar)
	_label(status_panel,"ARMOR  75",Vector2(225,31),15,Color(0.62,0.78,0.92))
	hud_money = _label(status_panel,"$ 1,250",Vector2(225,52),17,Color(0.45,0.95,0.62))
	var prompt_panel := _panel(root,Vector2(430,805),Vector2(730,48),Color(0.025,0.035,0.04,0.74))
	hud_prompt = _label(prompt_panel,"WASD MOVE     SHIFT SPRINT     E INTERACT",Vector2(16,12),16,Color.WHITE)
	var dialogue_panel := _panel(root,Vector2(420,700),Vector2(760,64),Color(0.025,0.035,0.04,0.78))
	hud_dialogue = _label(dialogue_panel,"",Vector2(18,18),18,Color(1.0,0.92,0.72))
	var speed_panel := _panel(root,Vector2(1310,690),Vector2(250,72),Color(0.025,0.035,0.04,0.76))
	hud_speed = _label(speed_panel,"",Vector2(20,19),27,Color.WHITE)
	var map_panel := _panel(root,Vector2(1290,510),Vector2(270,165),Color(0.025,0.035,0.04,0.84))
	minimap = MiniMap.new()
	minimap.position = Vector2(8,8)
	minimap.size = Vector2(254,149)
	minimap.player_ref = player
	map_panel.add_child(minimap)
	_label(map_panel,"N",Vector2(238,5),11,Color(0.9,0.95,0.9))
	_label(root,"GEORGIA  •  OPEN WORLD",Vector2(24,105),13,Color(0.78,0.84,0.82))

func _panel(parent: Control, pos: Vector2, size: Vector2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.border_color = Color(0.7,0.8,0.78,0.18)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	return panel

func _label(parent: Control, value: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _box(label: String, pos: Vector3, size: Vector3, material: Material, solid: bool) -> Node3D:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	holder.add_child(visual)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		holder.add_child(collision)
	holder.position = pos
	holder.name = label
	add_child(holder)
	return holder

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

class MiniMap extends Control:
	var player_ref: Node3D
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.045,0.065,0.065,0.95),true)
		var center := size * 0.5
		for i in range(-5,6):
			var p := center.x + float(i) * 20.0
			draw_line(Vector2(p,0),Vector2(p,size.y),Color(0.20,0.25,0.24,0.65),1.0)
			var q := center.y + float(i) * 17.0
			draw_line(Vector2(0,q),Vector2(size.x,q),Color(0.20,0.25,0.24,0.65),1.0)
		for i in range(-2,3):
			var road_x := center.x + float(i) * 42.0
			draw_rect(Rect2(Vector2(road_x-4,0),Vector2(8,size.y)),Color(0.37,0.39,0.38),true)
			var road_y := center.y + float(i) * 38.0
			draw_rect(Rect2(Vector2(0,road_y-4),Vector2(size.x,8)),Color(0.37,0.39,0.38),true)
		if is_instance_valid(player_ref):
			var p := player_ref.global_position
			var marker := center + Vector2(p.x,p.z) * 0.34
			marker.x = clampf(marker.x,8.0,size.x-8.0)
			marker.y = clampf(marker.y,8.0,size.y-8.0)
			draw_circle(marker,5.5,Color(0.35,1.0,0.62))
			draw_arc(marker,9.0,0,TAU,24,Color(0.35,1.0,0.62,0.55),1.5)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.78,0.86,0.82,0.55),false,1.5)
	func _process(_delta: float) -> void:
		queue_redraw()
