extends "res://scripts/world.gd"
# Open-world layer: landmarks, drivable cars, police, shooting, missions.
const Car := preload("res://scripts/car.gd")
# name: [lat, lon]. Origin 33.765,-84.388; 1 game m = 4 real m, snapped to block centres.
const GEO := {"Georgia State Capitol":[33.7490,-84.3880],"Mercedes-Benz Stadium":[33.7554,-84.4008],"Centennial Olympic Park":[33.7605,-84.3934],"Georgia Aquarium":[33.7634,-84.3951],"SkyView Ferris Wheel":[33.7576,-84.3928],"Westin Peachtree Plaza":[33.7595,-84.3880],"Bank of America Plaza":[33.7707,-84.3862],"Fox Theatre":[33.7725,-84.3857],"One Atlantic Center":[33.7866,-84.3873],"Ebenezer Baptist Church":[33.7553,-84.3733],"Piedmont Park":[33.7851,-84.3738]}
var spots := {}
var cars: Array = []
var cops: Array = []
var car: Car
var stars := 0
var cool := 0.0
var cash := 500
var hp := 100.0
var armor := 50.0
var job := 0
var msg := "Follow the gold beacon. Click to shoot, E to talk or take a car."
var msg_t := 8.0
var beacon: Node3D
var wheel: Node3D
var info: Label
var note: Label
var food_items: Array[Node3D] = []

func _ready() -> void:
	for n in GEO:
		var e: float = (GEO[n][1] + 84.388) * 92500 * 0.25
		var s: float = (33.765 - GEO[n][0]) * 111000 * 0.25
		spots[n] = Vector3(floorf(e / 80) * 80 + 40, 0, floorf(s / 80) * 80 + 40)
	spots["Stone Mountain"] = Vector3(880, 0, -180) # true bearing, distance compressed
	spots["Hartsfield-Jackson Airport"] = Vector3(-220, 0, 820)
	_build_environment()
	_box("Ground", Vector3(0,-1,0), Vector3(2600,2,2600), _mat(Color(0.2,0.3,0.16),1), true)
	_city()
	_landmarks()
	_build_food_props()
	_build_player()
	_dress()
	_build_pedestrians()
	for i in 24:
		var x := -320.0 + 80 * (i % 9)
		var dir := 1 if i % 2 else -1
		var c := _car(Vector3(x - 3.5 * dir, 0.2, -600 + i * 43), Color.from_hsv(i * 0.13, 0.6, 0.6), "traffic")
		c.rotation.y = PI if dir > 0 else 0.0
	_car(Vector3(7, 0.2, 8), Color(0.9,0.4,0.05), "parked")
	beacon = _shape(_cyl(3, 3, 40), Vector3.ZERO, _glow(Color(1,0.8,0.1,0.35)), false)
	_next_job()
	_hud()

func _cyl(top: float, bot: float, h: float, seg := 24) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bot
	m.height = h
	m.radial_segments = seg
	return m

func _ball(r: float, h: float, half := false) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.is_hemisphere = half
	return m

func _shape(mesh: Mesh, pos: Vector3, mat: Material, solid := true, parent: Node = self) -> Node3D:
	var n: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var v := MeshInstance3D.new()
	v.mesh = mesh
	v.material_override = mat
	n.add_child(v)
	if solid:
		var c := CollisionShape3D.new()
		c.shape = mesh.create_trimesh_shape()
		n.add_child(c)
	n.position = pos
	parent.add_child(n)
	return n

