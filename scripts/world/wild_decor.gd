extends RefCounted
## Décors naturels et industriels lourds : désert, forêt morte et équipements.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

const CYAN := Color(0.20, 0.65, 0.72)
const PINK := Color(0.72, 0.20, 0.42)
const PURPLE := Color(0.42, 0.28, 0.62)
const AMBER := Color(0.72, 0.52, 0.28)
const TOXIC := Color(0.28, 0.48, 0.40)
const PIPE_BRIDGE_HEIGHT := 11.4


static func build_desert(track, root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	for side in [-1, 1]:
		if rng.randf() < 0.85:
			_add_dune(track, root, z + rng.randf_range(-5.0, 5.0), side * rng.randf_range(18.0, 38.0), rng)
		if rng.randf() < 0.75:
			_add_cactus(track, root, z + rng.randf_range(-5.0, 5.0), side * rng.randf_range(10.0, 18.0), rng)
		if rng.randf() < 0.60:
			_add_rock(track, root, z + rng.randf_range(-5.0, 5.0), side * rng.randf_range(9.0, 17.0), rng)
	var slot_index := int(round(z / 16.0))
	if slot_index % 2 == 0:
		for side in [-1, 1]:
			_add_trail_marker(track, root, z, side * 7.8, false, rng)
	if slot_index % 3 == 0:
		var side := -1 if rng.randf() < 0.5 else 1
		_add_solar_panel(track, root, z, side * rng.randf_range(12.0, 20.0), rng)
	if slot_index % 4 == 0:
		var side := -1 if rng.randf() < 0.5 else 1
		_add_desert_pylon(track, root, z, side * 28.0, rng)
	if slot_index % 5 == 0:
		var side := -1 if rng.randf() < 0.5 else 1
		_add_mesa(track, root, z - 18.0, side * rng.randf_range(46.0, 64.0), rng)


static func _add_dune(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.20)
	var sand := CarFactory.make_material(Color(0.28, 0.24, 0.19).lightened(rng.randf_range(0.0, 0.07)), 0.0, 1.0)
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var dune := CarFactory.add_mesh(group, mesh, sand, Vector3(0, 0.1, 0))
	dune.scale = Vector3(rng.randf_range(8.0, 14.0), rng.randf_range(1.0, 2.0), rng.randf_range(5.0, 9.0))
	dune.rotation.y = rng.randf_range(-0.40, 0.40)
	dune.set_meta("lod_end", 320.0)


static func _add_rock(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var material := CarFactory.make_material(Color(0.24, 0.21, 0.18), 0.0, 0.98)
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var rock := CarFactory.add_mesh(group, mesh, material, Vector3(0, 0.45, 0))
	rock.scale = Vector3(rng.randf_range(1.0, 1.8), rng.randf_range(0.6, 1.1), rng.randf_range(0.8, 1.4))
	rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))


static func _add_cactus(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var height := rng.randf_range(3.5, 5.5)
	var green := CarFactory.make_material(Color(0.10, 0.28, 0.20), 0.0, 0.85, 0.05)
	var neon := CarFactory.make_material(CYAN if rng.randf() < 0.5 else PINK, 0.2, 0.35, 0.45)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.22, height, 12), green, Vector3(0, height * 0.5, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.23, 0.15, 12), neon, Vector3(0, height + 0.05, 0))
	for arm_side in [-1, 1]:
		if rng.randf() < 0.80:
			var arm_y := height * 0.55
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.12, 1.0, 10), green, Vector3(arm_side * 0.55, arm_y, 0), Vector3(0, 0, PI * 0.5))
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.12, 1.2, 10), green, Vector3(arm_side * 1.0, arm_y + 0.55, 0))
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.14, 0.18, 10), neon, Vector3(arm_side * 1.0, arm_y + 1.18, 0))


static func _add_solar_panel(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var metal := CarFactory.make_material(Color(0.08, 0.09, 0.12), 0.80, 0.30)
	var panel_material := CarFactory.make_material(Color(0.035, 0.055, 0.075), 0.75, 0.32, 0.03)
	var grid := CarFactory.make_material(CYAN, 0.25, 0.40, 0.25)
	for x in [-1.0, 1.0]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.08, 1.2, 8), metal, Vector3(x, 0.6, 0))
	var panel := Node3D.new()
	panel.position = Vector3(0, 1.25, 0)
	panel.rotation.x = -0.35
	group.add_child(panel)
	CarFactory.add_box(panel, Vector3(3.6, 0.12, 2.2), Vector3.ZERO, panel_material)
	for x in [-1.2, -0.4, 0.4, 1.2]:
		CarFactory.add_box(panel, Vector3(0.04, 0.03, 2.2), Vector3(x, 0.08, 0), grid)
	for local_z in [-0.55, 0.55]:
		CarFactory.add_box(panel, Vector3(3.6, 0.03, 0.04), Vector3(0, 0.08, local_z), grid)
	CarFactory.add_box(group, Vector3(0.5, 0.8, 0.4), Vector3(1.8, 0.4, 0), metal)
	CarFactory.add_box(group, Vector3(0.12, 0.12, 0.12), Vector3(1.8, 0.85, 0), CarFactory.make_material(AMBER, 0.2, 0.35, 0.65))


