extends Node3D
class_name EtherWorld

signal shard_collected(region_id: int)

const NPC_SCRIPT = preload("res://scripts/npc.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic.gd")
const REGION_NAMES: Array[String] = ["مملكة النور", "قمم التنين", "بحر البلور", "غابة الأرواح", "صحراء الرماد", "أرخبيل السماء", "مدينة الأثير"]
const REGION_STORIES: Array[String] = [
	"أبراج ذهبية تحرس الطريق إلى شجرة الأثير القديمة.",
	"قمم جليدية تخفي آثار تنينٍ منسي.",
	"بلورات زرقاء تضيء أعماق البحر.",
	"أرواح الغابة تحرس أسرار الشجرة العظيمة.",
	"معبد مدفون ينتظر من يكتشف بابه.",
	"جزر معلقة تتصل بجسور من الضوء.",
	"العاصمة التي تتلاقى فيها طرق الأقاليم السبعة."
]
const REGION_POSITIONS: Array[Vector3] = [
	Vector3(-250, 0, -165), Vector3(0, 0, -325), Vector3(315, 0, -80),
	Vector3(-325, 0, 95), Vector3(70, 0, 305), Vector3(325, 0, 265), Vector3(0, 0, 0)
]
const REGION_COLORS: Array[Color] = [
	Color(0.72, 0.62, 0.32), Color(0.55, 0.68, 0.82), Color(0.20, 0.72, 0.90),
	Color(0.18, 0.56, 0.34), Color(0.72, 0.45, 0.24), Color(0.53, 0.42, 0.82),
	Color(0.30, 0.55, 0.78)
]

var _shards: Array[Area3D] = []
var _npcs: Array[EtherNPC] = []
var _wind_time: float = 0.0
var _foliage_nodes: Array[MeshInstance3D] = []
var _foliage_base_rotations: Array[Vector3] = []

func _ready() -> void:
	randomize()
	var imported_world := get_node_or_null("WorldModel") as Node3D
	var use_imported_art := imported_world != null and imported_world.visible
	if use_imported_art:
		# The GLB already contains the ocean, islands, landmarks and city.
		# Keep only gameplay collision here; do not draw a second copy.
		var giant_plaza := imported_world.find_child("Citadel_Plaza", true, false) as MeshInstance3D
		if giant_plaza:
			giant_plaza.visible = false
		var imported_ocean := imported_world.find_child("Abyssal_Ocean", true, false) as MeshInstance3D
		if imported_ocean:
			_setup_imported_ocean(imported_ocean)
		_collect_wind_foliage(imported_world)
		_build_region_islands(false)
		_build_bridges(false)
	else:
		_build_ocean()
		_build_region_islands(true)
		_build_bridges(true)
		_build_region_landmarks()
		_build_city()
		_build_biome_details()
	_build_npcs()
	_build_city_traffic()
	_build_shards()

func _process(delta: float) -> void:
	_wind_time += delta
	var gust := 0.55 + 0.25 * sin(_wind_time * 0.31) + 0.12 * sin(_wind_time * 0.83)
	for index in range(_foliage_nodes.size()):
		var foliage := _foliage_nodes[index]
		if is_instance_valid(foliage):
			var base_rotation: Vector3 = _foliage_base_rotations[index]
			foliage.rotation.z = base_rotation.z + sin(_wind_time * 0.72 + float(index) * 0.63) * 0.025 + gust * 0.018

