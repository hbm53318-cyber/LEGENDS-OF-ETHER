extends CharacterBody3D
class_name EtherPlayer

@export var walk_speed: float = 8.5
@export var run_speed: float = 13.5
@export var mounted_speed: float = 25.0
@export var acceleration: float = 28.0
@export var jump_velocity: float = 7.0
@export var camera_sensitivity: float = 0.0055

var is_mounted: bool = false
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _camera_pivot: Node3D
var _spring_arm: SpringArm3D
var _hero_model: Node3D
var _mount_visual: Node3D
var _cape: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_knee: Node3D
var _right_knee: Node3D
var _look_yaw: float = 0.0
var _look_pitch: float = -0.16
var _walk_clock: float = 0.0
var _wheel_meshes: Array[MeshInstance3D] = []
var _body_material: StandardMaterial3D
var _animation_player: AnimationPlayer
var _in_water: bool = false
var _cast_animation_timer: float = 0.0

func _ready() -> void:
	add_to_group("player")
	_camera_pivot = get_node("CameraPivot")
	_spring_arm = get_node("CameraPivot/SpringArm3D")
	_build_hero()
	_build_runic_carriage()
	_update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
		_look_yaw -= event.relative.x * camera_sensitivity
		_look_pitch = clampf(_look_pitch - event.relative.y * camera_sensitivity, -0.72, 0.20)
		_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_look_yaw -= event.relative.x * camera_sensitivity
		_look_pitch = clampf(_look_pitch - event.relative.y * camera_sensitivity, -0.72, 0.20)
		_update_camera()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity

	var input_axis := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var local_direction := Vector3(input_axis.x, 0.0, input_axis.y)
	var direction := local_direction.rotated(Vector3.UP, _camera_pivot.global_rotation.y).normalized()
	var moving := direction.length_squared() > 0.001
	var sprinting := Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("ui_page_up")
	var target_speed := mounted_speed if is_mounted else (run_speed if sprinting else walk_speed)
	var world := get_node_or_null("../World") as EtherWorld
	var surface: Dictionary = world.get_surface_conditions(global_position) if world else {}
	var in_water := bool(surface.get("in_water", false))
	_in_water = in_water
	var wind: Vector3 = surface.get("wind", Vector3.ZERO)
	var wind_strength := float(surface.get("wind_strength", 0.0))
	var water_drag := 0.48 if in_water else 1.0
	var wind_drift := wind * wind_strength * (2.2 if in_water else 0.28)

	if moving:
		var headwind := maxf(0.0, -direction.dot(wind))
		target_speed *= water_drag * (1.0 - headwind * 0.10 * wind_strength)
		velocity.x = move_toward(velocity.x, direction.x * target_speed + wind_drift.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed + wind_drift.z, acceleration * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 10.0))
	else:
		var drag := acceleration * (2.1 if in_water else 1.35)
		velocity.x = move_toward(velocity.x, wind_drift.x, drag * delta)
		velocity.z = move_toward(velocity.z, wind_drift.z, drag * delta)

	# Water slows acceleration and allows a gentle current to carry the player.
	if in_water and not is_on_floor():
		velocity.y = maxf(velocity.y, -2.4)

	move_and_slide()
	_cast_animation_timer = maxf(0.0, _cast_animation_timer - delta)
	_animate_character(delta, moving)
	_update_vehicle(delta, moving)

func _process(delta: float) -> void:
	if _spring_arm and is_instance_valid(_spring_arm):
		var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / mounted_speed, 0.0, 1.0)
		var target_fov := 72.0 + speed_ratio * (8.0 if is_mounted else 3.0)
		var camera := _spring_arm.get_node_or_null("Camera3D") as Camera3D
		if camera:
			camera.fov = lerpf(camera.fov, target_fov, delta * 2.5)

