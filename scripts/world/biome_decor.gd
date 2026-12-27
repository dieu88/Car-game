extends Node3D
## Décors procéduraux denses sans textes : villes, lacs/ponts, villages et industrie.

const CarFactory = preload("res://scripts/shared/car_factory.gd")
const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")
const Greebles = preload("res://scripts/world/greebles.gd")
const WorldStyle = preload("res://scripts/core/world_style.gd")
const WildDecor = preload("res://scripts/world/wild_decor.gd")
const BillboardScript = preload("res://scripts/world/billboard.gd")
const AmbientVehicleScript = preload("res://scripts/world/ambient_vehicle.gd")
const AmbientWalkerScript = preload("res://scripts/world/ambient_walker.gd")
const AmbientDroneScript = preload("res://scripts/world/ambient_drone.gd")

const SLOT_SPACING := 16.0
const SLOT_COUNT := 30
const AHEAD_SLOTS := 23
const ROAD_WIDTH := 13.2
const LAKE_GATE_HEIGHT := 9.8
const CYAN := Color(0.20, 0.65, 0.72)
const PINK := Color(0.72, 0.20, 0.42)
const PURPLE := Color(0.42, 0.28, 0.62)
const BLUE := Color(0.20, 0.38, 0.68)
const AMBER := Color(0.72, 0.52, 0.28)

var track
var player
var start_z := 5.0
var slots: Array = []
var water_levels: Dictionary = {}
var last_center_index := 2147483647


func _ready() -> void:
	for index in range(SLOT_COUNT):
		var root := Node3D.new()
		root.name = "DecorSlot%02d" % index
		add_child(root)
		slots.append(root)
	update_decor()


func update_decor() -> void:
	if track == null or player == null:
		return
	var center_index := int(floor(player.progress_z / SLOT_SPACING))
	if center_index == last_center_index:
		return
	last_center_index = center_index
	for offset in range(SLOT_COUNT):
		var world_index := center_index - AHEAD_SLOTS + offset
		var slot_index := posmod(world_index, SLOT_COUNT)
		var root: Node3D = slots[slot_index]
		if int(root.get_meta("world_index", 2147483647)) == world_index:
			continue
		root.set_meta("world_index", world_index)
		_rebuild_slot(root, world_index)


func active_biome_count(biome: int) -> int:
	var count := 0
	for root in slots:
		if int(root.get_meta("biome", -1)) == biome and root.get_child_count() > 0:
			count += 1
	return count


func _rebuild_slot(root: Node3D, world_index: int) -> void:
	_clear_slot(root)
	var z := float(world_index) * SLOT_SPACING
	var travel := start_z - z
	var biome := WorldStyle.biome_at_travel(travel)
	root.set_meta("biome", biome)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(world_index * 7919 + 104729)
	if biome in [WorldStyle.Biome.CITY, WorldStyle.Biome.VILLAGE, WorldStyle.Biome.INDUSTRY]:
		_build_roadside(root, z, biome, rng)
	match biome:
		WorldStyle.Biome.CITY:
			_build_city(root, z, rng)
		WorldStyle.Biome.LAKE:
			_build_lake(root, z, travel, rng)
		WorldStyle.Biome.VILLAGE:
			_build_village(root, z, rng)
		WorldStyle.Biome.INDUSTRY:
			_build_industry(root, z, rng)
		WorldStyle.Biome.DESERT:
			WildDecor.build_desert(track, root, z, rng)
		WorldStyle.Biome.DEAD_FOREST:
			WildDecor.build_dead_forest(track, root, z, rng)
	_apply_lod(root)
	if track.quality != null:
		track.quality.wrap_decor_lods(root)
		track.quality.apply_to_node(root)


func _apply_lod(node: Node) -> void:
	if node is GeometryInstance3D:
		if node.has_meta("lod_end"):
			node.visibility_range_end = float(node.get_meta("lod_end"))
		elif node is MultiMeshInstance3D:
			node.visibility_range_end = 180.0
		elif node is MeshInstance3D and node.mesh != null:
			var mesh_size: Vector3 = node.mesh.get_aabb().size
			var largest := maxf(mesh_size.x, maxf(mesh_size.y, mesh_size.z))
			if largest < 1.5:
				node.visibility_range_end = 90.0
			elif largest < 5.0:
				node.visibility_range_end = 170.0
			else:
				node.visibility_range_end = 340.0
	for child in node.get_children():
		_apply_lod(child)


func _set_lod_recursive(node: Node, distance: float) -> void:
	if node is GeometryInstance3D:
		node.set_meta("lod_end", distance)
	for child in node.get_children():
		_set_lod_recursive(child, distance)


func _clear_slot(root: Node3D) -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()


func _neon_color(rng: RandomNumberGenerator) -> Color:
	var colors := [CYAN, PINK, PURPLE, BLUE, AMBER]
	return colors[rng.randi_range(0, colors.size() - 1)]


