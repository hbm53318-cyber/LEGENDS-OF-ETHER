extends Node3D
class_name EtherNPC

@export var display_name: String = "رحّالة"
@export var occupation: String = "من سكان المدينة"
@export var wander_radius: float = 12.0

var _home: Vector3
var _destination: Vector3
var _speed: float = 1.35
var _idle_timer: float = 0.0
var _clock: float = 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

func configure(npc_name: String, npc_job: String, home: Vector3, tint: Color, radius: float = 12.0) -> void:
	display_name = npc_name
	occupation = npc_job
	_home = home
	wander_radius = radius
	_build_visual(tint)

func _ready() -> void:
	if get_child_count() == 0:
		_build_visual(Color(0.25, 0.46, 0.62))
	_choose_destination()

func _process(delta: float) -> void:
	_clock += delta
	if _idle_timer > 0.0:
		_idle_timer -= delta
		rotation.y = lerp_angle(rotation.y, sin(_clock * 0.55) * 0.35, delta * 1.5)
		_animate_limbs(0.0)
		return
	var offset := _destination - global_position
	offset.y = 0.0
	if offset.length() < 0.75:
		_idle_timer = randf_range(1.5, 4.0)
		_choose_destination()
		_animate_limbs(0.0)
		return
	var direction := offset.normalized()
	global_position += direction * _speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 4.0)
	_animate_limbs(1.0)

func interaction_line() -> String:
	return display_name + " — " + occupation + ". «الأثير يغيّر طرق الناس، لكن كل طريق يترك أثرًا.»"

func _choose_destination() -> void:
	_destination = _home + Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))

func _animate_limbs(amount: float) -> void:
	var swing := sin(_clock * 6.2) * 0.38 * amount
	if _arm_l:
		_arm_l.rotation.x = swing
	if _arm_r:
		_arm_r.rotation.x = -swing
	if _leg_l:
		_leg_l.rotation.x = -swing
	if _leg_r:
		_leg_r.rotation.x = swing

func _build_visual(tint: Color) -> void:
	for child in get_children():
		child.queue_free()
	var robe := _material(tint, 0.78, 0.05)
	var trim := _material(tint.lightened(0.28), 0.50, 0.25)
	var skin := _material(Color(0.76, 0.57, 0.43), 0.85, 0.0)
	_add_mesh(CapsuleMesh.new(), robe, Vector3(0, 1.05, 0), Vector3(0.52, 0.72, 0.42))
	_add_mesh(SphereMesh.new(), skin, Vector3(0, 2.05, 0), Vector3(0.32, 0.36, 0.30))
	_add_mesh(SphereMesh.new(), trim, Vector3(0, 2.22, -0.04), Vector3(0.37, 0.23, 0.36))
	_arm_l = _make_limb(Vector3(-0.55, 1.68, 0), robe)
	_arm_r = _make_limb(Vector3(0.55, 1.68, 0), robe)
	_leg_l = _make_limb(Vector3(-0.22, 0.48, 0), trim)
	_leg_r = _make_limb(Vector3(0.22, 0.48, 0), trim)
	var marker_material := _material(tint.lightened(0.35), 0.35, 0.15)
	marker_material.emission_enabled = true
	marker_material.emission = tint
	marker_material.emission_energy_multiplier = 0.7
	_add_mesh(SphereMesh.new(), marker_material, Vector3(0, 2.62, 0), Vector3(0.09, 0.09, 0.09))

func _make_limb(at: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	_add_mesh(CapsuleMesh.new(), material, Vector3(0, -0.22, 0), Vector3(0.14, 0.43, 0.14))
	return pivot

func _add_mesh(mesh: Mesh, material: Material, at: Vector3, scale: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.scale = scale
	add_child(instance)
	return instance

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