func _setup_imported_ocean(ocean: MeshInstance3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode depth_draw_opaque, cull_back;
uniform vec4 deep_color : source_color = vec4(0.015, 0.10, 0.20, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.035, 0.38, 0.52, 1.0);
uniform float wave_height = 0.55;
void vertex() {
	float phase_a = VERTEX.x * 0.024 + TIME * 1.05;
	float phase_b = VERTEX.z * 0.031 - TIME * 0.82;
	float phase_c = (VERTEX.x + VERTEX.z) * 0.047 + TIME * 1.42;
	float wave_a = sin(phase_a) * 0.62;
	float wave_b = cos(phase_b) * 0.38;
	float wave_c = sin(phase_c) * 0.18;
	VERTEX.y += (wave_a + wave_b + wave_c) * wave_height;
	float slope_x = 0.62 * 0.024 * cos(phase_a) + 0.18 * 0.047 * cos(phase_c);
	float slope_z = -0.38 * 0.031 * sin(phase_b) + 0.18 * 0.047 * cos(phase_c);
	NORMAL = normalize(vec3(-slope_x, 1.0, -slope_z));
}
void fragment() {
	float ripple = sin(UV.x * 135.0 + TIME * 1.8) * cos(UV.y * 110.0 - TIME * 1.45);
	float crest = smoothstep(0.35, 0.9, ripple);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, 0.24 + crest * 0.25);
	METALLIC = 0.18;
	ROUGHNESS = 0.16;
	SPECULAR = 0.85;
	EMISSION = shallow_color.rgb * crest * 0.055;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	ocean.material_override = material

func _collect_wind_foliage(root: Node) -> void:
	_foliage_nodes.clear()
	_foliage_base_rotations.clear()
	for pattern in ["*Canopy*", "SpiritCrown_*"]:
		for node in root.find_children(pattern, "MeshInstance3D", true, false):
			var foliage := node as MeshInstance3D
			if foliage and not _foliage_nodes.has(foliage):
				_foliage_nodes.append(foliage)
				_foliage_base_rotations.append(foliage.rotation)

func get_surface_conditions(point: Vector3) -> Dictionary:
	var on_land := false
	for index in range(REGION_POSITIONS.size()):
		var radius_x := 150.0 if index == 6 else 165.0
		var radius_z := 145.0 if index == 6 else 138.0
		var offset := point - REGION_POSITIONS[index]
		var normalized_x := offset.x / radius_x
		var normalized_z := offset.z / radius_z
		if normalized_x * normalized_x + normalized_z * normalized_z < 0.94:
			on_land = true
			break
	var wind_angle := 0.34 + sin(_wind_time * 0.11) * 0.32
	var strength := 0.55 + 0.25 * sin(_wind_time * 0.31) + 0.12 * sin(_wind_time * 0.83)
	return {
		"in_water": not on_land,
		"wind": Vector3(cos(wind_angle), 0.0, sin(wind_angle)),
		"wind_strength": strength
	}

func _build_ocean() -> void:
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1500, 1300)
	ocean.mesh = plane
	ocean.position.y = -7.0
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec4 deep_color : source_color = vec4(0.015, 0.12, 0.22, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.04, 0.34, 0.48, 1.0);
uniform float wave_scale = 0.045;
uniform float wave_speed = 0.18;
void fragment() {
	float w1 = sin(UV.x * 90.0 + TIME * wave_speed) * cos(UV.y * 74.0 - TIME * wave_speed * 0.8);
	float w2 = sin((UV.x + UV.y) * 150.0 + TIME * wave_speed * 1.4);
	float crest = smoothstep(0.35, 0.95, w1 * 0.55 + w2 * 0.45);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, crest * 0.34 + 0.12);
	METALLIC = 0.28;
	ROUGHNESS = 0.22;
	EMISSION = shallow_color.rgb * crest * 0.10;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	ocean.material_override = material
	add_child(ocean)

func _build_region_islands(build_visuals: bool = true) -> void:
	for index in range(REGION_POSITIONS.size()):
		var radius := 150.0 if index == 6 else 132.0
		var island_position: Vector3 = REGION_POSITIONS[index] + Vector3(0, -5.0, 0)
		if build_visuals:
			var island := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = radius
			mesh.bottom_radius = radius + 13.0
			mesh.height = 10.0
			mesh.radial_segments = 96
			island.mesh = mesh
			island.position = island_position
			var material := StandardMaterial3D.new()
			material.albedo_color = REGION_COLORS[index].darkened(0.12)
			material.roughness = 0.94
			island.material_override = material
			island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(island)

		var body := StaticBody3D.new()
		body.position = island_position
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = 10.0
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

		if build_visuals:
			var label := Label3D.new()
			label.text = REGION_NAMES[index]
			label.font_size = 42
			label.outline_size = 8
			label.modulate = Color(0.9, 0.96, 1.0)
			label.position = REGION_POSITIONS[index] + Vector3(0, 34, 0)
			add_child(label)

