extends CharacterBody3D
class_name EtherPlayer

@export var walk_speed: float = 12.0
@export var mounted_speed: float = 23.0
@export var jump_velocity: float = 6.5
@export var acceleration: float = 34.0
@export var camera_sensitivity: float = 0.006

var is_mounted: bool = false
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _mount_visual: Node3D
var _camera_pivot: Node3D
var _hero_model: Node3D
var _look_yaw: float = 0.0
var _look_pitch: float = -0.18

func _ready() -> void:
	add_to_group("player")
	_camera_pivot = get_node("CameraPivot")
	_hero_model = get_node("HeroModel")
	_build_runic_carriage()
	_update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.position.x > get_viewport_rect().size.x * 0.38:
		_look_yaw -= event.relative.x * camera_sensitivity
		_look_pitch = clampf(_look_pitch - event.relative.y * camera_sensitivity, -0.65, 0.15)
		_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_look_yaw -= event.relative.x * camera_sensitivity
		_look_pitch = clampf(_look_pitch - event.relative.y * camera_sensitivity, -0.65, 0.15)
		_update_camera()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity

	var input_axis := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var local_direction := Vector3(input_axis.x, 0.0, input_axis.y)
	var direction := local_direction.rotated(Vector3.UP, _camera_pivot.global_rotation.y).normalized()

	var target_speed := mounted_speed if is_mounted else walk_speed
	if direction.length_squared() > 0.001:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 9.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	move_and_slide()

func cast_ether_pulse() -> void:
	var pulse := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	pulse.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.30, 0.88, 1.0, 0.58)
	material.emission_enabled = true
	material.emission = Color(0.12, 0.55, 1.0)
	material.emission_energy_multiplier = 2.2
	pulse.material_override = material
	pulse.position = Vector3(0.0, 1.2, 0.0)
	add_child(pulse)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(pulse, "scale", Vector3.ONE * 8.0, 0.72)
	tween.tween_property(material, "albedo_color", Color(0.30, 0.88, 1.0, 0.0), 0.72)
	tween.chain().tween_callback(pulse.queue_free)

func toggle_mount() -> bool:
	is_mounted = not is_mounted
	if _mount_visual:
		_mount_visual.visible = is_mounted
	if _hero_model:
		_hero_model.visible = not is_mounted
	return is_mounted

func _build_runic_carriage() -> void:
	_mount_visual = Node3D.new()
	_mount_visual.name = "RunicCarriage"
	add_child(_mount_visual)

	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.0, 0.42, 2.8)
	chassis.mesh = chassis_mesh
	var chassis_material := StandardMaterial3D.new()
	chassis_material.albedo_color = Color(0.16, 0.25, 0.42)
	chassis_material.metallic = 0.62
	chassis_material.roughness = 0.28
	chassis.material_override = chassis_material
	chassis.position.y = 0.72
	_mount_visual.add_child(chassis)

	var crystal := MeshInstance3D.new()
	var crystal_mesh := SphereMesh.new()
	crystal_mesh.radius = 0.34
	crystal_mesh.height = 0.7
	crystal.mesh = crystal_mesh
	var crystal_material := StandardMaterial3D.new()
	crystal_material.albedo_color = Color(0.24, 0.88, 1.0)
	crystal_material.emission_enabled = true
	crystal_material.emission = Color(0.08, 0.55, 1.0)
	crystal.material_override = crystal_material
	crystal.position = Vector3(0, 1.3, -0.35)
	_mount_visual.add_child(crystal)

	_mount_visual.visible = false

func _update_camera() -> void:
	if _camera_pivot:
		_camera_pivot.rotation.y = _look_yaw
		_camera_pivot.rotation.x = _look_pitch