func _build_roadside(root: Node3D, z: float, biome: int, rng: RandomNumberGenerator) -> void:
	var concrete := CarFactory.make_material(Color(0.12, 0.13, 0.16), 0.05, 0.88)
	var metal := CarFactory.make_material(Color(0.055, 0.065, 0.085), 0.80, 0.30)
	var lamp_color := Color(0.42, 0.62, 0.68)
	if biome == WorldStyle.Biome.VILLAGE:
		lamp_color = Color(0.62, 0.65, 0.68)
	elif biome == WorldStyle.Biome.INDUSTRY:
		lamp_color = Color(0.68, 0.54, 0.36)
	var lamp := CarFactory.make_material(lamp_color, 0.1, 0.30, 0.35, "light")
	var slot_index := int(round(z / SLOT_SPACING))
	var light_side := -1 if posmod(slot_index, 8) == 0 else 1
	var sidewalk_transforms: Array[Transform3D] = []
	var pole_transforms: Array[Transform3D] = []
	var arm_transforms: Array[Transform3D] = []
	var lamp_transforms: Array[Transform3D] = []
	for side in [-1, 1]:
		var sidewalk := Node3D.new()
		root.add_child(sidewalk)
		track._place_on_road(sidewalk, z, side * (ROAD_WIDTH * 0.5 + 1.0), -0.03)
		sidewalk_transforms.append(sidewalk.transform * InstanceBatch.box_transform(Vector3.ZERO, Vector3(1.8, 0.12, SLOT_SPACING + 0.2)))

		var streetlight := Node3D.new()
		root.add_child(streetlight)
		track._place_on_road(streetlight, z, side * 8.3, -0.15)
		pole_transforms.append(streetlight.transform * InstanceBatch.cylinder_transform(Vector3(0, 0.15, 0), 0.25, 0.30))
		pole_transforms.append(streetlight.transform * InstanceBatch.cylinder_transform(Vector3(0, 2.75, 0), 0.075, 5.5))
		arm_transforms.append(streetlight.transform * InstanceBatch.box_transform(Vector3(-side * 0.55, 5.4, 0), Vector3(1.4, 0.10, 0.10)))
		lamp_transforms.append(streetlight.transform * InstanceBatch.box_transform(Vector3(-side * 1.1, 5.35, 0), Vector3(0.55, 0.18, 0.28)))
		if posmod(slot_index, 4) == 0 and side == light_side:
			var practical := OmniLight3D.new()
			practical.light_color = lamp_color
			practical.light_energy = 0.65
			practical.omni_range = 17.0
			practical.omni_attenuation = 1.2
			practical.position = Vector3(-side * 1.1, 5.15, 0)
			streetlight.add_child(practical)
		var prop_chance := 0.30 if biome == WorldStyle.Biome.VILLAGE else 0.45
		if rng.randf() < prop_chance:
			_add_street_props(root, z + rng.randf_range(-4.0, 4.0), side, rng)
	InstanceBatch.build(root, InstanceBatch.unit_box(), concrete, sidewalk_transforms, [], "sidewalk_batch", 340.0)
	InstanceBatch.build(root, InstanceBatch.unit_cylinder(10), metal, pole_transforms, [], "lamp_post_cylinders", 340.0)
	InstanceBatch.build(root, InstanceBatch.unit_box(), metal, arm_transforms, [], "lamp_post_arms", 90.0)
	InstanceBatch.build(root, InstanceBatch.unit_box(), lamp, lamp_transforms, [], "lamp_post_lamps", 90.0)
	Greebles.add_roadside(root, track, z, biome)


func _add_street_props(root: Node3D, z: float, side: int, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, side * rng.randf_range(10.5, 12.5), -0.15)
	var metal := CarFactory.make_material(Color(0.09, 0.11, 0.11), 0.65, 0.48)
	var dark := CarFactory.make_material(Color(0.035, 0.040, 0.042), 0.35, 0.72)
	var rubber := CarFactory.make_material(Color(0.018, 0.020, 0.020), 0.0, 0.95)
	var status := CarFactory.make_material(AMBER, 0.20, 0.40, 0.35)
	CarFactory.add_box(group, Vector3(1.35, 0.85, 0.95), Vector3(0, 0.55, 0), metal)
	CarFactory.add_box(group, Vector3(1.45, 0.12, 1.05), Vector3(0, 1.02, 0), dark, Vector3(0.08, 0, 0))
	CarFactory.add_box(group, Vector3(0.08, 0.08, 1.10), Vector3(-0.75, 0.75, 0), dark)
	for x in [-0.55, 0.55]:
		for local_z in [-0.32, 0.32]:
			CarFactory.add_mesh(group, CarFactory.make_cylinder(0.10, 0.12, 8), rubber, Vector3(x, 0.15, local_z), Vector3(0, 0, PI * 0.5))
	CarFactory.add_box(group, Vector3(0.65, 1.35, 0.45), Vector3(1.6, 0.675, 0.3), dark)
	CarFactory.add_box(group, Vector3(0.035, 1.10, 0.34), Vector3(1.6 - side * 0.34, 0.70, 0.3), metal)
	CarFactory.add_box(group, Vector3(0.08, 0.10, 0.08), Vector3(1.6 - side * 0.37, 1.15, 0.3), status)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.04, 1.10, 8), metal, Vector3(1.95, 0.55, 0.3))
	var bag_mesh := SphereMesh.new()
	bag_mesh.radius = 0.35
	bag_mesh.height = 0.70
	bag_mesh.radial_segments = 8
	bag_mesh.rings = 4
	for at in [Vector3(-1.1, 0.25, 0.4), Vector3(-1.3, 0.20, -0.25)]:
		var bag := CarFactory.add_mesh(group, bag_mesh, rubber, at)
		bag.scale = Vector3(1.0, 0.72, 0.85)