func _build_bridges(build_visuals: bool = true) -> void:
	for index in range(6):
		var start := REGION_POSITIONS[6] + Vector3(0, 1.0, 0)
		var finish := REGION_POSITIONS[index] + Vector3(0, 1.0, 0)
		var delta := finish - start
		var length := delta.length()
		var segments := int(length / 12.0)
		for segment in range(segments):
			var t := (float(segment) + 0.5) / float(maxi(segments, 1))
			var point := start.lerp(finish, t)
			point.y += sin(t * PI) * 3.5
			var bridge_rotation := atan2(delta.x, delta.z)
			var bridge_size := Vector3(8.5, 1.0, 11.5)
			if build_visuals:
				var slab := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = bridge_size
				slab.mesh = mesh
				slab.position = point
				slab.rotation.y = bridge_rotation
				slab.material_override = _material(Color(0.32, 0.48, 0.62))
				add_child(slab)
			var bridge_body := StaticBody3D.new()
			bridge_body.position = point
			bridge_body.rotation.y = bridge_rotation
			var bridge_collision := CollisionShape3D.new()
			var bridge_shape := BoxShape3D.new()
			bridge_shape.size = bridge_size
			bridge_collision.shape = bridge_shape
			bridge_body.add_child(bridge_collision)
			add_child(bridge_body)
			if build_visuals:
				var glow := MeshInstance3D.new()
				var strip := BoxMesh.new()
				strip.size = Vector3(0.16, 0.12, 10.0)
				glow.mesh = strip
				glow.position = point + Vector3(0, 0.62, 0)
				glow.rotation.y = bridge_rotation
				glow.material_override = _material(Color(0.22, 0.72, 0.95), true)
				add_child(glow)

func _build_region_landmarks() -> void:
	for index in range(REGION_POSITIONS.size()):
		var center: Vector3 = REGION_POSITIONS[index]
		match index:
			0: _build_castle(center)
			1: _build_mountains(center)
			2: _build_crystal_spires(center)
			3: _build_spirit_tree(center)
			4: _build_desert_temple(center)
			5: _build_sky_islets(center)
			6: _build_ether_city_landmark(center)

func _build_castle(center: Vector3) -> void:
	_add_box(center + Vector3(0, 5, 0), Vector3(38, 15, 34), Color(0.72, 0.61, 0.39))
	for offset in [Vector3(-25, 0, -22), Vector3(25, 0, -22), Vector3(-25, 0, 22), Vector3(25, 0, 22)]:
		_add_tower(center + offset, 35.0, Color(0.88, 0.75, 0.46), 6.5)
	_add_tower(center + Vector3(0, 0, -2), 52.0, Color(0.92, 0.80, 0.56), 9.0)
	_add_box(center + Vector3(0, 2, 22), Vector3(12, 5, 2), Color(0.25, 0.23, 0.20))

func _build_mountains(center: Vector3) -> void:
	for i in range(23):
		var angle := float(i) * 2.399
		var radius := 28.0 + float(i % 5) * 16.0
		var offset := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		var height := 38.0 + float(i % 6) * 13.0
		_add_cone(center + offset + Vector3(0, height * 0.5, 0), 18.0 + float(i % 4) * 4.5, height, Color(0.38, 0.49, 0.62))
		_add_cone(center + offset + Vector3(0, height + 7.0, 0), 8.0 + float(i % 3), 18.0, Color(0.84, 0.91, 0.97))
	for i in range(16):
		var angle := float(i) * TAU / 16.0
		_add_crystal(center + Vector3(cos(angle) * 64.0, 9.0, sin(angle) * 64.0), 3.0, 11.0, Color(0.48, 0.78, 0.94))