static func _add_desert_pylon(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var height := rng.randf_range(8.0, 12.0)
	var metal := CarFactory.make_material(Color(0.09, 0.08, 0.10), 0.80, 0.32)
	var neon := CarFactory.make_material(AMBER, 0.25, 0.35, 0.60)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.16, height, 10), metal, Vector3(0, height * 0.5, 0))
	for ratio in [0.45, 0.70, 0.95]:
		var y: float = height * ratio
		CarFactory.add_box(group, Vector3(4.0, 0.12, 0.12), Vector3(0, y, 0), metal)
		for x in [-1.8, 1.8]:
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.16, 0.30, 8), neon, Vector3(x, y + 0.18, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.25, 0.35, 10), CarFactory.make_material(PINK, 0.2, 0.35, 0.70), Vector3(0, height + 0.20, 0))


static func _add_trail_marker(track, root: Node3D, z: float, lateral: float, dead: bool, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.12)
	var metal := CarFactory.make_material(Color(0.12, 0.14, 0.16), 0.70, 0.38)
	var light_color := TOXIC if dead else AMBER
	if dead and rng.randf() < 0.35:
		light_color = PURPLE
	var reflector := CarFactory.make_material(light_color, 0.15, 0.35, 0.75)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.055, 1.15, 8), metal, Vector3(0, 0.575, 0))
	CarFactory.add_box(group, Vector3(0.20, 0.24, 0.14), Vector3(0, 1.08, 0), reflector)


static func _add_mesa(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.25)
	group.rotate_y(rng.randf_range(0.0, TAU))
	var height := rng.randf_range(10.0, 18.0)
	var radius := rng.randf_range(7.0, 12.0)
	var lower := CarFactory.make_material(Color(0.22, 0.18, 0.15), 0.0, 1.0)
	var middle := CarFactory.make_material(Color(0.28, 0.24, 0.19), 0.0, 0.98)
	var cap := CarFactory.make_material(Color(0.32, 0.28, 0.22), 0.0, 0.96)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(radius, height * 0.42, 9, radius * 0.78), lower, Vector3(0, height * 0.21, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(radius * 0.78, height * 0.36, 9, radius * 0.60), middle, Vector3(0, height * 0.60, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(radius * 0.60, height * 0.22, 9, radius * 0.56), cap, Vector3(0, height * 0.89, 0))
	for ratio in [0.40, 0.76]:
		var band_radius := radius * (0.80 if ratio < 0.5 else 0.62)
		CarFactory.add_mesh(group, CarFactory.make_cylinder(band_radius, 0.16, 9), cap, Vector3(0, height * ratio, 0))


static func build_dead_forest(track, root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	for side in [-1, 1]:
		_add_dead_tree(track, root, z + rng.randf_range(-4.0, 4.0), side * rng.randf_range(10.0, 16.0), rng, false)
		if rng.randf() < 0.55:
			_add_dead_tree(track, root, z + rng.randf_range(3.0, 7.0), side * rng.randf_range(17.0, 23.0), rng, false)
		if rng.randf() < 0.85:
			_add_dead_tree(track, root, z + rng.randf_range(-6.0, 6.0), side * rng.randf_range(25.0, 40.0), rng, true)
		if rng.randf() < 0.85:
			_add_mushroom_cluster(track, root, z + rng.randf_range(-5.0, 5.0), side * rng.randf_range(8.0, 14.0), rng)
		_add_trail_marker(track, root, z, side * 7.8, true, rng)
	var slot_index := int(round(z / 16.0))
	if slot_index % 3 == 0:
		var side := -1 if rng.randf() < 0.5 else 1
		_add_dead_log(track, root, z, side * rng.randf_range(9.0, 15.0), rng)
	if slot_index % 4 == 0:
		var side := -1 if rng.randf() < 0.5 else 1
		_add_broken_light(track, root, z, side * 9.0, rng)


static func _add_dead_tree(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator, background: bool) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	group.rotate_object_local(Vector3.FORWARD, rng.randf_range(-0.12, 0.12))
	var height := rng.randf_range(6.0, 10.0) if background else rng.randf_range(5.0, 8.0)
	var radius := rng.randf_range(0.22, 0.38)
	var bark := CarFactory.make_material(Color(0.16, 0.12, 0.10), 0.0, 1.0)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(radius, height, 9, radius * 0.55), bark, Vector3(0, height * 0.5, 0))
	if not background:
		for root_side in [-1, 0, 1]:
			var root_start := Vector3(0, 0.70, 0)
			var root_end := Vector3(root_side * rng.randf_range(0.65, 1.1), 0.08, rng.randf_range(-0.7, 0.7))
			_add_branch(group, root_start, root_end, radius * 0.50, bark)
	for index in range(5):
		var start_y := height * (0.34 + index * 0.11)
		var branch_side := -1 if index % 2 == 0 else 1
		var start := Vector3(0, start_y, 0)
		var end := Vector3(branch_side * rng.randf_range(0.8, 2.0), start_y + rng.randf_range(0.8, 1.8), rng.randf_range(-0.8, 0.8))
		_add_branch(group, start, end, rng.randf_range(0.07, 0.12), bark)
		if rng.randf() < 0.55:
			var twig_end := end + Vector3(branch_side * 0.5, 0.8, rng.randf_range(-0.4, 0.4))
			_add_branch(group, end, twig_end, 0.05, bark)
	if rng.randf() < 0.20:
		var neon := CarFactory.make_material(TOXIC if rng.randf() < 0.5 else PURPLE, 0.2, 0.40, 0.45)
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.035, height * 0.70, 6), neon, Vector3(radius + 0.02, height * 0.55, 0))
	group.set_meta("quality_lod_kind", "tree")
	group.set_meta("quality_lod_size", Vector3(radius, radius, height))
	group.set_meta("quality_lod_material", bark)