func _build_city(root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	for side in [-1, 1]:
		_add_city_tower(root, z, side, rng, false)
		if rng.randf() < 0.70:
			_add_city_tower(root, z + rng.randf_range(-5.0, 5.0), side, rng, true)


func _add_city_tower(root: Node3D, z: float, side: int, rng: RandomNumberGenerator, background: bool) -> void:
	var width := rng.randf_range(6.0, 10.0) if background else rng.randf_range(5.0, 8.0)
	var depth := rng.randf_range(6.0, 11.0)
	var height := rng.randf_range(18.0, 40.0) if background else rng.randf_range(10.0, 28.0)
	var lateral: float = side * (rng.randf_range(30.0, 42.0) if background else rng.randf_range(14.0, 22.0))
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var body := CarFactory.make_material(Color(0.11, 0.12, 0.13).lightened(rng.randf_range(0.0, 0.04)), 0.35, 0.62)
	var upper_material := CarFactory.make_material(Color(0.13, 0.14, 0.15), 0.45, 0.48)
	var concrete := CarFactory.make_material(Color(0.15, 0.15, 0.14), 0.08, 0.88)
	var dark := CarFactory.make_material(Color(0.045, 0.048, 0.050), 0.65, 0.42)
	var concrete_transforms: Array[Transform3D] = []
	var dark_box_transforms: Array[Transform3D] = []
	var dark_cylinder_transforms: Array[Transform3D] = []
	var podium_height := 1.2
	var lower_height := (height - podium_height) * 0.65
	var upper_height := height - podium_height - lower_height
	concrete_transforms.append(InstanceBatch.box_transform(Vector3(0, podium_height * 0.5, 0), Vector3(width + 1.2, podium_height, depth + 1.2)))
	CarFactory.add_box(group, Vector3(width, lower_height, depth), Vector3(0, podium_height + lower_height * 0.5, 0), body)
	var upper_width := width * 0.78
	var upper_depth := depth * 0.78
	CarFactory.add_box(group, Vector3(upper_width, upper_height, upper_depth), Vector3(0, podium_height + lower_height + upper_height * 0.5, 0), upper_material)
	# Nervures et équipements répétés regroupés dans des batches GPU.
	for rib_x in [-width * 0.30, width * 0.30]:
		dark_box_transforms.append(InstanceBatch.box_transform(Vector3(rib_x, podium_height + lower_height * 0.5, depth * 0.5 + 0.09), Vector3(0.16, lower_height, 0.18)))
	var pipe_x: float = -side * (width * 0.5 + 0.16)
	dark_cylinder_transforms.append(InstanceBatch.cylinder_transform(Vector3(pipe_x, podium_height + lower_height * 0.5, depth * 0.25), 0.08, lower_height))
	for ratio in [0.25, 0.55, 0.85]:
		dark_box_transforms.append(InstanceBatch.box_transform(Vector3(pipe_x, podium_height + lower_height * ratio, depth * 0.25), Vector3(0.32, 0.10, 0.20)))
	_add_window_grid(group, side, width, depth, podium_height, lower_height, rng)
	_add_window_grid(group, side, upper_width, upper_depth, podium_height + lower_height, upper_height, rng)

	var entrance_x: float = -side * ((width + 1.2) * 0.5 + 0.06)
	var entrance_light := CarFactory.make_material(Color(0.55, 0.62, 0.68), 0.1, 0.35, 0.30, "light")
	dark_box_transforms.append(InstanceBatch.box_transform(Vector3(entrance_x, 0.9, 0), Vector3(0.08, 1.8, 1.4)))
	dark_box_transforms.append(InstanceBatch.box_transform(Vector3(entrance_x - side * 0.35, 2.1, 0), Vector3(0.80, 0.12, 2.0)))
	CarFactory.add_box(group, Vector3(0.08, 0.08, 1.6), Vector3(entrance_x - side * 0.70, 2.0, 0), entrance_light)
	concrete_transforms.append(InstanceBatch.box_transform(Vector3(entrance_x - side * 0.35, 0.06, 0), Vector3(0.80, 0.12, 2.2)))

	dark_box_transforms.append(InstanceBatch.box_transform(Vector3(-width * 0.18, height + 0.4, 0), Vector3(width * 0.35, 0.8, depth * 0.30)))
	dark_box_transforms.append(InstanceBatch.box_transform(Vector3(width * 0.22, height + 0.3, 0), Vector3(width * 0.25, 0.6, depth * 0.25)))
	if rng.randf() < 0.55:
		dark_cylinder_transforms.append(InstanceBatch.cylinder_transform(Vector3(0, height + 1.75, 0), 0.07, 3.5))
	if rng.randf() < 0.18:
		var neon := CarFactory.make_material(_neon_color(rng), 0.25, 0.32, 1.35, "neon")
		var strip := CarFactory.add_box(group, Vector3(0.06, height * 0.65, 0.06), Vector3(-side * (width * 0.5 + 0.07), height * 0.55, -depth * 0.35), neon)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.set_meta("neon_strip", true)
	InstanceBatch.build(group, InstanceBatch.unit_box(), concrete, concrete_transforms, [], "tower_concrete_batch", 340.0)
	InstanceBatch.build(group, InstanceBatch.unit_box(), dark, dark_box_transforms, [], "tower_dark_boxes", 340.0)
	InstanceBatch.build(group, InstanceBatch.unit_cylinder(8), dark, dark_cylinder_transforms, [], "tower_dark_cylinders", 340.0)
	Greebles.add_building(group, width, depth, height, side, int(z * 13.0 + width * 101.0 + depth * 17.0 + height * 7.0 + side * 29.0))
	group.set_meta("quality_lod_kind", "tower")
	group.set_meta("quality_lod_size", Vector3(width, depth, height))
	group.set_meta("quality_lod_material", body)
	group.set_meta("quality_lod_secondary", upper_material)


func _add_window_grid(group: Node3D, side: int, width: float, depth: float, bottom: float, height: float, rng: RandomNumberGenerator) -> void:
	var rows := maxi(1, int(height / 1.8))
	var columns := maxi(1, int(depth / 1.45))
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var facade_x: float = -side * (width * 0.5 + 0.035)
	var palette := [Color(0.28, 0.34, 0.38), Color(0.38, 0.36, 0.32), Color(0.25, 0.31, 0.33)]
	for row in range(rows):
		for column in range(columns):
			var y := bottom + (float(row) + 0.5) * height / float(rows)
			var z_pos := -depth * 0.5 + (float(column) + 0.5) * depth / float(columns)
			var color := Color(0.015, 0.025, 0.040)
			if rng.randf() < 0.28:
				color = palette[rng.randi_range(0, palette.size() - 1)].darkened(rng.randf_range(0.25, 0.65))
			_append_framed_window(transforms, colors, Vector3(facade_x, y, z_pos), Basis.IDENTITY, Vector3(-side, 0, 0), color)

	# Face avant dans la même MultiMesh : cadre et vitrage partagent le dessin.
	var front_columns := maxi(1, int(width / 1.45))
	var front_basis := Basis(Vector3.UP, PI * 0.5)
	for front_row in range(rows):
		for front_column in range(front_columns):
			var front_y := bottom + (float(front_row) + 0.5) * height / float(rows)
			var x_pos := -width * 0.5 + (float(front_column) + 0.5) * width / float(front_columns)
			var front_color := Color(0.015, 0.025, 0.040)
			if rng.randf() < 0.28:
				front_color = palette[rng.randi_range(0, palette.size() - 1)].darkened(rng.randf_range(0.25, 0.65))
			_append_framed_window(transforms, colors, Vector3(x_pos, front_y, depth * 0.5 + 0.035), front_basis, Vector3(0, 0, 1), front_color)

	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = CarFactory.make_box(Vector3(0.055, 0.62, 0.82))
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
		multi.set_instance_color(index, colors[index])
	var material := CarFactory.make_material(Color.WHITE, 0.20, 0.38)
	material.vertex_color_use_as_albedo = true
	var windows := MultiMeshInstance3D.new()
	windows.multimesh = multi
	windows.material_override = material
	windows.set_meta("framed_windows", true)
	group.add_child(windows)


func _append_framed_window(transforms: Array[Transform3D], colors: Array[Color], at: Vector3, basis: Basis, normal: Vector3, color: Color) -> void:
	var frame_basis := basis * Basis.from_scale(Vector3(1.0, 1.22, 1.22))
	transforms.append(Transform3D(frame_basis, at))
	colors.append(Color(0.025, 0.028, 0.030))
	var pane_basis := basis * Basis.from_scale(Vector3(1.0, 0.78, 0.78))
	transforms.append(Transform3D(pane_basis, at + normal * 0.045))
	colors.append(color)


func _build_village(root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	var slot_index := int(round(z / SLOT_SPACING))
	var depth_side := -1 if slot_index % 2 == 0 else 1
	for side in [-1, 1]:
		_add_house(root, z, side, rng)
		if rng.randf() < 0.40:
			_add_house(root, z + rng.randf_range(4.0, 7.0), side, rng)
		if rng.randf() < 0.80:
			_add_neon_tree(root, z + rng.randf_range(-5.0, 5.0), side * rng.randf_range(12.0, 18.0), rng)
	if slot_index % 2 == 0:
		_add_background_house(root, z + rng.randf_range(-5.0, 5.0), depth_side, slot_index % 4 == 0, rng)
	if slot_index % 4 == 0:
		_add_rural_side_road(root, z, depth_side, rng)
	if slot_index % 6 == 0:
		var sign_side := -1 if rng.randf() < 0.5 else 1
		var billboard = BillboardScript.new()
		billboard.track = track
		billboard.road_z = z + rng.randf_range(-4.0, 4.0)
		billboard.lateral = sign_side * rng.randf_range(38.0, 46.0)
		billboard.seed_value = rng.randi()
		billboard.industrial = false
		root.add_child(billboard)
		_set_lod_recursive(billboard, 240.0)


func _add_house(root: Node3D, z: float, side: int, rng: RandomNumberGenerator) -> void:
	var width := rng.randf_range(4.0, 6.0)
	var depth := rng.randf_range(5.0, 7.0)
	var height := rng.randf_range(2.8, 4.5)
	var lateral: float = side * rng.randf_range(12.0, 18.0)
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var body := CarFactory.make_material(Color(0.14, 0.12, 0.11).lightened(rng.randf_range(0.0, 0.05)), 0.05, 0.88)
	var roof := CarFactory.make_material(Color(0.050, 0.052, 0.055), 0.45, 0.58)
	var neon := CarFactory.make_material(_neon_color(rng), 0.25, 0.35, 0.45)
	var window := CarFactory.make_material(Color(0.12, 0.16, 0.18), 0.35, 0.18, 0.0, "glass")
	var dark := CarFactory.make_material(Color(0.055, 0.050, 0.048), 0.25, 0.72)
	CarFactory.add_box(group, Vector3(width, height, depth), Vector3(0, height * 0.5, 0), body)
	CarFactory.add_box(group, Vector3(width * 0.62, 0.16, depth + 0.5), Vector3(-width * 0.24, height + 0.25, 0), roof, Vector3(0, 0, 0.32))
	CarFactory.add_box(group, Vector3(width * 0.62, 0.16, depth + 0.5), Vector3(width * 0.24, height + 0.25, 0), roof, Vector3(0, 0, -0.32))
	CarFactory.add_box(group, Vector3(0.06, 0.06, depth + 0.6), Vector3(0, height + 0.62, 0), neon)
	for local_z in [-depth * 0.25, depth * 0.25]:
		CarFactory.add_box(group, Vector3(0.07, 0.75, 0.85), Vector3(-side * (width * 0.5 + 0.04), height * 0.58, local_z), window)
	CarFactory.add_box(group, Vector3(0.08, 1.8, 0.85), Vector3(-side * (width * 0.5 + 0.05), 0.9, 0), dark)
	CarFactory.add_box(group, Vector3(0.9, 0.20, 2.0), Vector3(-side * (width * 0.5 + 0.45), 0.10, 0), roof)
	for local_z in [-depth * 0.45, 0.0, depth * 0.45]:
		CarFactory.add_box(group, Vector3(0.08, 1.1, 0.08), Vector3(-side * (width * 0.5 + 1.2), 0.55, local_z), dark)
	CarFactory.add_box(group, Vector3(0.08, 0.08, depth + 1.0), Vector3(-side * (width * 0.5 + 1.2), 0.75, 0), dark)
	group.set_meta("quality_lod_kind", "house")
	group.set_meta("quality_lod_size", Vector3(width, depth, height))
	group.set_meta("quality_lod_material", body)
	group.set_meta("quality_lod_secondary", roof)


func _make_side_asphalt() -> StandardMaterial3D:
	var material := CarFactory.make_material(Color(0.42, 0.44, 0.46), 0.05, 0.58, 0.0, "asphalt")
	material.albedo_texture = CarFactory.get_asphalt_texture()
	material.uv1_scale = Vector3(4.0, 8.0, 4.0)
	material.texture_repeat = true
	return material


func _add_background_house(root: Node3D, z: float, side: int, with_driveway: bool, rng: RandomNumberGenerator) -> void:
	var width := rng.randf_range(4.5, 7.0)
	var depth := rng.randf_range(5.0, 8.0)
	var height := rng.randf_range(3.0, 5.0)
	var lateral_abs := rng.randf_range(33.0, 42.0)
	var group := Node3D.new()
	group.set_meta("background_house", true)
	root.add_child(group)
	track._place_on_road(group, z, side * lateral_abs, -0.15)
	var body := CarFactory.make_material(Color(0.11, 0.10, 0.095).lightened(rng.randf_range(0.0, 0.05)), 0.05, 0.90)
	var roof := CarFactory.make_material(Color(0.045, 0.048, 0.050), 0.40, 0.65)
	var dark := CarFactory.make_material(Color(0.045, 0.042, 0.040), 0.25, 0.78)
	var concrete := CarFactory.make_material(Color(0.12, 0.12, 0.115), 0.05, 0.92)
	var window := CarFactory.make_material(Color(0.10, 0.14, 0.16), 0.35, 0.18, 0.0, "glass")
	CarFactory.add_box(group, Vector3(width + 1.4, 0.14, depth + 1.4), Vector3(0, 0.07, 0), concrete)
	CarFactory.add_box(group, Vector3(width, height, depth), Vector3(0, height * 0.5, 0), body)
	CarFactory.add_box(group, Vector3(width * 0.62, 0.15, depth + 0.45), Vector3(-width * 0.24, height + 0.22, 0), roof, Vector3(0, 0, 0.30))
	CarFactory.add_box(group, Vector3(width * 0.62, 0.15, depth + 0.45), Vector3(width * 0.24, height + 0.22, 0), roof, Vector3(0, 0, -0.30))
	CarFactory.add_box(group, Vector3(0.08, 1.70, 0.85), Vector3(-side * (width * 0.5 + 0.04), 0.85, 0), dark)
	for local_z in [-depth * 0.25, depth * 0.25]:
		CarFactory.add_box(group, Vector3(0.07, 0.65, 0.75), Vector3(-side * (width * 0.5 + 0.045), height * 0.58, local_z), window)
	for local_x in [-width * 0.22, width * 0.22]:
		CarFactory.add_box(group, Vector3(0.65, 0.65, 0.07), Vector3(local_x, height * 0.55, depth * 0.5 + 0.04), window)
	CarFactory.add_box(group, Vector3(0.45, 1.40, 0.45), Vector3(width * 0.25, height + 0.70, -depth * 0.20), dark)
	if rng.randf() < 0.45:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(0.65, 1.10, 12), dark, Vector3(-width * 0.25, height + 0.55, 0))
	_set_lod_recursive(group, 180.0)
	Greebles.add_building(group, width, depth, height, side, int(z * 19.0 + width * 83.0 + depth * 31.0 + height * 11.0 + side * 23.0))
	group.set_meta("quality_lod_kind", "house")
	group.set_meta("quality_lod_size", Vector3(width, depth, height))
	group.set_meta("quality_lod_material", body)
	group.set_meta("quality_lod_secondary", roof)
	if with_driveway:
		var inner_edge := lateral_abs - width * 0.5
		var road_edge := 26.5
		var length := maxf(2.0, inner_edge - road_edge)
		var center := (inner_edge + road_edge) * 0.5
		var driveway := Node3D.new()
		driveway.set_meta("driveway", true)
		root.add_child(driveway)
		track._place_on_road(driveway, z, side * center, -0.11)
		CarFactory.add_box(driveway, Vector3(length, 0.10, 3.0), Vector3.ZERO, _make_side_asphalt())
		_set_lod_recursive(driveway, 240.0)


func _add_rural_side_road(root: Node3D, z: float, side: int, rng: RandomNumberGenerator) -> void:
	var container := Node3D.new()
	container.set_meta("decorative_road", true)
	container.set_meta("rural_road", true)
	root.add_child(container)
	var parallel := Node3D.new()
	container.add_child(parallel)
	track._place_on_road(parallel, z, side * 24.0, -0.12)
	var concrete := CarFactory.make_material(Color(0.13, 0.13, 0.12), 0.05, 0.90)
	var paint := CarFactory.make_material(Color(0.34, 0.32, 0.28), 0.05, 0.80)
	CarFactory.add_box(parallel, Vector3(5.0, 0.12, SLOT_SPACING + 0.2), Vector3.ZERO, _make_side_asphalt())
	for x in [-2.55, 2.55]:
		CarFactory.add_box(parallel, Vector3(0.16, 0.18, SLOT_SPACING + 0.2), Vector3(x, 0.08, 0), concrete)
	CarFactory.add_box(parallel, Vector3(1.2, 0.10, SLOT_SPACING + 0.2), Vector3(side * 3.15, 0.02, 0), concrete)
	for local_z in [-4.0, 4.0]:
		CarFactory.add_box(parallel, Vector3(0.10, 0.025, 3.0), Vector3(0, 0.075, local_z), paint)
	var metal := CarFactory.make_material(Color(0.07, 0.075, 0.08), 0.70, 0.42)
	var lamp := CarFactory.make_material(Color(0.60, 0.65, 0.70), 0.10, 0.35, 0.30, "light")
	CarFactory.add_mesh(parallel, CarFactory.make_cylinder(0.06, 4.2, 8), metal, Vector3(side * 3.1, 2.1, 0))
	CarFactory.add_box(parallel, Vector3(0.70, 0.08, 0.08), Vector3(side * 2.75, 4.15, 0), metal)
	CarFactory.add_box(parallel, Vector3(0.30, 0.14, 0.20), Vector3(side * 2.45, 4.10, 0), lamp)
	_set_lod_recursive(container, 240.0)
	var slot_index := int(round(z / SLOT_SPACING))
	if slot_index % 8 == 0:
		var colors: Array[Color] = [Color(0.32, 0.38, 0.40), Color(0.42, 0.30, 0.22), Color(0.28, 0.34, 0.28)]
		var vehicle = AmbientVehicleScript.new()
		vehicle.body_color = colors[rng.randi_range(0, colors.size() - 1)]
		vehicle.travel_range = 5.0
		vehicle.speed = 0.55
		vehicle.phase = rng.randf_range(0.0, TAU)
		vehicle.set_meta("rural_vehicle", true)
		vehicle.position = Vector3(0, 0.02, 0)
		parallel.add_child(vehicle)
		_set_lod_recursive(vehicle, 140.0)
	var walk_root := Node3D.new()
	container.add_child(walk_root)
	track._place_on_road(walk_root, z, side * 27.2, -0.04)
	var walker = AmbientWalkerScript.new()
	walker.coat_color = Color(0.20, 0.24, 0.26).lightened(rng.randf_range(0.0, 0.15))
	walker.travel_range = 4.0
	walker.speed = 0.45
	walker.phase = rng.randf_range(0.0, TAU)
	walker.position = Vector3.ZERO
	walk_root.add_child(walker)
	_set_lod_recursive(walk_root, 140.0)


func _add_neon_tree(root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	root.add_child(tree)
	track._place_on_road(tree, z, lateral, -0.15)
	var trunk := CarFactory.make_material(Color(0.12, 0.08, 0.07), 0.0, 0.90)
	var crown_color := Color(0.08, 0.18, 0.14) if rng.randf() < 0.75 else PURPLE
	var crown_material := CarFactory.make_material(crown_color, 0.0, 0.92, 0.05)
	CarFactory.add_mesh(tree, CarFactory.make_cylinder(0.14, 2.2, 8), trunk, Vector3(0, 1.1, 0))
	var crown := SphereMesh.new()
	crown.radius = 1.25
	crown.height = 2.5
	crown.radial_segments = 10
	crown.rings = 5
	var main_crown := CarFactory.add_mesh(tree, crown, crown_material, Vector3(0, 2.9, 0))
	main_crown.scale = Vector3(1.0, 0.85, 1.0)
	var small_crown := CarFactory.add_mesh(tree, crown, crown_material, Vector3(0.65, 3.25, 0.20))
	small_crown.scale = Vector3(0.65, 0.65, 0.65)
	tree.set_meta("quality_lod_kind", "neon_tree")
	tree.set_meta("quality_lod_size", Vector3(1.25, 3.5, 1.25))
	tree.set_meta("quality_lod_material", trunk)
	tree.set_meta("quality_lod_secondary", crown_material)


func _build_industry(root: Node3D, z: float, rng: RandomNumberGenerator) -> void:
	var side := -1 if rng.randf() < 0.5 else 1
	var lateral: float = side * rng.randf_range(18.0, 25.0)
	var neon := _neon_color(rng)
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var body := CarFactory.make_material(Color(0.12, 0.11, 0.10), 0.45, 0.65)
	var dark := CarFactory.make_material(Color(0.045, 0.048, 0.050), 0.75, 0.42)
	var neon_material := CarFactory.make_material(neon, 0.25, 0.40, 0.35)
	CarFactory.add_box(group, Vector3(7, 5, 9), Vector3(-2, 2.5, 0), body)
	for y in [1.5, 4.0]:
		CarFactory.add_box(group, Vector3(0.12, 0.15, 8.0), Vector3(-2 - side * 3.55, y, 0), dark)
		for light_z in [-3.0, 0.0, 3.0]:
			CarFactory.add_box(group, Vector3(0.16, 0.18, 0.35), Vector3(-2 - side * 3.55, y, light_z), neon_material)
	for x in [4.0, 7.0]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(1.8, 5.0, 16), dark, Vector3(x, 2.5, 0))
		for y in [1.0, 3.0, 5.0]:
			CarFactory.add_mesh(group, CarFactory.make_cylinder(1.90, 0.14, 16), dark, Vector3(x, y, 0))
			CarFactory.add_box(group, Vector3(0.22, 0.16, 0.12), Vector3(x, y, -1.85), neon_material)
	CarFactory.add_box(group, Vector3(9.0, 0.25, 0.25), Vector3(2.0, 4.2, 0), dark)
	for light_x in [-2.0, 2.0, 6.0]:
		CarFactory.add_box(group, Vector3(0.25, 0.18, 0.12), Vector3(light_x, 4.2, -0.18), neon_material)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.55, 10.0, 12), dark, Vector3(-4.0, 8.0, -3.0))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.65, 0.45, 12), neon_material, Vector3(-4.0, 13.0, -3.0))
	group.set_meta("quality_lod_kind", "factory")
	group.set_meta("quality_lod_size", Vector3(9.0, 13.0, 9.0))
	group.set_meta("quality_lod_material", body)
	group.set_meta("quality_lod_secondary", dark)
	group.set_meta("quality_lod_offset", Vector3(-2.0, 0.0, 0.0))
	if rng.randf() < 0.70:
		_add_auxiliary_tank(root, z + rng.randf_range(-5.0, 5.0), -side * 16.0, rng)
	var slot_index := int(round(z / SLOT_SPACING))
	var depth_side := -1 if slot_index % 2 == 0 else 1
	if slot_index % 2 == 0:
		_add_industrial_backdrop(root, z + rng.randf_range(-5.0, 5.0), depth_side, slot_index % 4 == 0, rng)
	if slot_index % 4 == 0:
		_add_industrial_side_road(root, z, depth_side, rng)
	if slot_index % 4 == 0:
		var sign_side := -1 if rng.randf() < 0.5 else 1
		var billboard = BillboardScript.new()
		billboard.track = track
		billboard.road_z = z + rng.randf_range(-4.0, 4.0)
		billboard.lateral = sign_side * rng.randf_range(52.0, 62.0)
		billboard.seed_value = rng.randi()
		billboard.industrial = true
		root.add_child(billboard)
		_set_lod_recursive(billboard, 240.0)
	if slot_index % 3 == 0:
		WildDecor.add_cooling_tower(track, root, z + 6.0, -side * 22.0, rng)
	if slot_index % 4 == 0:
		WildDecor.add_pipe_bridge(track, root, z, rng)


