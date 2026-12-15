extends Node3D
class_name EtherTraffic

@export var orbit_center: Vector3 = Vector3.ZERO
@export var orbit_radius: float = 108.0
@export var angular_speed: float = 0.12
@export var phase: float = 0.0

var _angle: float = 0.0
var _wheels: Array[MeshInstance3D] = []

func _ready() -> void:
	_angle = phase
	_build_wagon()

func _process(delta: float) -> void:
	_angle = fposmod(_angle + angular_speed * delta, TAU)
	global_position = orbit_center + Vector3(cos(_angle) * orbit_radius, 0.0, sin(_angle) * orbit_radius)
	rotation.y = -_angle + PI * 0.5
	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.RIGHT, delta * 5.0)

func _build_wagon() -> void:
	var body := _add_mesh(BoxMesh.new(), _mat(Color(0.16, 0.23, 0.34), 0.38, 0.58), Vector3(0, 1.05, 0), Vector3(1.75, 0.64, 2.4))
	_add_mesh(BoxMesh.new(), _mat(Color(0.36, 0.25, 0.16), 0.82, 0.04), Vector3(0, 1.62, -0.20), Vector3(1.3, 0.44, 1.1))
	_add_mesh(BoxMesh.new(), _mat(Color(0.48, 0.76, 0.9), 0.28, 0.42, 1.0), Vector3(0, 1.78, 0.73), Vector3(1.25, 0.13, 0.12))
	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			var wheel := _add_mesh(TorusMesh.new(), _mat(Color(0.07, 0.09, 0.13), 0.55, 0.15), Vector3(side * 0.92, 0.57, front * 0.82), Vector3(0.39, 0.39, 0.16))
			wheel.rotation.y = PI * 0.5
			_wheels.append(wheel)

func _add_mesh(mesh: Mesh, material: Material, at: Vector3, scale: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.scale = scale
	add_child(instance)
	return instance

func _mat(color: Color, roughness: float, metallic: float, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
