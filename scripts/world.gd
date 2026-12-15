extends Node3D
class_name EtherWorld

signal shard_collected(region_id: int)

const REGION_NAMES: Array[String] = [
	"مملكة النور",
	"قمم التنين",
	"بحر البلور",
	"غابة الأرواح",
	"صحراء الرماد",
	"أرخبيل السماء",
	"مدينة الأثير"
]
const REGION_STORIES: Array[String] = [
	"أبراج ذهبية تحرس الطريق إلى شجرة الأثير القديمة.",
	"قمم جليدية تخفي آثار تنينٍ منسي.",
	"بلورات زرقاء تضيء أعماق البحر.",
	"أرواح الغابة تحرس أسرار الشجرة العظيمة.",
	"معبد مدفون ينتظر من يكتشف بابه.",
	"جزر عائمة تتصل بجسور من الضوء.",
	"العاصمة التي تتلاقى فيها طرق الأقاليم السبعة."
]
const REGION_POSITIONS: Array[Vector3] = [
	Vector3(-250, 0, -165),
	Vector3(0, 0, -325),
	Vector3(315, 0, -80),
	Vector3(-325, 0, 95),
	Vector3(70, 0, 305),
	Vector3(325, 0, 265),
	Vector3(0, 0, 0)
]
const REGION_COLORS: Array[Color] = [
	Color(0.72, 0.62, 0.32), Color(0.55, 0.68, 0.82),
	Color(0.20, 0.72, 0.90), Color(0.18, 0.56, 0.34),
	Color(0.72, 0.45, 0.24), Color(0.53, 0.42, 0.82),
	Color(0.30, 0.55, 0.78)
]

var _shards: Array[Area3D] = []

func _ready() -> void:
	_build_ocean()
	_build_region_islands()
	_build_region_landmarks()
	_build_bridges()
	_build_shards()

func _build_ocean() -> void:
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1250, 1050)
	ocean.mesh = plane
	ocean.position.y = -5.2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.16, 0.27)
	material.metallic = 0.34
	material.roughness = 0.24
	ocean.material_override = material
	add_child(ocean)

func _build_region_islands() -> void:
	for index in range(REGION_POSITIONS.size()):
		var island := MeshInstance3D.new()
		var disk := CylinderMesh.new()
		disk.top_radius = 82.0 if index != 6 else 98.0
		disk.bottom_radius = disk.top_radius + 7.0
		disk.height = 5.0
		disk.radial_segments = 64
		island.mesh = disk
		island.position = REGION_POSITIONS[index] + Vector3(0, -1.9, 0)
		var material := StandardMaterial3D.new()
		material.albedo_color = REGION_COLORS[index].darkened(0.12)
		material.roughness = 0.91
		island.material_override = material
		add_child(island)

		var body := StaticBody3D.new()
		body.position = REGION_POSITIONS[index] + Vector3(0, -1.9, 0)
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = disk.top_radius
		shape.height = 5.0
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

		var label := Label3D.new()
		label.text = REGION_NAMES[index]
		label.font_size = 44
		label.outline_size = 8
		label.modulate = Color(0.88, 0.96, 1.0)
		label.position = REGION_POSITIONS[index] + Vector3(0, 27, 0)
		add_child(label)

func _build_region_landmarks() -> void:
	for index in range(REGION_POSITIONS.size()):
		var center: Vector3 = REGION_POSITIONS[index]
		match index:
			0:
				_build_castle(center)
			1:
				_build_mountains(center)
			2:
				_build_crystal_spires(center)
			3:
				_build_spirit_tree(center)
			4:
				_build_desert_temple(center)
			5:
				_build_sky_islets(center)
			6:
				_build_ether_city(center)

func _build_castle(center: Vector3) -> void:
	_add_box(center + Vector3(0, 5, 0), Vector3(34, 12, 30), Color(0.72, 0.61, 0.39))
	for offset in [Vector3(-22, 0, -20), Vector3(22, 0, -20), Vector3(-22, 0, 20), Vector3(22, 0, 20)]:
		_add_tower(center + offset, 30, Color(0.88, 0.75, 0.46), 6.0)
	_add_tower(center + Vector3(0, 0, -2), 43, Color(0.92, 0.80, 0.56), 8.0)

func _build_mountains(center: Vector3) -> void:
	for i in range(9):
		var offset := Vector3(float(i - 4) * 17.0, 0, float((i % 3) - 1) * 20.0)
		_add_cone(center + offset + Vector3(0, 24, 0), 18.0 + float(i % 4) * 5.0, 58.0 + float(i % 5) * 13.0, Color(0.40, 0.52, 0.67))
		_add_cone(center + offset + Vector3(0, 64, 0), 8.0, 18.0, Color(0.83, 0.90, 0.97))

func _build_crystal_spires(center: Vector3) -> void:
	for i in range(19):
		var angle := float(i) * TAU / 19.0
		var radius := 20.0 + float(i % 4) * 10.0
		var offset := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		var crystal := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 4.2
		mesh.height = 12.0 + float(i % 5) * 4.0
		crystal.mesh = mesh
		crystal.scale = Vector3(0.58, 1.7, 0.58)
		crystal.position = center + offset + Vector3(0, 8, 0)
		crystal.rotation.z = float(i % 3 - 1) * 0.13
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.24, 0.82, 1.0)
		material.metallic = 0.28
		material.roughness = 0.2
		material.emission_enabled = true
		material.emission = Color(0.05, 0.48, 0.82)
		crystal.material_override = material
		add_child(crystal)

