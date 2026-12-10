extends Control

const FONT = preload("res://Start/Orange Kid.otf")
const PANEL_TEXTURE = preload("res://UI/Assets/panel.png")

var stage := 0
var character_name: LineEdit
var character_choice: OptionButton
var subject_fields: Array[LineEdit] = []
var preview: AnimatedSprite2D
var base_sprite_frames: SpriteFrames
var status_label: Label
var pending_subjects: Array[String] = []
var schedule_day_pickers: Array[OptionButton] = []
var schedule_hour_pickers: Array[OptionButton] = []
var schedule_durations: Array[int] = []
var schedule_subjects: Array[int] = []

func _ready() -> void:
	_build_character_stage()

func _panel_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PANEL_TEXTURE
	style.texture_margin_left = 14
	style.texture_margin_top = 14
	style.texture_margin_right = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style

func _label(value: String, size: int = 24) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.30, 0.10, 0.04))
	return label

func _button(value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(260, 48)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	return button

func _make_layout(title: String, subtitle: String) -> VBoxContainer:
	for child in get_children(): child.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.15, 0.13)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-280, -260)
	panel.custom_minimum_size = Vector2(560, 520)
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_label(title, 34))
	box.add_child(_label(subtitle, 18))
	return box

func _build_character_stage() -> void:
	stage = 0
	var box := _make_layout("CREATE YOUR CHARACTER", "Use the character base already included in the project.")
	box.add_child(_label("Character preview", 22))
	var preview_wrap := CenterContainer.new()
	preview_wrap.custom_minimum_size.y = 120
	box.add_child(preview_wrap)
	# Reuse the existing character sprite frames; no new art is introduced.
	var character_scene: PackedScene = load("res://Characters/Main character/Main character.tscn")
	var character = character_scene.instantiate()
	var character_sprite: AnimatedSprite2D = character.get_node("AnimatedSprite2D")
	base_sprite_frames = character_sprite.sprite_frames
	preview = AnimatedSprite2D.new()
	preview.scale = Vector2(2.2, 2.2)
	preview_wrap.add_child(preview)
	character.free()
	box.add_child(_label("Choose your character", 22))
	character_choice = OptionButton.new()
	for style_name in ["Alex", "Adam", "Amelia", "Bob"]:
		character_choice.add_item(style_name)
	character_choice.select(["Alex", "Adam", "Amelia", "Bob"].find(GameManager.character_style))
	character_choice.item_selected.connect(_on_character_choice_changed)
	box.add_child(character_choice)
	_update_character_preview()
	box.add_child(_label("Name your character", 22))
	character_name = LineEdit.new()
	character_name.placeholder_text = "Character name"
	character_name.text = GameManager.character_name
	box.add_child(character_name)
	box.add_child(_button("Continue to subjects", _build_subject_stage))
	box.add_child(_button("Back to save slots", func(): get_tree().change_scene_to_file("res://LoadGame/load_game.tscn")))

func _on_character_choice_changed(index: int) -> void:
	GameManager.character_style = ["Alex", "Adam", "Amelia", "Bob"][index]
	_update_character_preview()

func _update_character_preview() -> void:
	if not is_instance_valid(preview):
		return
	var atlas_texture: Texture2D = load("res://Characters/Characters_free/%s_16x16.png" % GameManager.character_style)
	var frames := base_sprite_frames.duplicate(true) as SpriteFrames
	for animation_name in frames.get_animation_names():
		for frame_index in range(frames.get_frame_count(animation_name)):
			var original = frames.get_frame_texture(animation_name, frame_index)
			if original is AtlasTexture:
				var replacement := original.duplicate() as AtlasTexture
				replacement.atlas = atlas_texture
				frames.set_frame(animation_name, frame_index, replacement, frames.get_frame_duration(animation_name, frame_index))
	preview.sprite_frames = frames
	preview.play("idle_down")

func _build_subject_stage() -> void:
	stage = 1
	if is_instance_valid(character_choice):
		GameManager.character_style = ["Alex", "Adam", "Amelia", "Bob"][character_choice.selected]
	if is_instance_valid(character_name):
		GameManager.character_name = character_name.text.strip_edges()
	if GameManager.character_name.is_empty(): GameManager.character_name = "Player"
	var box := _make_layout("CHOOSE YOUR SUBJECTS", "Enter exactly four subjects for your semester.")
	subject_fields.clear()
	for i in range(4):
		var field := LineEdit.new()
		field.placeholder_text = "Subject %d" % (i + 1)
		field.text = "" if GameManager.subjects[i].begins_with("Subject ") else GameManager.subjects[i]
		box.add_child(field)
		subject_fields.append(field)
	status_label = _label("", 18)
	box.add_child(status_label)
	box.add_child(_button("Configure class schedule", _start_day))
	box.add_child(_button("Back to character", _build_character_stage))