func _build_crystal_spires(center: Vector3) -> void:
	for i in range(34):
		var angle := float(i) * TAU / 34.0
		var radius := 22.0 + float(i % 5) * 12.0
		var point := center + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		var height := 12.0 + float(i % 7) * 5.0
		_add_crystal(point + Vector3(0, height * 0.5, 0), 4.0 + float(i % 3), height, Color(0.24, 0.82, 1.0))
	_add_tower(center + Vector3(0, 0, 0), 34.0, Color(0.25, 0.67, 0.82), 5.0)

func _build_spirit_tree(center: Vector3) -> void:
	_add_cylinder(center + Vector3(0, 24, 0), 6.5, 48.0, Color(0.27, 0.20, 0.13))
	for i in range(9):
		var angle := float(i) * TAU / 9.0
		var branch := center + Vector3(cos(angle) * 15.0, 34.0 + float(i % 3) * 4.0, sin(angle) * 15.0)
		_add_cylinder(branch, 2.0, 27.0, Color(0.31, 0.23, 0.16))
	for i in range(23):
		var angle := float(i) * TAU / 23.0
		var radius := 7.0 + float(i % 4) * 8.0
		var leaf := _add_sphere(center + Vector3(cos(angle) * radius, 48.0 + float(i % 5) * 6.0, sin(angle) * radius), 12.0 + float(i % 3) * 2.0, Color(0.10, 0.40 + float(i % 3) * 0.08, 0.22), true)
		leaf.scale = Vector3(1.15, 0.80, 1.15)

func _build_desert_temple(center: Vector3) -> void:
	for i in range(6):
		var size := 60.0 - float(i) * 8.0
		_add_box(center + Vector3(0, 3.5 + float(i) * 6.5, 0), Vector3(size, 7.0, size * 0.78), Color(0.63 + float(i) * 0.035, 0.43, 0.25))
	for offset in [Vector3(-43, 0, -38), Vector3(43, 0, -38), Vector3(-43, 0, 38), Vector3(43, 0, 38)]:
		_add_tower(center + offset, 31.0, Color(0.78, 0.58, 0.34), 5.5)
	for i in range(24):
		var angle := float(i) * TAU / 24.0
		_add_sphere(center + Vector3(cos(angle) * (74.0 + float(i % 3) * 8.0), 2.0, sin(angle) * (74.0 + float(i % 3) * 8.0)), 2.5 + float(i % 4), Color(0.61, 0.43, 0.28))

func _build_sky_islets(center: Vector3) -> void:
	for i in range(17):
		var angle := float(i) * 2.399
		var radius := 22.0 + float(i % 5) * 13.0
		var point := center + Vector3(cos(angle) * radius, 34.0 + float(i % 4) * 11.0, sin(angle) * radius)
		var island := _add_sphere(point, 10.0 + float(i % 3) * 3.0, Color(0.32, 0.29, 0.52))
		island.scale = Vector3(1.55, 0.58, 1.18)
		_add_cone(point + Vector3(0, 15, 0), 4.0, 24.0, Color(0.70, 0.63, 0.95))
		var rune := _add_sphere(point + Vector3(0, 5, 0), 2.2, Color(0.68, 0.54, 1.0), true)
		rune.scale = Vector3(1.0, 0.4, 1.0)

func _build_ether_city_landmark(center: Vector3) -> void:
	_add_cylinder(center + Vector3(0, 1, 0), 18.0, 2.0, Color(0.25, 0.39, 0.60))
	_add_tower(center + Vector3(0, 0, 0), 88.0, Color(0.42, 0.59, 0.79), 13.0)
	for i in range(18):
		var angle := float(i) * TAU / 18.0
		var radius := 55.0
		_add_tower(center + Vector3(cos(angle) * radius, 0, sin(angle) * radius), 23.0 + float(i % 4) * 6.0, Color(0.31, 0.43, 0.65), 5.5)

