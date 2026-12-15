extends Node3D

const PATHS := ["حارس النور", "وارث الظلال", "رحّال العواصف", "ساحر الأرواح"]
const PATH_TARGETS := {
	"حارس النور": 0,
	"وارث الظلال": 3,
	"رحّال العواصف": 1,
	"ساحر الأرواح": 5
}

@onready var player: EtherPlayer = $Player
@onready var world: EtherWorld = $World

var current_path: String = ""
var destiny_seed: String = ""
var energy: int = 100
var collected_shards: int = 0
var quest_completed: bool = false
var target_region: int = 0
var _overlay: Control
var _map_overlay: Control
var _energy_label: Label
var _region_label: Label
var _path_label: Label
var _quest_label: Label
var _message_label: Label
var _save_timer: float = 0.0

func _ready() -> void:
	_configure_keyboard()
	world.shard_collected.connect(_on_shard_collected)
	_build_hud()
	_load_progress()
	_show_path_selection()
	_update_hud()

func _process(delta: float) -> void:
	if current_path.is_empty():
		return
	_save_timer += delta
	if _save_timer >= 8.0:
		_save_timer = 0.0
		_save_progress()
	_update_region_and_quest()

func _configure_keyboard() -> void:
	_add_key_binding("ui_up", KEY_W)
	_add_key_binding("ui_down", KEY_S)
	_add_key_binding("ui_left", KEY_A)
	_add_key_binding("ui_right", KEY_D)

func _add_key_binding(action: String, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameUI"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var title := Label.new()
	title.text = "LEGENDS OF ETHER  •  الأقاليم السبعة"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.66, 0.94, 1.0))
	title.position = Vector2(18, 12)
	title.size = Vector2(420, 36)
	root.add_child(title)

	_energy_label = Label.new()
	_energy_label.position = Vector2(18, 48)
	_energy_label.size = Vector2(250, 28)
	root.add_child(_energy_label)

	_region_label = Label.new()
	_region_label.position = Vector2(18, 78)
	_region_label.size = Vector2(300, 26)
	root.add_child(_region_label)

	_path_label = Label.new()
	_path_label.anchor_left = 1.0
	_path_label.anchor_right = 1.0
	_path_label.offset_left = -310
	_path_label.offset_right = -16
	_path_label.offset_top = 12
	_path_label.offset_bottom = 42
	_path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_path_label)

	_quest_label = Label.new()
	_quest_label.anchor_left = 1.0
	_quest_label.anchor_right = 1.0
	_quest_label.offset_left = -340
	_quest_label.offset_right = -16
	_quest_label.offset_top = 48
	_quest_label.offset_bottom = 112
	_quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_quest_label)

	_message_label = Label.new()
	_message_label.anchor_left = 0.18
	_message_label.anchor_right = 0.82
	_message_label.anchor_top = 1.0
	_message_label.anchor_bottom = 1.0
	_message_label.offset_top = -36
	_message_label.offset_bottom = -8
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_color_override("font_color", Color(0.82, 0.91, 1.0))
	root.add_child(_message_label)

	_add_hold_button(root, "▲", "ui_up", Vector2(68, -174))
	_add_hold_button(root, "◀", "ui_left", Vector2(12, -118))
	_add_hold_button(root, "▼", "ui_down", Vector2(68, -118))
	_add_hold_button(root, "▶", "ui_right", Vector2(124, -118))
	_add_action_button(root, "قفز", Vector2(-80, -76), _jump)
	_add_action_button(root, "سحر ✧", Vector2(-160, -76), _cast_magic)
	_add_action_button(root, "عربة", Vector2(-240, -76), _toggle_mount)
	_add_action_button(root, "الخريطة", Vector2(16, 116), _show_world_map, Vector2(100, 42))
	_add_action_button(root, "تفاعل", Vector2(-100, -132), _interact, Vector2(84, 48))

func _add_hold_button(parent: Control, text: String, action: String, offset: Vector2) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(52, 52)
	button.anchor_left = 0.0
	button.anchor_right = 0.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + 52
	button.offset_bottom = offset.y + 52
	parent.add_child(button)
	button.button_down.connect(func() -> void: Input.action_press(action))
	button.button_up.connect(func() -> void: Input.action_release(action))

func _add_action_button(parent: Control, text: String, offset: Vector2, callback: Callable, size: Vector2 = Vector2(72, 64)) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.anchor_left = 1.0 if offset.x < 0.0 else 0.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0 if offset.y < 0.0 else 0.0
	button.anchor_bottom = button.anchor_top
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + size.x
	button.offset_bottom = offset.y + size.y
	parent.add_child(button)
	button.pressed.connect(callback)