func _build_spirit_tree(center: Vector3) -> void:
	_add_cylinder(center + Vector3(0, 21, 0), 5.5, 42.0, Color(0.27, 0.20, 0.13))
	for i in range(7):
		var angle := float(i) * TAU / 7.0
		var branch_start := center + Vector3(cos(angle) * 4.0, 26.0, sin(angle) * 4.0)
		_add_cylinder(branch_start + Vector3(cos(angle) * 13.0, 7.0, sin(angle) * 13.0), 2.0, 23.0, Color(0.31, 0.23, 0.16))
	for i in range(13):
		var angle := float(i) * TAU / 13.0
		var leaf := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 12.0
		leaf.mesh = sphere
		leaf.position = center + Vector3(cos(angle) * 12.0, 39.0 + float(i % 3) * 9.0, sin(angle) * 12.0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.13, 0.48 + float(i % 3) * 0.08, 0.28)
		material.emission_enabled = true
		material.emission = Color(0.04, 0.20, 0.09)
		leaf.material_override = material
		add_child(leaf)

func _build_desert_temple(center: Vector3) -> void:
	for i in range(5):
		var size := 54.0 - float(i) * 9.0
		_add_box(center + Vector3(0, 3.0 + float(i) * 5.5, 0), Vector3(size, 6.0, size * 0.78), Color(0.63 + float(i) * 0.035, 0.43, 0.25))
	for offset in [Vector3(-37, 0, -34), Vector3(37, 0, -34), Vector3(-37, 0, 34), Vector3(37, 0, 34)]:
		_add_tower(center + offset, 28.0, Color(0.78, 0.58, 0.34), 5.0)

func _build_sky_islets(center: Vector3) -> void:
	for i in range(8):
		var angle := float(i) * TAU / 8.0
		var island := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 11.0 + float(i % 3) * 2.0
		island.mesh = mesh
		island.scale = Vector3(1.35, 0.55, 1.15)
		island.position = center + Vector3(cos(angle) * (24.0 + float(i % 2) * 12.0), 20.0 + float(i % 4) * 7.0, sin(angle) * (24.0 + float(i % 2) * 12.0))
		island.material_override = _material(Color(0.39, 0.34, 0.62))
		add_child(island)
		_add_cone(island.position + Vector3(0, 12, 0), 3.0, 19.0, Color(0.70, 0.63, 0.95))

func _build_ether_city(center: Vector3) -> void:
	_add_cylinder(center + Vector3(0, 1, 0), 13.0, 2.0, Color(0.25, 0.39, 0.60))
	_add_tower(center + Vector3(0, 0, 0), 74.0, Color(0.42, 0.59, 0.79), 12.0)
	for i in range(16):
		var angle := float(i) * TAU / 16.0
		var radius := 62.0
		var offset := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		_add_tower(center + offset, 18.0 + float(i % 4) * 5.0, Color(0.31, 0.43, 0.65), 5.0)

func _build_bridges() -> void:
	var routes := [
		[Vector3(0, 0, 0), Vector3(-250, 0, -165)],
		[Vector3(0, 0, 0), Vector3(0, 0, -325)],
		[Vector3(0, 0, 0), Vector3(315, 0, -80)],
		[Vector3(0, 0, 0), Vector3(-325, 0, 95)],
		[Vector3(0, 0, 0), Vector3(70, 0, 305)],
		[Vector3(0, 0, 0), Vector3(325, 0, 265)]
	]
	for route in routes:
		var start: Vector3 = route[0]
		var finish: Vector3 = route[1]
		var midpoint := (start + finish) * 0.5
		var bridge := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(9.0, 1.2, start.distance_to(finish))
		bridge.mesh = mesh
		bridge.position = midpoint + Vector3(0, 0.5, 0)
		bridge.rotation.y = atan2(finish.x - start.x, finish.z - start.z)
		bridge.material_override = _material(Color(0.30, 0.48, 0.62))
		add_child(bridge)

		var body := StaticBody3D.new()
		body.position = bridge.position
		body.rotation.y = bridge.rotation.y
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

func _build_shards() -> void:
	for region_id in range(REGION_POSITIONS.size()):
		for shard_index in range(4):
			var angle := float(shard_index) * TAU / 4.0
			var radius := 24.0 + float(shard_index % 2) * 25.0
			var point := REGION_POSITIONS[region_id] + Vector3(cos(angle) * radius, 3.2, sin(angle) * radius)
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
			var mesh := SphereMesh.new()
			mesh.radius = 1.15
			mesh.height = 2.6
			visual.mesh = mesh
			visual.scale = Vector3(0.58, 1.35, 0.58)
			visual.material_override = _material(Color(0.30, 0.89, 1.0), true)
			area.add_child(visual)
			area.body_entered.connect(_on_shard_body_entered.bind(area, region_id))
			add_child(area)
			_shards.append(area)

func _on_shard_body_entered(body: Node3D, shard: Area3D, region_id: int) -> void:
	if body.is_in_group("player") and is_instance_valid(shard):
		shard.queue_free()
		shard_collected.emit(region_id)

func _add_box(position: Vector3, size: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	add_child(node)

func _add_cone(position: Vector3, radius: float, height: float, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	add_child(node)

func _add_cylinder(position: Vector3, radius: float, height: float, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	node.mesh = mesh
	node.position = position
	node.material_override = _material(color)
	add_child(node)

func _add_tower(center: Vector3, height: float, color: Color, radius: float) -> void:
	_add_cylinder(center + Vector3(0, height * 0.5, 0), radius, height, color)
	_add_cone(center + Vector3(0, height + 3.0, 0), radius * 1.28, 7.0, color.lightened(0.14))

func _material(color: Color, glowing: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	if glowing:
		material.emission_enabled = true
		material.emission = color.darkened(0.12)
		material.emission_energy_multiplier = 1.8
	return material