static func _add_branch(parent: Node3D, start: Vector3, end: Vector3, radius: float, material: Material) -> void:
	var direction := end - start
	var length := direction.length()
	if length < 0.01:
		return
	var branch := CarFactory.add_mesh(parent, CarFactory.make_cylinder(radius, length, 7), material, (start + end) * 0.5)
	branch.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	branch.set_meta("lod_end", 150.0)


static func _add_mushroom_cluster(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var stem_material := CarFactory.make_material(Color(0.28, 0.30, 0.27), 0.0, 0.90)
	var cap_material := CarFactory.make_material(TOXIC if rng.randf() < 0.5 else PURPLE, 0.15, 0.45, 0.55)
	for index in range(3):
		var at := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.07, 0.42, 8), stem_material, at + Vector3(0, 0.21, 0))
		var cap_mesh := SphereMesh.new()
		cap_mesh.radius = 0.34
		cap_mesh.height = 0.68
		cap_mesh.radial_segments = 12
		cap_mesh.rings = 6
		var cap := CarFactory.add_mesh(group, cap_mesh, cap_material, at + Vector3(0, 0.44, 0))
		cap.scale = Vector3(1.0, 0.38, 1.0)


static func _add_dead_log(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var bark := CarFactory.make_material(Color(0.15, 0.11, 0.08), 0.0, 1.0)
	var cut := CarFactory.make_material(Color(0.28, 0.20, 0.12), 0.0, 0.95)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.25, 3.5, 10), bark, Vector3(0, 0.25, 0), Vector3(0, 0, PI * 0.5))
	for x in [-1.75, 1.75]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.27, 0.05, 10), cut, Vector3(x, 0.25, 0), Vector3(0, 0, PI * 0.5))


static func _add_broken_light(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	group.rotate_object_local(Vector3.FORWARD, rng.randf_range(0.15, 0.30))
	var metal := CarFactory.make_material(Color(0.06, 0.07, 0.08), 0.75, 0.40)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.08, 4.5, 8), metal, Vector3(0, 2.25, 0))
	CarFactory.add_box(group, Vector3(1.2, 0.10, 0.10), Vector3(0.45, 4.4, 0), metal)
	CarFactory.add_box(group, Vector3(0.45, 0.18, 0.25), Vector3(0.95, 4.35, 0), metal)
	CarFactory.add_box(group, Vector3(0.12, 0.08, 0.12), Vector3(1.05, 4.25, 0), CarFactory.make_material(PINK, 0.2, 0.35, 0.60))