func _add_auxiliary_tank(root: Node3D, z: float, lateral: float, rng: RandomNumberGenerator) -> void:
	var group := Node3D.new()
	root.add_child(group)
	track._place_on_road(group, z, lateral, -0.15)
	var metal := CarFactory.make_material(Color(0.08, 0.09, 0.12), 0.75, 0.32)
	var neon := CarFactory.make_material(AMBER, 0.25, 0.40, 0.35)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(1.5, 4.0, 16), metal, Vector3(0, 2.0, 0))
	for y in [0.8, 2.4, 3.8]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(1.58, 0.12, 16), metal, Vector3(0, y, 0))
	CarFactory.add_box(group, Vector3(0.20, 0.16, 0.12), Vector3(0, 2.4, -1.50), neon)


func _add_industrial_backdrop(root: Node3D, z: float, side: int, with_driveway: bool, rng: RandomNumberGenerator) -> void:
	var width := rng.randf_range(8.0, 12.0)
	var depth := rng.randf_range(8.0, 12.0)
	var height := rng.randf_range(8.0, 16.0)
	var lateral_abs := rng.randf_range(44.0, 58.0)
	var group := Node3D.new()
	group.set_meta("industrial_backdrop", true)
	root.add_child(group)
	track._place_on_road(group, z, side * lateral_abs, -0.15)
	var body := CarFactory.make_material(Color(0.09, 0.095, 0.10), 0.35, 0.70)
	var dark := CarFactory.make_material(Color(0.040, 0.045, 0.048), 0.70, 0.45)
	var concrete := CarFactory.make_material(Color(0.11, 0.11, 0.105), 0.05, 0.92)
	var amber := CarFactory.make_material(AMBER, 0.20, 0.40, 0.35)
	CarFactory.add_box(group, Vector3(width + 3.0, 0.16, depth + 3.0), Vector3(0, 0.08, 0), concrete)
	CarFactory.add_box(group, Vector3(width, height, depth), Vector3(0, height * 0.5, 0), body)
	for roof_side in [-1, 1]:
		CarFactory.add_box(group, Vector3(width * 0.55, 0.18, depth + 0.6), Vector3(roof_side * width * 0.25, height + 0.35, 0), dark, Vector3(0, 0, roof_side * 0.16))
	var chimney_height := rng.randf_range(4.0, 7.0)
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.45, chimney_height, 12), dark, Vector3(width * 0.28, height + chimney_height * 0.5, -depth * 0.25))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.52, 0.25, 12), amber, Vector3(width * 0.28, height + chimney_height, -depth * 0.25))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(1.8, 4.0, 16), dark, Vector3(-width * 0.32, 2.0, depth * 0.28))
	for y in [1.0, 3.0]:
		CarFactory.add_mesh(group, CarFactory.make_cylinder(1.86, 0.10, 16), body, Vector3(-width * 0.32, y, depth * 0.28))
	CarFactory.add_mesh(group, CarFactory.make_cylinder(0.10, height, 8), dark, Vector3(-side * (width * 0.5 + 0.15), height * 0.5, depth * 0.20))

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rows := maxi(2, int(height / 3.0))
	var columns := maxi(2, int(depth / 2.5))
	for row in range(rows):
		for column in range(columns):
			var y := (float(row) + 0.5) * height / float(rows)
			var local_z := -depth * 0.5 + (float(column) + 0.5) * depth / float(columns)
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(-side * (width * 0.5 + 0.045), y, local_z)))
			colors.append(Color(0.32, 0.34, 0.36) if rng.randf() < 0.22 else Color(0.035, 0.045, 0.050))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = CarFactory.make_box(Vector3(0.055, 0.38, 0.75))
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
		multi.set_instance_color(index, colors[index])
	var window_material := CarFactory.make_material(Color.WHITE, 0.20, 0.38)
	window_material.vertex_color_use_as_albedo = true
	var windows := MultiMeshInstance3D.new()
	windows.multimesh = multi
	windows.material_override = window_material
	windows.set_meta("industrial_windows", true)
	group.add_child(windows)
	_set_lod_recursive(group, 220.0)
	Greebles.add_building(group, width, depth, height, side, int(z * 23.0 + width * 97.0 + depth * 29.0 + height * 13.0 + side * 31.0))
	group.set_meta("quality_lod_kind", "factory")
	group.set_meta("quality_lod_size", Vector3(width, height + chimney_height, depth))
	group.set_meta("quality_lod_material", body)
	group.set_meta("quality_lod_secondary", dark)
	if with_driveway:
		var inner_edge := lateral_abs - width * 0.5
		var road_edge := 35.0
		var length := maxf(2.0, inner_edge - road_edge)
		var center := (inner_edge + road_edge) * 0.5
		var driveway := Node3D.new()
		driveway.set_meta("driveway", true)
		root.add_child(driveway)
		track._place_on_road(driveway, z, side * center, -0.11)
		CarFactory.add_box(driveway, Vector3(length, 0.10, 4.0), Vector3.ZERO, _make_side_asphalt())
		_set_lod_recursive(driveway, 240.0)