func _show_path_selection() -> void:
	if _overlay:
		_overlay.queue_free()
	_overlay = ColorRect.new()
	_overlay.color = Color(0.015, 0.03, 0.07, 0.92)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("GameUI").add_child(_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = -190
	panel.offset_bottom = 190
	_overlay.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var heading := Label.new()
	heading.text = "اختر بداية حكايتك"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	column.add_child(heading)

	var intro := Label.new()
	intro.text = "كل مسار يفتح مهمة شخصية مختلفة. أو اترك الصدفة تختار لك."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(intro)

	for path in PATHS:
		var button := Button.new()
		button.text = path
		button.custom_minimum_size = Vector2(0, 46)
		button.pressed.connect(_choose_path.bind(path))
		column.add_child(button)

	var random_button := Button.new()
	random_button.text = "🎲 دع القدر يختار"
	random_button.custom_minimum_size = Vector2(0, 48)
	random_button.pressed.connect(_choose_random_path)
	column.add_child(random_button)

func _choose_random_path() -> void:
	_choose_path(PATHS[randi_range(0, PATHS.size() - 1)])

func _choose_path(path: String) -> void:
	current_path = path
	target_region = int(PATH_TARGETS.get(path, 0))
	destiny_seed = str(randi()) + "-" + str(Time.get_ticks_msec())
	_load_progress_for_path(path)
	_overlay.queue_free()
	_overlay = null
	_update_hud()
	_message_label.text = "بدأت رحلتك: " + current_path
	_save_progress()

func _show_world_map() -> void:
	if _map_overlay:
		_map_overlay.queue_free()
	_map_overlay = ColorRect.new()
	_map_overlay.color = Color(0.01, 0.025, 0.06, 0.96)
	_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("GameUI").add_child(_map_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.06
	panel.anchor_right = 0.94
	panel.anchor_top = 0.06
	panel.anchor_bottom = 0.94
	_map_overlay.add_child(panel)

	var column := VBoxContainer.new()
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "أطلس عوالم الأثير"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 23)
	header.add_child(title)
	var close := Button.new()
	close.text = "إغلاق"
	close.pressed.connect(func() -> void:
		_map_overlay.queue_free()
		_map_overlay = null
	)
	header.add_child(close)

	var map := TextureRect.new()
	var map_texture := load("res://assets/world_map.png") as Texture2D
	if map_texture:
		map.texture = map_texture
	map.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(map)

	var note := Label.new()
	note.text = "الأقاليم السبعة: النور • التنين • البلور • الأرواح • الرماد • السماء • مدينة الأثير"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)

func _on_shard_collected(region_id: int) -> void:
	collected_shards += 1
	energy = mini(100, energy + 4)
	_message_label.text = "جمعت شظية أثير من " + EtherWorld.REGION_NAMES[region_id]
	_update_hud()
	_save_progress()

func _cast_magic() -> void:
	if current_path.is_empty() or energy < 15:
		return
	energy -= 15
	player.cast_ether_pulse()
	_message_label.text = "أطلقت نبضة الأثير!"
	_update_hud()
	_save_progress()

func _toggle_mount() -> void:
	if current_path.is_empty():
		return
	var mounted := player.toggle_mount()
	_message_label.text = "العربة الرونية جاهزة — سرعة أعلى." if mounted else "عدت إلى الحركة سيرًا."
	_update_hud()

func _jump() -> void:
	Input.action_press("ui_accept")
	await get_tree().create_timer(0.12).timeout
	Input.action_release("ui_accept")

func _interact() -> void:
	var nearest := _nearest_region()
	_message_label.text = EtherWorld.REGION_STORIES[nearest] + " — اقترب أكثر لاكتشاف أسرارها."

func _nearest_region() -> int:
	var best_index := 0
	var best_distance := INF
	for index in range(EtherWorld.REGION_POSITIONS.size()):
		var distance: float = player.global_position.distance_to(EtherWorld.REGION_POSITIONS[index])
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index

func _update_region_and_quest() -> void:
	var nearest := _nearest_region()
	_region_label.text = "الإقليم الحالي: " + EtherWorld.REGION_NAMES[nearest]
	if not quest_completed and collected_shards >= 3:
		var target_position: Vector3 = EtherWorld.REGION_POSITIONS[target_region]
		if player.global_position.distance_to(target_position) < 72.0:
			quest_completed = true
			energy = mini(100, energy + 25)
			_message_label.text = "اكتملت مهمتك الشخصية! مكافأة +25 طاقة."
			_save_progress()
	_update_hud()

func _update_hud() -> void:
	if _energy_label:
		_energy_label.text = "✦ الطاقة: " + str(energy) + " / 100"
	if _path_label:
		_path_label.text = "مسارك: " + (current_path if not current_path.is_empty() else "لم يُختَر")
	if _quest_label:
		var target_name: String = EtherWorld.REGION_NAMES[target_region]
		if quest_completed:
			_quest_label.text = "المهمة: اكتملت! • مكافأة +25 طاقة"
		else:
			_quest_label.text = "المهمة الشخصية: اجمع 3 شظايا ثم اذهب إلى " + target_name + " (" + str(collected_shards) + "/3)"

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load("user://ether_save.cfg") == OK:
		current_path = str(config.get_value("player", "path", ""))
		destiny_seed = str(config.get_value("player", "seed", ""))
		energy = int(config.get_value("player", "energy", 100))
		collected_shards = int(config.get_value("player", "shards", 0))
		quest_completed = bool(config.get_value("player", "quest_completed", false))
		var saved_position: Vector3 = config.get_value("player", "position", Vector3.ZERO)
		player.global_position = saved_position

func _load_progress_for_path(path: String) -> void:
	var config := ConfigFile.new()
	if config.load("user://ether_save.cfg") == OK and str(config.get_value("player", "path", "")) == path:
		destiny_seed = str(config.get_value("player", "seed", destiny_seed))
		energy = int(config.get_value("player", "energy", 100))
		collected_shards = int(config.get_value("player", "shards", 0))
		quest_completed = bool(config.get_value("player", "quest_completed", false))
		player.global_position = config.get_value("player", "position", Vector3(0, 2.2, 0))
	else:
		energy = 100
		collected_shards = 0
		quest_completed = false
		player.global_position = Vector3(0, 2.2, 0)

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "path", current_path)
	config.set_value("player", "seed", destiny_seed)
	config.set_value("player", "energy", energy)
	config.set_value("player", "shards", collected_shards)
	config.set_value("player", "quest_completed", quest_completed)
	config.set_value("player", "position", player.global_position)
	config.save("user://ether_save.cfg")