func _glow(c: Color) -> StandardMaterial3D:
	var m := _mat(c, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = c
	return m

func _city() -> void:
	var road := _mat(Color(0.07,0.07,0.08), 0.9)
	var line := _mat(Color(0.9,0.7,0.2), 0.8)
	var glass := _mat(Color(0.1,0.18,0.25), 0.15, 0.6)
	for x in range(-400, 401, 80):
		_box("Road", Vector3(x,0.01,-80), Vector3(14,0.04,1120), road, false)
		_box("Line", Vector3(x,0.04,-80), Vector3(0.2,0.02,1120), line, false)
	for z in range(-640, 481, 80):
		_box("Road", Vector3(0,0.02,z), Vector3(800,0.04,14), road, false)
	_box("Highway east", Vector3(640,0.03,-160), Vector3(480,0.04,16), road, false)
	_box("Highway south", Vector3(-240,0.03,640), Vector3(16,0.04,320), road, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = CITY_SEED
	var used := spots.values()
	for x in range(-360, 361, 80):
		for z in range(-600, 441, 80):
			if Vector3(x,0,z) in used:
				continue
			for side in [-16, 16]:
				var tall := Vector2(x, z + 100).length() < 260
				var h := rng.randf_range(20, 60) if tall else rng.randf_range(6, 18)
				var p := Vector3(x + side, h / 2, z + rng.randf_range(-10, 10))
				_box("Building", p, Vector3(22,h,30), _mat(Color.from_hsv(rng.randf_range(0.03,0.6),0.18,rng.randf_range(0.35,0.7)),0.8), true)
				for y in range(3, int(h) - 1, 4):
					_box("Windows", Vector3(p.x,y,p.z), Vector3(22.2,1.6,30.2), glass, false)

func _landmarks() -> void:
	var stone := _mat(Color(0.82,0.79,0.7), 0.8)
	var gold := _mat(Color(1,0.72,0.2), 0.25, 1)
	var glass := _mat(Color(0.3,0.45,0.55), 0.1, 0.7)
	var granite := _mat(Color(0.55,0.27,0.22), 0.5, 0.2)
	var brick := _mat(Color(0.5,0.2,0.13), 0.9)
	var steel := _mat(Color(0.75,0.78,0.8), 0.3, 0.8)
	var blue := _mat(Color(0.1,0.35,0.65), 0.3, 0.4)
	var green := _mat(Color(0.12,0.32,0.13), 1)
	for n in spots:
		var p: Vector3 = spots[n]
		var top := 30.0
		match n:
			"Georgia State Capitol":
				_box(n, p+Vector3(0,7,0), Vector3(56,14,30), stone, true)
				for i in 8:
					_shape(_cyl(0.8,0.8,11), p+Vector3(-14+i*4,5.5,-17), stone)
				_shape(_cyl(8,8,7), p+Vector3(0,17.5,0), stone)
				_shape(_ball(8,8,true), p+Vector3(0,21,0), gold)
				_shape(_cyl(0.3,2,6), p+Vector3(0,31,0), gold, false)
				top = 38
			"Mercedes-Benz Stadium":
				_shape(_cyl(32,28,18,8), p+Vector3(0,9,0), steel)
				for i in 8:
					var a := i * TAU / 8
					var petal := _shape(_cyl(1,13,24,3), p+Vector3(sin(a)*16,21,cos(a)*16), glass, false)
					petal.rotation = Vector3(-1.35, a, 0)
			"Centennial Olympic Park":
				_box(n, p+Vector3(0,0.1,0), Vector3(62,0.1,62), green, false)
				_shape(_cyl(12,12,0.4), p+Vector3(0,0.3,0), blue, false)
				for i in 8:
					var a := i * TAU / 8
					_shape(_cyl(0.3,0.7,16), p+Vector3(sin(a)*22,8,cos(a)*22), stone)
					_shape(_ball(1,2), p+Vector3(sin(a)*22,16.5,cos(a)*22), gold, false)
			"Georgia Aquarium":
				_box(n, p+Vector3(0,6,6), Vector3(58,12,34), blue, true)
				var bow := PrismMesh.new()
				bow.size = Vector3(30,22,14)
				_shape(bow, p+Vector3(0,11,-16), glass)
			"SkyView Ferris Wheel":
				wheel = Node3D.new()
				wheel.position = p+Vector3(0,17,0)
				add_child(wheel)
				var ring := TorusMesh.new()
				ring.inner_radius = 14
				ring.outer_radius = 15
				_shape(ring, Vector3.ZERO, steel, false, wheel).rotation.x = PI/2
				for i in 12:
					var a := i * TAU / 12
					_shape(_cyl(0.15,0.15,29), Vector3.ZERO, steel, false, wheel).rotation.z = a
					_shape(_ball(1.3,2.6), Vector3(cos(a),sin(a),0)*15, blue, false, wheel)
				for s in [-6,6]:
					_box(n, p+Vector3(s,8.5,2), Vector3(1,18,1), steel, true)
				top = 36
			"Westin Peachtree Plaza":
				_shape(_cyl(9,9,62), p+Vector3(0,31,0), glass)
				_shape(_cyl(11,11,4), p+Vector3(0,59,0), steel, false)
				top = 68
			"Bank of America Plaza":
				_box(n, p+Vector3(0,32,0), Vector3(20,64,20), granite, true)
				_shape(_cyl(0.3,13,14,4), p+Vector3(0,71,0), gold, false).rotation.y = PI/4
				_shape(_cyl(0.1,0.5,8), p+Vector3(0,81,0), gold, false)
				top = 88
			"One Atlantic Center":
				_box(n, p+Vector3(0,25,0), Vector3(22,50,22), stone, true)
				_shape(_cyl(0.2,15,16,4), p+Vector3(0,58,0), _mat(Color(0.5,0.3,0.2),0.4,0.7), false).rotation.y = PI/4
				top = 70
			"Fox Theatre":
				_box(n, p+Vector3(0,8,0), Vector3(44,16,30), _mat(Color(0.75,0.6,0.4),0.9), true)
				for s in [-14,14]:
					_shape(_ball(6,7,true), p+Vector3(s,16,0), green)
				_box(n, p+Vector3(0,6,-18), Vector3(16,2,6), _glow(Color(0.9,0.15,0.1)), false)
			"Ebenezer Baptist Church":
				_box(n, p+Vector3(0,6,0), Vector3(22,12,32), brick, true)
				_box(n, p+Vector3(-9,11,-13), Vector3(8,22,8), brick, true)
				_shape(_cyl(0.1,6,7,4), p+Vector3(-9,25.5,-13), stone, false)
			"Piedmont Park":
				_box(n, p+Vector3(0,0.1,0), Vector3(64,0.1,64), green, false)
				_shape(_cyl(15,15,0.2), p+Vector3(8,0.2,6), blue, false)
				for i in 14:
					var q := p + Vector3(sin(i*0.45)*27,0,cos(i*0.45)*27)
					_shape(_cyl(0.4,0.5,4), q+Vector3(0,2,0), brick)
					_shape(_ball(3,5), q+Vector3(0,5.5,0), green, false)
			"Stone Mountain":
				_shape(_ball(130,75,true), p, _mat(Color(0.55,0.54,0.51),0.95))
				top = 85
			_:
				for s in [-40,40]:
					_box("Runway", p+Vector3(0,0.05,s), Vector3(360,0.06,30), _mat(Color(0.1,0.1,0.11),0.9), false)
				_box("Terminal", p+Vector3(0,7,-95), Vector3(140,14,30), glass, true)
				_shape(_cyl(3,4,40), p+Vector3(95,20,-95), stone)
				_shape(_cyl(7,5,6), p+Vector3(95,43,-95), glass)
				top = 50
		var t := Label3D.new()
		t.text = n
		t.font_size = 96
		t.pixel_size = 0.03
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.position = p + Vector3(0, top, 0)
		add_child(t)


func _food_material(color: Color, roughness := 0.82) -> StandardMaterial3D:
	return _mat(color, roughness)

func _food_piece(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.material_override = material
	parent.add_child(item)
	return item

func _make_burger(pos: Vector3, label_text: String) -> Node3D:
	var root := Node3D.new()
	root.name = label_text.replace(" ", "_")
	root.position = pos
	add_child(root)

	var bun := _food_material(Color(0.78, 0.43, 0.16))
	var cheese := _food_material(Color(1.0, 0.72, 0.12))
	var lettuce := _food_material(Color(0.18, 0.48, 0.12))
	var tomato := _food_material(Color(0.72, 0.08, 0.045))
	var patty := _food_material(Color(0.16, 0.075, 0.045))
	var bottom := CylinderMesh.new()
	bottom.top_radius = 0.43
	bottom.bottom_radius = 0.40
	bottom.height = 0.16
	bottom.radial_segments = 20
	_food_piece(root, bottom, Vector3(0, 0.10, 0), bun)
	var meat := CylinderMesh.new()
	meat.top_radius = 0.39
	meat.bottom_radius = 0.39
	meat.height = 0.17
	meat.radial_segments = 20
	_food_piece(root, meat, Vector3(0, 0.26, 0), patty)
	var cheese_mesh := BoxMesh.new()
	cheese_mesh.size = Vector3(0.82, 0.055, 0.82)
	_food_piece(root, cheese_mesh, Vector3(0, 0.37, 0), cheese)
	var tomato_mesh := CylinderMesh.new()
	tomato_mesh.top_radius = 0.35
	tomato_mesh.bottom_radius = 0.35
	tomato_mesh.height = 0.075
	_food_piece(root, tomato_mesh, Vector3(0, 0.43, 0), tomato)
	var greens := SphereMesh.new()
	greens.radius = 0.39
	greens.height = 0.12
	_food_piece(root, greens, Vector3(0, 0.50, 0), lettuce)
	var top := SphereMesh.new()
	top.radius = 0.43
	top.height = 0.34
	_food_piece(root, top, Vector3(0, 0.66, 0), bun)
	var label := Label3D.new()
	label.text = label_text + "\n[E] PICK UP"
	label.font_size = 30
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.35, 0)
	root.add_child(label)
	food_items.append(root)
	return root

func _make_fries(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Fries"
	root.position = pos
	add_child(root)
	var red := _food_material(Color(0.78, 0.08, 0.06))
	var potato := _food_material(Color(1.0, 0.72, 0.24))
	var cup := BoxMesh.new()
	cup.size = Vector3(0.55, 0.48, 0.34)
	_food_piece(root, cup, Vector3(0, 0.24, 0), red)
	for i in range(7):
		var fry := BoxMesh.new()
		fry.size = Vector3(0.075, 0.52 + randf_range(-0.08, 0.08), 0.075)
		_food_piece(root, fry, Vector3(-0.20 + float(i % 4) * 0.13, 0.53, -0.08 + float(i / 4) * 0.12), potato)
	var label := Label3D.new()
	label.text = "FRIES\n[E] PICK UP"
	label.font_size = 26
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.0
	root.add_child(label)
	food_items.append(root)
	return root

func _make_soda(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Soda"
	root.position = pos
	add_child(root)
	var drink := CylinderMesh.new()
	drink.top_radius = 0.20
	drink.bottom_radius = 0.16
	drink.height = 0.62
	_food_piece(root, drink, Vector3(0, 0.31, 0), _food_material(Color(0.12, 0.42, 0.78), 0.25))
	var lid := CylinderMesh.new()
	lid.top_radius = 0.21
	lid.bottom_radius = 0.21
	lid.height = 0.045
	_food_piece(root, lid, Vector3(0, 0.64, 0), _food_material(Color(0.88, 0.9, 0.88), 0.25))
	var straw := CylinderMesh.new()
	straw.top_radius = 0.025
	straw.bottom_radius = 0.025
	straw.height = 0.28
	_food_piece(root, straw, Vector3(0.04, 0.79, 0), _food_material(Color(0.95, 0.22, 0.12)))
	var label := Label3D.new()
	label.text = "SODA\n[E] PICK UP"
	label.font_size = 26
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.15
	root.add_child(label)
	food_items.append(root)
	return root

func _build_food_props() -> void:
	# Original, primitive-based food meshes: no paid packs or external asset dependencies.
	_make_burger(Vector3(12, 0.08, 8), "Burger")
	_make_fries(Vector3(16, 0.08, 8))
	_make_soda(Vector3(19, 0.08, 8))
	_make_burger(Vector3(112, 0.08, -72), "Diner Burger")
	_make_fries(Vector3(-112, 0.08, 72))

func _nearest_food(max_distance: float) -> Node3D:
	var nearest: Node3D = null
	var best := max_distance
	for item in food_items:
		if not is_instance_valid(item):
			continue
		var distance := player.global_position.distance_to(item.global_position)
		if distance < best:
			best = distance
			nearest = item
	return nearest

func _collect_food(item: Node3D) -> void:
	var item_name := String(item.name).to_lower()
	if item_name.contains("burger"):
		hp = minf(hp + 25.0, 100.0)
		_say("Burger picked up. Health restored.")
	elif item_name.contains("fries"):
		hp = minf(hp + 10.0, 100.0)
		_say("Fries picked up.")
	else:
		armor = minf(armor + 10.0, 50.0)
		_say("Soda picked up. A little boost.")
	food_items.erase(item)
	item.queue_free()

func _dress() -> void:
	# Replace the capsule with the character: blonde, orange tee, baggy jeans, sneakers, chain.
	for c in player.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var skin := _mat(Color(0.8,0.6,0.46),0.8)
	var tee := _mat(Color(0.95,0.42,0.05),0.9)
	var jeans := _mat(Color(0.08,0.1,0.18),0.95)
	for s in [-1, 1]:
		_box_child(player,"Leg",Vector3(0.28,0.8,0.3),Vector3(s*0.17,-0.35,0),jeans)
		_box_child(player,"Shoe",Vector3(0.28,0.15,0.45),Vector3(s*0.17,-0.8,-0.06),tee)
		_box_child(player,"Sole",Vector3(0.29,0.05,0.46),Vector3(s*0.17,-0.86,-0.06),_mat(Color.WHITE,0.7))
		_box_child(player,"Arm",Vector3(0.14,0.65,0.18),Vector3(s*0.4,0.25,0),skin)
	_box_child(player,"Tee",Vector3(0.66,0.68,0.34),Vector3(0,0.38,0),tee)
	_box_child(player,"Chain",Vector3(0.24,0.04,0.02),Vector3(0,0.58,-0.18),_mat(Color(0.8,0.8,0.85),0.2,1))
	_shape(_ball(0.19,0.38), Vector3(0,0.93,0), skin, false, player)
	_shape(_ball(0.22,0.24,true), Vector3(0,0.99,0.02), _mat(Color(0.95,0.78,0.35),0.7), false, player)

func _car(pos: Vector3, paint: Color, mode: String) -> Car:
	var c := Car.new()
	c.mode = mode
	c.position = pos
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2,1.2,4.4)
	col.shape = b
	col.position.y = 0.6
	c.add_child(col)
	var m := _mat(paint,0.2,0.6)
	_box_child(c,"Body",Vector3(2,0.6,4.4),Vector3(0,0.7,0),m)
	_box_child(c,"Glass",Vector3(1.75,0.55,2.2),Vector3(0,1.27,0.2),_mat(Color(0.05,0.09,0.12),0.05,0.7))
	_box_child(c,"Roof",Vector3(1.7,0.1,1.6),Vector3(0,1.6,0.3),m)
	for x in [-1,1]:
		_box_child(c,"Head",Vector3(0.4,0.15,0.05),Vector3(x*0.65,0.75,-2.22),_glow(Color(1,0.95,0.7)))
		_box_child(c,"Tail",Vector3(0.4,0.15,0.05),Vector3(x*0.65,0.75,2.22),_glow(Color(0.8,0.05,0.02)))
		for z in [-1.4,1.4]:
			_shape(_cyl(0.42,0.42,0.3), Vector3(x,0.42,z), _mat(Color(0.02,0.02,0.02),0.9), false, c).rotation.z = PI/2
	var mount := Node3D.new()
	mount.name = "CameraMount"
	mount.position.y = 1.0
	c.add_child(mount)
	add_child(c)
	cars.append(c)
	return c

func _say(t: String) -> void:
	msg = t
	msg_t = 4.0

func _crime(n: int) -> void:
	stars = mini(stars + n, 5)
	cool = 20.0

func _next_job() -> void:
	var names := spots.keys()
	beacon.position = spots[names[(job * 4 + 2) % names.size()]] + Vector3(-40, 20, 0)
	if names[(job * 4 + 2) % names.size()] == "Stone Mountain":
		beacon.position.x -= 110

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and car == null:
		var cam := get_viewport().get_camera_3d()
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 90, 0xFFFFFFFF, [player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		_crime(1 if stars == 0 else 0)
		if hit.is_empty():
			return
		var o: Object = hit.collider
		if o in pedestrians:
			pedestrians.erase(o)
			o.queue_free()
			cash += 40
			_crime(1)
		elif o is Car:
			o.hp -= 25
			if o in cops:
				_crime(1)
			if o.hp <= 0:
				cars.erase(o)
				cops.erase(o)
				o.queue_free()

func _interact() -> void:
	if car:
		player.call("exit_vehicle", car.global_position + car.global_basis.x * 2.5 + Vector3.UP)
		(player.get_node("PlayerCollision") as CollisionShape3D).disabled = false
		car.mode = "parked"
		car = null
		return
	for c in cars:
		if c.mode != "police" and c.position.distance_to(player.position) < 4.5:
			if c.mode == "traffic":
				_crime(1)
				_say("Carjacked!")
			car = c
			c.mode = "player"
			(player.get_node("PlayerCollision") as CollisionShape3D).disabled = true
			player.call("enter_vehicle", c)
			return
	var food := _nearest_food(3.0)
	if food:
		_collect_food(food)
		return
	var npc := _nearest_pedestrian(3.0)
	if npc:
		_say(str(npc.get("display_name")) + ": Welcome to Atlanta.")

func _process(dt: float) -> void:
	if wheel:
		wheel.rotate_z(dt * 0.15)
	if Input.is_action_just_pressed("interact"):
		_interact()
	var me: Node3D = car if car else player
	if me.position.distance_to(beacon.position - Vector3(0,20,0)) < 7:
		cash += 250
		job += 1
		_say("Delivery complete  +$250")
		_next_job()
	while cops.size() < stars:
		var c := _car(me.position + Vector3(70,1,0).rotated(Vector3.UP, randf()*TAU), Color(0.05,0.08,0.3), "police")
		c.target = me
		_box_child(c,"Lights",Vector3(1.2,0.18,0.3),Vector3(0,1.75,0.3),_glow(Color(0.1,0.2,1)))
		c.position.x = roundf(c.position.x / 80) * 80
		cops.append(c)
	var seen := false
	for c in cops:
		c.target = me
		var d: float = c.position.distance_to(me.position)
		seen = seen or d < 60
		if d < 7:
			var hurt := 7.0 * dt
			var soak := minf(armor, hurt)
			armor -= soak
			hp -= hurt - soak
	cool = 20.0 if seen else cool - dt
	if stars > 0 and (cool <= 0 or hp <= 0):
		stars = 0
		for c in cops:
			cars.erase(c)
			c.queue_free()
		cops.clear()
		_say("You lost the police.")
	if hp <= 0:
		if car:
			_interact()
		player.position = spots["Georgia State Capitol"] + Vector3(-40, 2, 0)
		hp = 100
		cash = maxi(cash - 200, 0)
		_say("BUSTED  -$200")
	msg_t -= dt
	var nearby_food := _nearest_food(3.0) if car == null else null
	if nearby_food != null:
		note.text = "Press E to pick up " + String(nearby_food.name)
	else:
		note.text = msg if msg_t > 0 else ""
	info.text = "HP %d   ARMOR %d   $%d\nWANTED %s%s\n%s" % [hp, armor, cash, "★".repeat(stars), "☆".repeat(5 - stars), "%d km/h" % absf(car.speed * 3.6) if car else "On foot"]

class Radar extends Control:
	var game: Node
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0,0,0,0.6))
		var me: Node3D = game.car if game.car else game.player
		var mid := size / 2
		for p in game.spots.values():
			_dot(mid, me, p, Color.WHITE, 3)
		for c in game.cops:
			_dot(mid, me, c.position, Color.RED, 4)
		_dot(mid, me, game.beacon.position, Color.GOLD, 6)
		draw_circle(mid, 5, Color.GREEN)
	func _dot(mid: Vector2, me: Node3D, p: Vector3, col: Color, r: float) -> void:
		var v := Vector2(p.x - me.position.x, p.z - me.position.z) * 0.3
		draw_circle(mid + v.limit_length(mid.x - 6), r, col)
	func _process(_d: float) -> void:
		queue_redraw()

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	info = _label(root, "", Vector2(24,20), 24, Color.WHITE)
	note = _label(root, "", Vector2(400,780), 22, Color(1,0.9,0.6))
	_label(root, "+", Vector2(792,434), 28, Color.WHITE)
	var r := Radar.new()
	r.game = self
	r.position = Vector2(24,656)
	r.size = Vector2(220,220)
	root.add_child(r)