func _make_model_pivot(model: Node3D, node_names: Array, pivot_position: Vector3, pivot_name: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Animated_" + pivot_name
	pivot.position = pivot_position
	var attached := 0
	for node_name in node_names:
		var mesh_node := model.find_child(str(node_name), true, false) as MeshInstance3D
		if mesh_node == null:
			continue
		var old_parent := mesh_node.get_parent()
		old_parent.remove_child(mesh_node)
		mesh_node.position = -pivot_position
		pivot.add_child(mesh_node)
		attached += 1
	if attached == 0:
		pivot.free()
		return null
	model.add_child(pivot)
	return pivot

func _build_hero() -> void:
	var imported_model := get_node_or_null("HeroModel") as Node3D
	if imported_model:
		_hero_model = imported_model
		_hero_model.visible = true
		_animation_player = _hero_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _animation_player and not _animation_player.get_animation_list().is_empty():
			var animated_aura := OmniLight3D.new()
			animated_aura.light_color = Color(0.46, 0.30, 1.0)
			animated_aura.light_energy = 1.1
			animated_aura.omni_range = 6.5
			animated_aura.position = Vector3(0, 2.0, 0.35)
			_hero_model.add_child(animated_aura)
			_play_imported_animation("idle")
			return
		_left_arm = _make_model_pivot(_hero_model, ["Shoulder_-1", "Arm_-1", "Gauntlet_-1"], Vector3(-0.82, 2.58, 0.0), "LeftArm")
		_right_arm = _make_model_pivot(_hero_model, ["Shoulder_1", "Arm_1", "Gauntlet_1"], Vector3(0.82, 2.58, 0.0), "RightArm")
		_left_leg = _make_model_pivot(_hero_model, ["Leg_-1", "KneeArmor_-1", "Boot_-1"], Vector3(-0.38, 1.48, 0.0), "LeftLeg")
		_right_leg = _make_model_pivot(_hero_model, ["Leg_1", "KneeArmor_1", "Boot_1"], Vector3(0.38, 1.48, 0.0), "RightLeg")
		_left_knee = null
		_right_knee = null
		_cape = _make_model_pivot(_hero_model, ["Indigo_Cloak"], Vector3(0.0, 2.82, -0.42), "Cape")
		var aura := OmniLight3D.new()
		aura.light_color = Color(0.46, 0.30, 1.0)
		aura.light_energy = 1.1
		aura.omni_range = 6.5
		aura.position = Vector3(0, 2.0, 0.35)
		_hero_model.add_child(aura)
		return

	_hero_model = Node3D.new()
	_hero_model.name = "ProceduralHero"
	add_child(_hero_model)

	var dark := _make_material(Color(0.075, 0.095, 0.19), 0.72, 0.12)
	var armor := _make_material(Color(0.20, 0.32, 0.48), 0.42, 0.48)
	var silver := _make_material(Color(0.58, 0.72, 0.84), 0.34, 0.62)
	var skin := _make_material(Color(0.78, 0.60, 0.45), 0.82, 0.02)
	_body_material = _make_material(Color(0.19, 0.12, 0.39), 0.58, 0.2)
	var glow := _make_material(Color(0.18, 0.83, 1.0), 0.2, 0.28, 1.7)
	var boots := _make_material(Color(0.055, 0.065, 0.12), 0.58, 0.35)

	_add_mesh(_hero_model, CapsuleMesh.new(), _body_material, Vector3(0, 1.55, 0), Vector3(0.78, 0.96, 0.58))
	_add_mesh(_hero_model, SphereMesh.new(), skin, Vector3(0, 2.67, 0.02), Vector3(0.47, 0.56, 0.44))
	_add_mesh(_hero_model, SphereMesh.new(), dark, Vector3(0, 2.89, -0.06), Vector3(0.54, 0.38, 0.52))
	_add_mesh(_hero_model, BoxMesh.new(), armor, Vector3(0, 2.12, 0.02), Vector3(1.18, 0.32, 0.70))
	_add_mesh(_hero_model, SphereMesh.new(), glow, Vector3(0, 2.10, 0.39), Vector3(0.20, 0.23, 0.12))

	_cape = _add_mesh(_hero_model, PrismMesh.new(), dark, Vector3(0, 1.22, -0.49), Vector3(1.10, 1.66, 0.19))
	_cape.rotation.x = -0.10
	_add_mesh(_hero_model, SphereMesh.new(), armor, Vector3(-0.62, 2.14, 0), Vector3(0.38, 0.28, 0.38))
	_add_mesh(_hero_model, SphereMesh.new(), armor, Vector3(0.62, 2.14, 0), Vector3(0.38, 0.28, 0.38))

	_left_arm = _make_limb(_hero_model, Vector3(-0.72, 2.02, 0.02), Vector3(0.19, 0.52, 0.19), armor)
	_right_arm = _make_limb(_hero_model, Vector3(0.72, 2.02, 0.02), Vector3(0.19, 0.52, 0.19), armor)
	_left_leg = _make_limb(_hero_model, Vector3(-0.31, 0.88, 0), Vector3(0.24, 0.54, 0.25), dark)
	_right_leg = _make_limb(_hero_model, Vector3(0.31, 0.88, 0), Vector3(0.24, 0.54, 0.25), dark)
	_left_knee = _make_limb(_left_leg, Vector3(0, -0.45, 0.02), Vector3(0.23, 0.25, 0.25), armor)
	_right_knee = _make_limb(_right_leg, Vector3(0, -0.45, 0.02), Vector3(0.23, 0.25, 0.25), armor)
	_add_mesh(_left_leg, BoxMesh.new(), boots, Vector3(0, -0.81, 0.13), Vector3(0.42, 0.22, 0.68))
	_add_mesh(_right_leg, BoxMesh.new(), boots, Vector3(0, -0.81, 0.13), Vector3(0.42, 0.22, 0.68))
	_add_mesh(_hero_model, CylinderMesh.new(), silver, Vector3(0.91, 1.58, 0.10), Vector3(0.10, 1.52, 0.10))
	_add_mesh(_hero_model, SphereMesh.new(), glow, Vector3(0.91, 2.38, 0.10), Vector3(0.25, 0.35, 0.25))
	var aura := OmniLight3D.new()
	aura.light_color = Color(0.20, 0.72, 1.0)
	aura.light_energy = 0.75
	aura.omni_range = 5.5
	aura.position = Vector3(0, 1.8, 0)
	_hero_model.add_child(aura)

func _make_limb(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	_add_mesh(pivot, CapsuleMesh.new(), material, Vector3(0, -0.27, 0), size)
	return pivot

func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, scale: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.scale = scale
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance

func _play_imported_animation(mode: String) -> void:
	if not _animation_player:
		return
	var clips := _animation_player.get_animation_list()
	var terms: Array = ["idle", "stand", "breath"]
	match mode:
		"walk": terms = ["walk"]
		"run": terms = ["run", "sprint"]
		"jump": terms = ["jump", "fall"]
		"swim": terms = ["swim", "float", "tread", "paddle"]
		"cast": terms = ["cast", "attack", "magic"]
	var chosen := ""
	for clip: StringName in clips:
		var lowered := String(clip).to_lower()
		for term: String in terms:
			if lowered.contains(term):
				chosen = String(clip)
				break
		if not chosen.is_empty():
			break
	if chosen.is_empty() and mode == "run":
		return _play_imported_animation("walk")
	if chosen.is_empty() and (mode == "jump" or mode == "swim" or mode == "cast"):
		return _play_imported_animation("idle")
	if chosen.is_empty() and mode == "idle" and not clips.is_empty():
		chosen = String(clips[0])
	if not chosen.is_empty() and _animation_player.current_animation != chosen:
		_animation_player.play(chosen, 0.18)

func _animate_character(delta: float, moving: bool) -> void:
	if not _hero_model or is_mounted:
		return
	if _animation_player and not _animation_player.get_animation_list().is_empty():
		var imported_speed := Vector2(velocity.x, velocity.z).length()
		var mode := "cast" if _cast_animation_timer > 0.0 else ("jump" if not is_on_floor() else ("swim" if _in_water else ("run" if imported_speed > run_speed * 0.9 else ("walk" if moving else "idle"))))
		_play_imported_animation(mode)
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var gait_speed := 0.0
	if moving:
		gait_speed = clampf(horizontal_speed / maxf(walk_speed, 0.1), 0.0, 1.7)
	_walk_clock += delta * (7.0 + gait_speed * 8.0) if moving else delta * 2.0
	var swing := sin(_walk_clock) * gait_speed * 0.62
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_arm.rotation.x = -swing * 0.72
	_right_arm.rotation.x = swing * 0.72
	if _left_knee and is_instance_valid(_left_knee):
		_left_knee.rotation.x = maxf(0.0, -swing) * 0.65
	if _right_knee and is_instance_valid(_right_knee):
		_right_knee.rotation.x = maxf(0.0, swing) * 0.65
	_hero_model.position.y = 0.035 * absf(sin(_walk_clock * 2.0)) * gait_speed
	_cape.rotation.x = -0.10 - gait_speed * 0.11

func cast_ether_pulse() -> void:
	_cast_animation_timer = 0.72
	_play_imported_animation("cast")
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
	_mount_visual.visible = is_mounted
	_hero_model.visible = not is_mounted
	return is_mounted

func _build_runic_carriage() -> void:
	_mount_visual = Node3D.new()
	_mount_visual.name = "RunicCarriage"
	add_child(_mount_visual)
	var chassis_material := _make_material(Color(0.10, 0.17, 0.30), 0.30, 0.72)
	var trim_material := _make_material(Color(0.38, 0.76, 0.92), 0.24, 0.5, 0.85)
	var seat_material := _make_material(Color(0.20, 0.12, 0.10), 0.78, 0.08)
	_add_mesh(_mount_visual, BoxMesh.new(), chassis_material, Vector3(0, 0.72, 0), Vector3(1.45, 0.34, 2.25))
	_add_mesh(_mount_visual, BoxMesh.new(), seat_material, Vector3(0, 1.05, -0.18), Vector3(0.80, 0.34, 0.88))
	_add_mesh(_mount_visual, BoxMesh.new(), trim_material, Vector3(0, 0.55, 0.97), Vector3(1.55, 0.12, 0.12))
	_add_mesh(_mount_visual, BoxMesh.new(), trim_material, Vector3(0, 0.55, -0.97), Vector3(1.55, 0.12, 0.12))
	var crystal := _add_mesh(_mount_visual, SphereMesh.new(), trim_material, Vector3(0, 1.40, -0.36), Vector3(0.40, 0.56, 0.40))
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.72, 0.72]:
			var wheel := _add_mesh(_mount_visual, TorusMesh.new(), chassis_material, Vector3(side * 0.83, 0.50, z), Vector3(0.48, 0.48, 0.20))
			wheel.rotation.y = PI * 0.5
			_wheel_meshes.append(wheel)
			_add_mesh(_mount_visual, CylinderMesh.new(), trim_material, Vector3(side * 0.83, 0.50, z), Vector3(0.14, 0.20, 0.14))
	_mount_visual.visible = false

func _update_vehicle(delta: float, moving: bool) -> void:
	if not is_mounted:
		return
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / mounted_speed, 0.0, 1.0)
	_mount_visual.rotation.z = lerpf(_mount_visual.rotation.z, -velocity.x * 0.012, delta * 4.0)
	for wheel in _wheel_meshes:
		wheel.rotate_object_local(Vector3.RIGHT, speed_ratio * delta * 10.0)
	_mount_visual.position.y = sin(Time.get_ticks_msec() * 0.008) * 0.025 if moving else 0.0

func _make_material(color: Color, roughness: float, metallic: float, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material

func _update_camera() -> void:
	if _camera_pivot:
		_camera_pivot.rotation.y = _look_yaw
		_camera_pivot.rotation.x = _look_pitch