func _add_industrial_side_road(root: Node3D, z: float, side: int, rng: RandomNumberGenerator) -> void:
	var container := Node3D.new()
	container.set_meta("decorative_road", true)
	container.set_meta("industrial_road", true)
	root.add_child(container)
	var parallel := Node3D.new()
	container.add_child(parallel)
	track._place_on_road(parallel, z, side * 32.0, -0.12)
	var concrete := CarFactory.make_material(Color(0.12, 0.12, 0.115), 0.05, 0.90)
	var metal := CarFactory.make_material(Color(0.07, 0.075, 0.08), 0.75, 0.40)
	var paint := CarFactory.make_material(Color(0.38, 0.32, 0.22), 0.05, 0.78)
	CarFactory.add_box(parallel, Vector3(6.0, 0.12, SLOT_SPACING + 0.2), Vector3.ZERO, _make_side_asphalt())
	for x in [-3.05, 3.05]:
		CarFactory.add_box(parallel, Vector3(0.16, 0.18, SLOT_SPACING + 0.2), Vector3(x, 0.08, 0), concrete)
	for local_z in [-4.0, 4.0]:
		CarFactory.add_box(parallel, Vector3(0.10, 0.025, 3.0), Vector3(0, 0.075, local_z), paint)
	for local_z in [-5.0, 5.0]:
		CarFactory.add_box(parallel, Vector3(0.10, 0.85, 0.10), Vector3(side * 3.25, 0.425, local_z), metal)
	CarFactory.add_box(parallel, Vector3(0.10, 0.10, SLOT_SPACING + 0.2), Vector3(side * 3.25, 0.85, 0), metal)
	var lamp := CarFactory.make_material(Color(0.58, 0.63, 0.68), 0.10, 0.35, 0.30, "light")
	CarFactory.add_mesh(parallel, CarFactory.make_cylinder(0.07, 5.5, 8), metal, Vector3(side * 3.8, 2.75, 0))
	CarFactory.add_box(parallel, Vector3(0.80, 0.08, 0.08), Vector3(side * 3.40, 5.45, 0), metal)
	CarFactory.add_box(parallel, Vector3(0.32, 0.16, 0.22), Vector3(side * 3.05, 5.40, 0), lamp)
	_set_lod_recursive(container, 240.0)
	var slot_index := int(round(z / SLOT_SPACING))
	if slot_index % 8 == 0:
		var colors: Array[Color] = [Color(0.28, 0.32, 0.35), Color(0.42, 0.32, 0.20), Color(0.30, 0.36, 0.32)]
		var vehicle = AmbientVehicleScript.new()
		vehicle.body_color = colors[rng.randi_range(0, colors.size() - 1)]
		vehicle.travel_range = 5.5
		vehicle.speed = 0.80
		vehicle.phase = rng.randf_range(0.0, TAU)
		vehicle.set_meta("industrial_vehicle", true)
		vehicle.position = Vector3(0, 0.02, 0)
		parallel.add_child(vehicle)
		_set_lod_recursive(vehicle, 140.0)
	if posmod(slot_index, 8) == 4:
		var drone_root := Node3D.new()
		container.add_child(drone_root)
		track._place_on_road(drone_root, z, side * rng.randf_range(26.0, 30.0), rng.randf_range(7.0, 10.0))
		var drone = AmbientDroneScript.new()
		drone.phase = rng.randf_range(0.0, TAU)
		drone.position = Vector3.ZERO
		drone_root.add_child(drone)
		_set_lod_recursive(drone_root, 180.0)