static func add_cooling_tower(track, root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var concrete := CarFactory.make_material(Color(0.20, 0.21, 0.24), 0.10, 0.85)
	var dark := CarFactory.make_material(Color(0.045, 0.055, 0.070), 0.50, 0.50)
	var neon := CarFactory.make_material(AMBER, 0.25, 0.35, 0.65)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(4.2, 0.35, 24), concrete, Vector3(0, 0.175, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(4.0, 3.2, 24, 3.1), concrete, Vector3(0, 1.95, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(3.1, 4.6, 24, 2.55), concrete, Vector3(0, 5.85, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(2.55, 3.85, 24, 3.25), concrete, Vector3(0, 10.075, 0))
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var at := Vector3(sin(angle) * 3.92, 1.95, cos(angle) * 3.92)
		CarFactory.add_box(group, Vector3(0.14, 3.0, 0.18), at, dark, Vector3(0, angle, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(3.30, 0.16, 24), neon, Vector3(0, 12.05, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(2.95, 0.18, 24), dark, Vector3(0, 12.14, 0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.16, 0.28, 10), CarFactory.make_material(PINK, 0.2, 0.35, 0.85), Vector3(3.1, 12.30, 0))

	var steam := CarFactory.make_material(Color(0.28, 0.30, 0.29, 0.18), 0.0, 1.0)
	steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var steam_mesh := SphereMesh.new()
	steam_mesh.radius = 1.0
	steam_mesh.height = 2.0
	steam_mesh.radial_segments = 12
	steam_mesh.rings = 6
	for index in range(3):
		var plume := CarFactory.add_mesh(group, steam_mesh, steam, Vector3(index * 0.75, 13.2 + index * 1.55, 0))
		plume.scale = Vector3(1.4 + index * 0.55, 1.0 + index * 0.35, 1.4 + index * 0.55)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.set_meta("lod_end", 220.0)


static func add_pipe_bridge(track, root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, 0.0, 0.0)
	var metal := CarFactory.make_material(Color(0.14, 0.16, 0.20), 0.85, 0.28)
	var neon := CarFactory.make_material(AMBER, 0.25, 0.45, 0.28)
	for side in [-1, 1]:
		CarFactory.add_box(group, Vector3(1.0, 0.35, 1.0), Vector3(side * 7.2, 0.175, 0), metal)
		CarFactory.add_box(group, Vector3(0.42, PIPE_BRIDGE_HEIGHT, 0.42), Vector3(side * 7.2, PIPE_BRIDGE_HEIGHT * 0.5, 0), metal)
		CarFactory.add_box(group, Vector3(0.30, 0.24, 0.30), Vector3(side * 7.2, PIPE_BRIDGE_HEIGHT - 0.35, 0.30), neon)
		_add_branch(group, Vector3(side * 7.2, PIPE_BRIDGE_HEIGHT - 2.2, 0), Vector3(side * 5.9, PIPE_BRIDGE_HEIGHT, 0), 0.09, metal)
	# Deux membrures et des diagonales ajourées remplacent l'ancienne poutre pleine.
	CarFactory.add_box(group, Vector3(15.0, 0.18, 0.24), Vector3(0, PIPE_BRIDGE_HEIGHT - 0.40, 0), metal)
	CarFactory.add_box(group, Vector3(15.0, 0.18, 0.24), Vector3(0, PIPE_BRIDGE_HEIGHT + 0.25, 0), metal)
	for index in range(8):
		var x_start := -7.2 + index * 1.8
		var x_end := x_start + 1.8
		var y_start := PIPE_BRIDGE_HEIGHT - 0.40 if index % 2 == 0 else PIPE_BRIDGE_HEIGHT + 0.25
		var y_end := PIPE_BRIDGE_HEIGHT + 0.25 if index % 2 == 0 else PIPE_BRIDGE_HEIGHT - 0.40
		_add_branch(group, Vector3(x_start, y_start, 0), Vector3(x_end, y_end, 0), 0.055, metal)
	for light_x in [-5.2, 0.0, 5.2]:
		CarFactory.add_box(group, Vector3(0.24, 0.16, 0.12), Vector3(light_x, PIPE_BRIDGE_HEIGHT - 0.48, 0.18), neon)
	for local_z in [-0.70, 0.0, 0.70]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.22, 14.4, 12), metal, Vector3(0, PIPE_BRIDGE_HEIGHT + 0.55, local_z), Vector3(0, 0, PI * 0.5))
		for x in [-5.2, 0.0, 5.2]:
			CarFactory.add_box(group, Vector3(0.20, 0.30, 0.28), Vector3(x, PIPE_BRIDGE_HEIGHT + 0.30, local_z), metal)
		for x in [-5.2, 5.2]:
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.30, 0.34, 12), neon, Vector3(x, PIPE_BRIDGE_HEIGHT + 0.55, local_z), Vector3(0, 0, PI * 0.5))