func _build_city() -> void:
	var center := REGION_POSITIONS[6]
	_add_box(center + Vector3(0, 0.25, 0), Vector3(104, 0.5, 104), Color(0.24, 0.30, 0.43))
	_add_road(center + Vector3(0, 0.65, 0), Vector3(14, 0.18, 240))
	_add_road(center + Vector3(0, 0.66, 0), Vector3(240, 0.18, 14))
	_add_road(center + Vector3(0, 0.68, 0), Vector3(174, 0.18, 10))
	_add_road(center + Vector3(0, 0.69, 0), Vector3(10, 0.18, 174))
	for side: float in [-1.0, 1.0]:
		for row in range(4):
			for column in range(4):
				var x: float = side * (34.0 + float(column) * 19.0)
				var z: float = side * (34.0 + float(row) * 19.0)
				if Vector2(x, z).length() < 50.0:
					continue
				var height := 10.0 + float((row * 3 + column * 5) % 6) * 4.0
				var tint: Color = [Color(0.26, 0.34, 0.49), Color(0.39, 0.32, 0.48), Color(0.32, 0.43, 0.53)][(row + column) % 3]
				_build_city_house(center + Vector3(x, 0, z), Vector3(11.5, height, 11.5), tint)
	_build_market(center + Vector3(-55, 0, -10))
	_build_fountain(center + Vector3(0, 0, 43))
	_build_lampposts(center)
	_build_city_gardens(center)