func _start_day() -> void:
	pending_subjects.clear()
	for i in range(4):
		var value := subject_fields[i].text.strip_edges()
		if value.is_empty():
			status_label.text = "Please enter all four subjects."
			return
		pending_subjects.append(value)
	GameManager.subjects = pending_subjects.duplicate()
	_build_schedule_stage()

func _build_schedule_stage() -> void:
	stage = 2
	# Start from the standard timetable, not whatever schedule is still in memory
	# from a previously loaded save (or an empty one on a fresh launch).
	GameManager.reset_class_schedule()
	var box := _make_layout("SET YOUR CLASS SCHEDULE", "Each subject needs two 2-hour classes and one 1-hour class. Start times: 08:00–17:00.")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	schedule_day_pickers.clear()
	schedule_hour_pickers.clear()
	schedule_durations.clear()
	schedule_subjects.clear()
	var day_names := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
	for subject_index in range(4):
		rows.add_child(_label(GameManager.subjects[subject_index], 22))
		for session_index in range(3):
			var duration := 1 if session_index == 2 else 2
			var row := HBoxContainer.new()
			var caption := _label("%dh class" % duration, 18)
			caption.custom_minimum_size.x = 100
			row.add_child(caption)
			var day_picker := OptionButton.new()
			for day_name in day_names:
				day_picker.add_item(day_name)
			day_picker.custom_minimum_size.x = 145
			row.add_child(day_picker)
			var hour_picker := OptionButton.new()
			for hour in range(8, 18):
				hour_picker.add_item("%02d:00" % hour, hour)
			var matching_sessions: Array[Dictionary] = []
			for existing in GameManager.class_schedule:
				if int(existing.subject) == subject_index and int(existing.duration) == duration:
					matching_sessions.append(existing)
			var matching_index := 0 if duration == 1 else session_index
			if matching_index < matching_sessions.size():
				var default_session: Dictionary = matching_sessions[matching_index]
				day_picker.select(int(default_session.day) - 1)
				for option_index in range(hour_picker.item_count):
					if hour_picker.get_item_id(option_index) == int(default_session.hour):
						hour_picker.select(option_index)
						break
			row.add_child(hour_picker)
			schedule_day_pickers.append(day_picker)
			schedule_hour_pickers.append(hour_picker)
			schedule_durations.append(duration)
			schedule_subjects.append(subject_index)
			rows.add_child(row)
	status_label = _label("", 18)
	box.add_child(status_label)
	box.add_child(_button("Start the day", _finish_setup))
	box.add_child(_button("Back to subjects", _build_subject_stage))

func _finish_setup() -> void:
	var chosen: Array[Dictionary] = []
	var occupied: Dictionary = {}
	# Midterm/final replace each 1-hour session with a 2-hour exam, so two
	# 1-hour sessions on the same day must start at least 2 hours apart.
	var exam_occupied: Dictionary = {}
	for i in range(schedule_day_pickers.size()):
		var day_number := schedule_day_pickers[i].selected + 1
		var hour := int(schedule_hour_pickers[i].get_selected_id())
		var duration := schedule_durations[i]
		for minute in range(hour * 60, (hour + duration) * 60, 30):
			var key := "%d:%d" % [day_number, minute]
			if occupied.has(key):
				status_label.text = "Two classes overlap. Please choose different times."
				return
			occupied[key] = true
		if duration == 1:
			for minute in range(hour * 60, (hour + 2) * 60, 30):
				var exam_key := "%d:%d" % [day_number, minute]
				if exam_occupied.has(exam_key):
					status_label.text = "Exams last 2 hours: keep 1-hour classes at least 2 hours apart on the same day."
					return
				exam_occupied[exam_key] = true
		chosen.append({"subject":schedule_subjects[i], "day":day_number, "hour":hour, "duration":duration})
	GameManager.new_game(pending_subjects)
	GameManager.class_schedule = chosen
	GameManager.save_slot()
	get_tree().change_scene_to_file("res://World/Main/Main.tscn")