func _build_lake(root: Node3D, z: float, travel: float, rng: RandomNumberGenerator) -> void:
	var center: Vector3 = track.road_center(z)
	var forward: Vector3 = track.road_forward(z)
	var level := _water_level(travel)
	var water_root := Node3D.new()
	root.add_child(water_root)
	water_root.position = Vector3(center.x, level, z)
	water_root.look_at(water_root.position + Vector3(forward.x, 0, forward.z), Vector3.UP)
	var water := CarFactory.make_material(Color(0.060, 0.110, 0.120), 0.75, 0.22, 0.15)
	var grid := CarFactory.make_material(Color(0.08, 0.12, 0.12), 0.30, 0.45)
	CarFactory.add_box(water_root, Vector3(150, 0.08, SLOT_SPACING + 0.6), Vector3.ZERO, water)
	for x in [-30.0, -15.0, 15.0, 30.0]:
		CarFactory.add_box(water_root, Vector3(0.06, 0.03, SLOT_SPACING + 0.6), Vector3(x, 0.06, 0), grid)
	for local_z in [-8.0, 8.0]:
		CarFactory.add_box(water_root, Vector3(150, 0.03, 0.06), Vector3(0, 0.06, local_z), grid)

	var slot_index := int(round(z / SLOT_SPACING))
	if slot_index % 2 != 0:
		var buoy_material := CarFactory.make_material(_neon_color(rng), 0.2, 0.30, 0.65)
		for x in [-10.0, 10.0]:
			CarFactory.add_mesh(water_root, CarFactory.make_cylinder(0.22, 0.7, 8), buoy_material, Vector3(x, 0.40, 0))

	if not WorldStyle.is_bridge_travel(travel):
		return
	for side in [-1, 1]:
		var rail := Node3D.new()
		root.add_child(rail)
		track._place_on_road(rail, z, side * (ROAD_WIDTH * 0.5 + 0.35), 0.05)
		var metal := CarFactory.make_material(Color(0.075, 0.085, 0.11), 0.85, 0.28)
		var neon := CarFactory.make_material(CYAN if side < 0 else PINK, 0.25, 0.30, 0.40)
		var lamp := CarFactory.make_material(Color(0.55, 0.62, 0.68), 0.1, 0.30, 0.35, "light")
		for local_z in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			CarFactory.add_box(rail, Vector3(0.12, 1.1, 0.12), Vector3(0, 0.55, local_z), metal)
			if local_z == -6.0 or local_z == 6.0:
				CarFactory.add_box(rail, Vector3(0.28, 0.18, 0.28), Vector3(0, 1.15, local_z), lamp)
		CarFactory.add_box(rail, Vector3(0.14, 0.14, SLOT_SPACING + 0.4), Vector3(0, 1.1, 0), metal)
		CarFactory.add_box(rail, Vector3(0.05, 0.05, SLOT_SPACING + 0.4), Vector3(0, 1.18, 0), neon)

	if slot_index % 2 == 0:
		var right := forward.cross(Vector3.UP).normalized()
		var flat_right := Vector3(right.x, 0, right.z).normalized()
		var pillar_height := maxf(0.5, center.y - level - 0.1)
		var concrete := CarFactory.make_material(Color(0.09, 0.10, 0.13), 0.10, 0.82)
		var light := CarFactory.make_material(PURPLE, 0.2, 0.30, 0.45)
		for side in [-1, 1]:
			var pillar_position: Vector3 = center + flat_right * side * 4.5
			pillar_position.y = (center.y + level) * 0.5 - 0.25
			CarFactory.add_box(root, Vector3(0.65, pillar_height, 0.65), pillar_position, concrete)
			CarFactory.add_box(root, Vector3(0.70, 0.12, 0.70), Vector3(pillar_position.x, level + 0.3, pillar_position.z), light)

	if slot_index % 4 == 0:
		var gate := Node3D.new()
		root.add_child(gate)
		track._place_on_road(gate, z, 0.0, 0.0)
		var metal := CarFactory.make_material(Color(0.065, 0.075, 0.10), 0.85, 0.28)
		var neon := CarFactory.make_material(AMBER, 0.25, 0.40, 0.35)
		for side in [-1, 1]:
			CarFactory.add_box(gate, Vector3(0.75, 0.35, 0.75), Vector3(side * 6.9, 0.175, 0), metal)
			CarFactory.add_box(gate, Vector3(0.34, LAKE_GATE_HEIGHT, 0.34), Vector3(side * 6.9, LAKE_GATE_HEIGHT * 0.5, 0), metal)
		# Treillis ajouré surélevé : aucune poutre pleine ne peut masquer la caméra.
		CarFactory.add_box(gate, Vector3(14.0, 0.16, 0.22), Vector3(0, LAKE_GATE_HEIGHT - 0.40, 0), metal)
		CarFactory.add_box(gate, Vector3(14.0, 0.16, 0.22), Vector3(0, LAKE_GATE_HEIGHT + 0.25, 0), metal)
		for index in range(8):
			var x_start := -6.9 + index * 1.725
			var x_end := x_start + 1.725
			var y_start := LAKE_GATE_HEIGHT - 0.40 if index % 2 == 0 else LAKE_GATE_HEIGHT + 0.25
			var y_end := LAKE_GATE_HEIGHT + 0.25 if index % 2 == 0 else LAKE_GATE_HEIGHT - 0.40
			_add_cable(gate, Vector3(x_start, y_start, 0), Vector3(x_end, y_end, 0), metal, 0.055, 220.0)
		for light_x in [-5.2, 0.0, 5.2]:
			CarFactory.add_box(gate, Vector3(0.22, 0.14, 0.12), Vector3(light_x, LAKE_GATE_HEIGHT - 0.48, 0.18), neon)
		var cable_material := CarFactory.make_material(Color(0.18, 0.20, 0.22), 0.85, 0.35)
		for side in [-1, 1]:
			for local_z in [-6.0, 6.0]:
				_add_cable(gate, Vector3(side * 6.9, LAKE_GATE_HEIGHT + 0.15, 0), Vector3(side * 6.9, 1.1, local_z), cable_material)


func _add_cable(parent: Node3D, start: Vector3, end: Vector3, material: Material, radius: float = 0.035, lod_end: float = 140.0) -> void:
	var direction := end - start
	var length := direction.length()
	if length < 0.01:
		return
	var cable := CarFactory.add_mesh(parent, CarFactory.make_cylinder(radius, length, 6), material, (start + end) * 0.5)
	cable.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	cable.set_meta("lod_end", lod_end)


func _water_level(travel: float) -> float:
	var zone_key := int(WorldStyle.zone_start_travel(travel))
	if water_levels.has(zone_key):
		return float(water_levels[zone_key])
	var zone_start := float(zone_key) * WorldStyle.ZONE_LENGTH
	var minimum := INF
	for index in range(19):
		var sample_travel := zone_start + index * 20.0
		var center: Vector3 = track.road_center(start_z - sample_travel)
		minimum = minf(minimum, center.y)
	var level := minimum - 1.5
	water_levels[zone_key] = level
	return level