func _build_city_house(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var building := _add_box(at + Vector3(0, dimensions.y * 0.5, 0), dimensions, tint)
	var roof := _add_cone(at + Vector3(0, dimensions.y + 2.2, 0), maxf(dimensions.x, dimensions.z) * 0.72, 4.4, tint.lightened(0.19))
	_add_box(at + Vector3(0, 1.3, dimensions.z * 0.505), Vector3(2.1, 2.6, 0.18), Color(0.10, 0.09, 0.13))
	for floor_index in range(int(dimensions.y / 3.8)):
		for side in [-1.0, 1.0]:
			var window := _add_box(at + Vector3(side * dimensions.x * 0.28, 2.8 + float(floor_index) * 3.8, dimensions.z * 0.51), Vector3(1.55, 1.4, 0.22), Color(0.30, 0.75, 0.91))
			window.material_override = _material(Color(0.25, 0.70, 0.92), true)
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, dimensions.y * 0.5, 0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	_add_box(at + Vector3(0, dimensions.y + 0.5, 0), Vector3(dimensions.x + 0.9, 0.55, dimensions.z + 0.9), tint.darkened(0.18))

func _add_road(position: Vector3, size: Vector3) -> void:
	_add_box(position, size, Color(0.12, 0.16, 0.23))

func _build_market(at: Vector3) -> void:
	for i in range(5):
		var x := at.x + float(i) * 9.0
		_add_box(Vector3(x, 1.0, at.z), Vector3(6.5, 2.0, 5.0), [Color(0.48,0.28,0.19),Color(0.20,0.34,0.48),Color(0.36,0.40,0.25)][i%3])
		_add_box(Vector3(x, 3.2, at.z), Vector3(7.0, 0.24, 6.0), [Color(0.78,0.37,0.18),Color(0.18,0.56,0.71),Color(0.76,0.63,0.34)][i%3])
		for side in [-1.0, 1.0]:
			_add_cylinder(Vector3(x + side * 2.7, 1.8, at.z), 0.12, 3.3, Color(0.32,0.24,0.17))
		for item in range(3):
			_add_sphere(Vector3(x - 1.8 + float(item) * 1.7, 2.35, at.z + 0.2), 0.38, [Color(0.85,0.31,0.16),Color(0.92,0.73,0.24),Color(0.24,0.72,0.54)][item])

func _build_fountain(at: Vector3) -> void:
	_add_cylinder(at + Vector3(0, 0.3, 0), 7.0, 0.6, Color(0.43,0.52,0.63))
	_add_cylinder(at + Vector3(0, 1.3, 0), 2.0, 2.0, Color(0.49,0.63,0.72))
	var water := _add_sphere(at + Vector3(0, 1.85, 0), 1.2, Color(0.23,0.78,0.94), true)
	water.scale = Vector3(0.65, 1.3, 0.65)

func _build_lampposts(center: Vector3) -> void:
	for i in range(24):
		var angle := float(i) * TAU / 24.0
		var point := center + Vector3(cos(angle) * 91.0, 0, sin(angle) * 91.0)
		_add_cylinder(point + Vector3(0, 4, 0), 0.22, 8.0, Color(0.22,0.26,0.36))
		var lantern := _add_sphere(point + Vector3(0, 8.4, 0), 0.58, Color(0.56,0.85,1.0), true)
		lantern.scale = Vector3(0.8,1.2,0.8)
		var light := OmniLight3D.new()
		light.light_color = Color(0.48,0.78,1.0)
		light.light_energy = 0.75
		light.omni_range = 9.0
		light.position = point + Vector3(0,8.5,0)
		add_child(light)

func _build_city_gardens(center: Vector3) -> void:
	for i in range(42):
		var angle := float(i) * 2.399
		var radius := 76.0 + float(i % 4) * 7.0
		var point := center + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		_add_cylinder(point + Vector3(0, 1.1, 0), 0.28, 2.2, Color(0.34,0.22,0.14))
		_add_sphere(point + Vector3(0, 3.2, 0), 2.0 + float(i % 3) * 0.45, [Color(0.14,0.39,0.26),Color(0.18,0.48,0.31),Color(0.28,0.49,0.34)][i%3])

func _build_biome_details() -> void:
	var forest := REGION_POSITIONS[3]
	for i in range(118):
		var angle := float(i) * 2.399
		var radius := 24.0 + float(i % 11) * 8.0
		var point := forest + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		_add_cylinder(point + Vector3(0, 3.5, 0), 0.58, 7.0, Color(0.31,0.20,0.12))
		var canopy := _add_sphere(point + Vector3(0, 8.2, 0), 3.0 + float(i % 4) * 0.75, [Color(0.12,0.39,0.24),Color(0.16,0.49,0.29),Color(0.22,0.56,0.33)][i%3], i%13==0)
		canopy.scale = Vector3(1.0,1.25,1.0)
	var desert := REGION_POSITIONS[4]
	for i in range(44):
		var angle := float(i) * 2.399
		var radius := 40.0 + float(i % 7) * 12.0
		_add_sphere(desert + Vector3(cos(angle)*radius, 1.1, sin(angle)*radius), 2.0 + float(i%4), Color(0.64,0.44,0.27))
	var sky := REGION_POSITIONS[5]
	for i in range(45):
		var angle := float(i) * 2.399
		var radius := 42.0 + float(i % 6) * 10.0
		var point := sky + Vector3(cos(angle)*radius, 18.0 + float(i%5)*6.0, sin(angle)*radius)
		_add_sphere(point, 2.5 + float(i%3), Color(0.49,0.43,0.73), i%7==0)

func _build_npcs() -> void:
	var jobs := ["خباز المدينة", "حارس البوابة", "تاجرة التوابل", "رحّالة", "صانع البلور", "عالمة الأثير", "موسيقي الساحة", "مرشد الطرق", "بستاني"]
	var colors := [Color(0.48,0.25,0.18),Color(0.18,0.38,0.55),Color(0.55,0.34,0.18),Color(0.32,0.26,0.52),Color(0.20,0.48,0.38)]
	for i in range(16):
		var angle := float(i) * TAU / 16.0
		var radius := 57.0 + float(i % 3) * 7.0
		var home := Vector3(cos(angle)*radius, 0, sin(angle)*radius)
		var npc := EtherNPC.new()
		npc.configure("أهل الأثير %02d" % (i+1), jobs[i % jobs.size()], home, colors[i % colors.size()], 6.0 + float(i % 4) * 2.0)
		add_child(npc)
		_npcs.append(npc)

func _build_city_traffic() -> void:
	for i in range(5):
		var carriage := EtherTraffic.new()
		carriage.orbit_center = Vector3.ZERO
		carriage.orbit_radius = 112.0
		carriage.angular_speed = 0.055 + float(i % 3) * 0.018
		carriage.phase = float(i) * TAU / 5.0
		add_child(carriage)

func _build_shards() -> void:
	for region_id in range(REGION_POSITIONS.size()):
		for shard_index in range(3):
			var angle := float(shard_index) * TAU / 8.0
			var radius := 32.0 + float(shard_index % 3) * 22.0
			var point := REGION_POSITIONS[region_id] + Vector3(cos(angle)*radius, 3.2, sin(angle)*radius)
			var area := Area3D.new()
			area.position = point
			area.collision_layer = 0
			area.collision_mask = 1
			var collision := CollisionShape3D.new()
			var shape := SphereShape3D.new()
			shape.radius = 2.8
			collision.shape = shape
			area.add_child(collision)
			var visual := MeshInstance3D.new()
			var mesh := PrismMesh.new()
			mesh.size = Vector3(2.0, 2.5, 2.0)
			visual.mesh = mesh
			visual.scale = Vector3(1.0, 1.8, 1.0)
			visual.material_override = _material(Color(0.30,0.89,1.0), true)
			area.add_child(visual)
			area.body_entered.connect(_on_shard_body_entered.bind(area, region_id))
			add_child(area)
			_shards.append(area)

func get_interaction_text(player_position: Vector3) -> String:
	var closest: EtherNPC
	var closest_distance := 9.0
	for npc in _npcs:
		if not is_instance_valid(npc):
			continue
		var distance := npc.global_position.distance_to(player_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = npc
	if closest:
		return closest.interaction_line()
	var nearest_region := get_nearest_region_index(player_position)
	return REGION_STORIES[nearest_region] + " اقترب من السكان أو المعالم لاكتشاف المزيد."

func get_nearest_region_index(point: Vector3) -> int:
	var best_index := 0
	var best_distance := INF
	for index in range(REGION_POSITIONS.size()):
		var distance := point.distance_to(REGION_POSITIONS[index])
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index

func get_region_name(point: Vector3) -> String:
	var index := get_nearest_region_index(point)
	return REGION_NAMES[index]

func _on_shard_body_entered(body: Node3D, shard: Area3D, region_id: int) -> void:
	if body.is_in_group("player") and is_instance_valid(shard):
		shard.queue_free()
		shard_collected.emit(region_id)

func _build_box_body(position: Vector3, size: Vector3, color: Color) -> void:
	_add_box(position, size, color)
	var body := StaticBody3D.new()
	body.position = position
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_box(position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	return node

func _add_cone(position: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 9
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	add_child(node)
	return node

func _add_cylinder(position: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.9
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 18
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	return node

func _add_sphere(position: Vector3, radius: float, color: Color, glowing: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color, glowing)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	return node

func _add_crystal(position: Vector3, radius: float, height: float, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(radius*2.0, height, radius*2.0)
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)

func _add_tower(center: Vector3, height: float, color: Color, radius: float) -> void:
	_add_cylinder(center + Vector3(0, height*0.5, 0), radius, height, color)
	_add_cone(center + Vector3(0, height+3.0, 0), radius*1.25, 8.0, color.lightened(0.14))

func _material(color: Color, glowing: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	material.metallic = 0.12
	if glowing:
		material.emission_enabled = true
		material.emission = color.darkened(0.12)
		material.emission_energy_multiplier = 1.8
	return material
