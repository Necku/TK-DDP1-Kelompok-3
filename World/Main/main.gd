extends Node2D
## Main gameplay HUD and object-specific bedroom interactions.

const PANEL_TEXTURE := preload("res://UI/Assets/panel.png")
const GAME_FONT := preload("res://Start/Orange Kid.otf")
const INTERACTION_DISTANCE := 42.0

var hud: CanvasLayer
var clock_label: Label
var mood_bar: ProgressBar
var message_label: Label
var interaction_hint: Label
var status_panel: PanelContainer
var status_text: RichTextLabel
var interaction_panel: PanelContainer
var subject_picker: OptionButton
var duration_picker: OptionButton
var player: CharacterBody2D
var room: Node2D
var active_interactable := ""
var session_timer: Timer
var session_panel: PanelContainer
var session_label: Label
var session_mode := ""
var session_display_name := ""
var session_subject := 0
var session_duration_minutes := 0
var session_remaining_seconds := 0.0
var session_is_paused := false
var session_pause_button: Button
var session_stop_button: Button

func _ready() -> void:
	GameManager.set_clock_paused(false)
	GameManager.return_to_gameplay = false
	_build_hud()
	session_timer = Timer.new()
	session_timer.one_shot = true
	session_timer.timeout.connect(_on_session_timeout)
	add_child(session_timer)
	room = get_node_or_null("Test") as Node2D
	player = get_node_or_null("Char") as CharacterBody2D
	if player and player.has_signal("interact_requested"):
		player.interact_requested.connect(_on_player_interact)
	GameManager.state_changed.connect(_refresh_hud)
	GameManager.semester_finished.connect(_show_ending)
	_refresh_hud()

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	var top := PanelContainer.new()
	top.position = Vector2(12, 12)
	top.custom_minimum_size = Vector2(440, 90)
	top.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(top)
	var top_box := VBoxContainer.new()
	top.add_child(top_box)
	clock_label = _label("Week 1 / 16 | Monday | 07:00", 24)
	top_box.add_child(clock_label)
	var mood_row := HBoxContainer.new()
	top_box.add_child(mood_row)
	mood_row.add_child(_label("Mood", 20))
	mood_bar = ProgressBar.new()
	mood_bar.custom_minimum_size = Vector2(260, 22)
	mood_bar.max_value = 100
	mood_bar.show_percentage = false
	mood_row.add_child(mood_bar)

	var bottom := PanelContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_top = -74
	bottom.offset_bottom = -12
	bottom.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(bottom)
	message_label = _label("", 20)
	bottom.add_child(message_label)
	interaction_hint = _label("", 20)
	interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	interaction_hint.offset_top = -112
	interaction_hint.offset_bottom = -82
	root.add_child(interaction_hint)

	status_panel = PanelContainer.new()
	status_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	status_panel.position = Vector2(-270, -190)
	status_panel.custom_minimum_size = Vector2(540, 380)
	status_panel.add_theme_stylebox_override("panel", _panel_style())
	status_panel.visible = false
	root.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_panel.add_child(status_box)
	status_box.add_child(_label("STATUS & PROGRESS", 28))
	status_text = RichTextLabel.new()
	status_text.bbcode_enabled = true
	status_text.fit_content = true
	status_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	status_box.add_child(status_text)
	_add_button(status_box, "Save game", _save)
	_add_button(status_box, "Load game", _load)
	_add_button(status_box, "Options", _open_options)
	_add_button(status_box, "Save & leave", _save_and_leave)
	_add_button(status_box, "Close (Esc)", _toggle_status)

func _panel_style() -> StyleBox:
	var style := StyleBoxTexture.new()
	style.texture = PANEL_TEXTURE
	style.texture_margin_left = 14
	style.texture_margin_top = 14
	style.texture_margin_right = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _label(value: String, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", GAME_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.30, 0.10, 0.04))
	return label

func _add_button(parent: Node, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 34
	button.add_theme_font_override("font", GAME_FONT)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(callback)
	parent.add_child(button)

func _process(_delta: float) -> void:
	if is_instance_valid(session_panel) and not session_is_paused and session_timer and not session_timer.is_stopped():
		var remaining := int(ceil(session_timer.time_left))
		session_label.text = "%s\nTime remaining: %02d:%02d" % [session_display_name, int(remaining / 60), remaining % 60]
	if not is_instance_valid(interaction_hint) or is_instance_valid(interaction_panel) or is_instance_valid(session_panel) or status_panel.visible:
		return
	var nearby := _nearest_interactable()
	interaction_hint.text = "Press E to interact with %s" % nearby if not nearby.is_empty() else ""

func _refresh_hud() -> void:
	if not is_instance_valid(clock_label):
		return
	clock_label.text = "Week %d / 16  |  %s  |  %s" % [GameManager.week, GameManager.day_name(), GameManager.clock_text()]
	mood_bar.value = GameManager.mood
	message_label.text = GameManager.activity_message
	_update_status()

func _update_status() -> void:
	if not is_instance_valid(status_text):
		return
	var report := "[b]Week %d — %s %s[/b]\nMood: %d / 100\n\n" % [GameManager.week, GameManager.day_name(), GameManager.clock_text(), GameManager.mood]
	for i in 4:
		report += "[b]%s[/b]\nKnowledge: %d KP\nAssignment: %.0f | Quiz: %.0f | Midterm: %.0f | Final: %.0f\nOverall: %.1f / 100\n\n" % [
			GameManager.subjects[i], GameManager.knowledge[i], GameManager.assignment_grades[i],
			GameManager.quiz_grades[i], GameManager.midterm_grades[i], GameManager.final_grades[i],
			GameManager.subject_grade(i)]
	report += "Self-study time: %d minutes\nEstimated IPK: %.2f\n\nDaily: Gaming %d/3 | Eating %d/5 | Sleep %s" % [GameManager.self_study_minutes, GameManager.calculate_ipk(), GameManager.gaming_uses_today, GameManager.eating_uses_today, "used" if GameManager.slept_today else "available"]
	report += "\n\n[b]Class schedule[/b]\n"
	for session in GameManager.class_schedule:
		report += "%s %02d:00 — %s (%dh)\n" % [GameManager.day_name_for(int(session.day)), int(session.hour), GameManager.subjects[int(session.subject)], int(session.duration)]
	report += "\n[b]Past grades[/b]\n"
	for record in GameManager.grade_history:
		report += "Week %d — %s / %s: %.0f\n" % [int(record.week), str(record.subject), str(record.type), float(record.grade)]
	report += "\n[b]Assignment deadlines[/b]\n"
	for task in GameManager.assignment_tasks:
		if not bool(task.completed):
			report += "%s — due week %d\n" % [GameManager.subjects[int(task.subject)], int(task.due_week)]
	var quiz_weeks := [2, 4, 6, 10, 12, 14]
	for quiz_week in quiz_weeks:
		if quiz_week >= GameManager.week:
			var target := GameManager.quiz_requirement(quiz_week)
			report += "\n[b]Upcoming quiz — Week %d[/b]\nGrade-90 target: %d KP | Pass line: %d KP" % [quiz_week, target, int(ceil(float(target) * 0.6))]
			break
	status_text.text = report

func _selected_subject() -> int:
	if not is_instance_valid(subject_picker):
		return 0
	return clampi(subject_picker.selected, 0, max(0, GameManager.subjects.size() - 1))

func _add_subject_picker(parent: Node) -> void:
	parent.add_child(_label("Subject", 18))
	subject_picker = OptionButton.new()
	for subject in GameManager.subjects:
		subject_picker.add_item(subject)
	parent.add_child(subject_picker)
	parent.add_child(_label("Duration", 18))
	duration_picker = OptionButton.new()
	duration_picker.add_item("10 minutes", 10)
	duration_picker.add_item("30 minutes", 30)
	duration_picker.add_item("1 hour", 60)
	duration_picker.add_item("2 hours", 120)
	duration_picker.select(1)
	parent.add_child(duration_picker)

func _selected_duration() -> int:
	if not is_instance_valid(duration_picker):
		return 60
	return int(duration_picker.get_selected_id())

func _nearest_interactable() -> String:
	if not is_instance_valid(player):
		return ""
	var nearest_name := ""
	var nearest_distance := INTERACTION_DISTANCE
	for target in get_tree().get_nodes_in_group("bedroom_interactable"):
		if not is_instance_valid(target):
			continue
		var distance := player.global_position.distance_to(target.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_name = str(target.get("interaction_type"))
	return nearest_name

func _on_player_interact() -> void:
	if is_instance_valid(interaction_panel):
		_close_interaction()
		return
	if status_panel.visible:
		return
	active_interactable = _nearest_interactable()
	if active_interactable.is_empty():
		GameManager.activity_message = "Move closer to the bed, computer, or door to interact."
		_refresh_hud()
		return
	match active_interactable:
		"Bed": _show_bed_menu()
		"Computer": _show_computer_menu()
		"Door": _show_door_menu()

func _create_interaction_panel(title: String, min_height: float = 250.0) -> VBoxContainer:
	interaction_panel = PanelContainer.new()
	interaction_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	interaction_panel.position = Vector2(-210, -min_height / 2.0)
	interaction_panel.custom_minimum_size = Vector2(420, min_height)
	interaction_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(interaction_panel)
	var box := VBoxContainer.new()
	interaction_panel.add_child(box)
	box.add_child(_label(title, 28))
	_set_player_locked(true)
	GameManager.set_clock_paused(true)
	return box

func _show_bed_menu() -> void:
	var box := _create_interaction_panel("BED")
	box.add_child(_label("Do you want to sleep?", 20))
	if GameManager.sleep_has_schedule_overlap():
		box.add_child(_label("Warning: sleeping now overlaps a scheduled class or exam.", 17))
	_add_button(box, "Yes — Sleep (+50 mood)", func():
		GameManager.rest("sleep")
		_close_interaction()
	)
	_add_button(box, "No — Not now", _close_interaction)
	_focus_first_button(box)

func _show_computer_menu() -> void:
	var box := _create_interaction_panel("COMPUTER", 360.0)
	box.add_child(_label("Choose what you want to do.", 18))
	_add_subject_picker(box)
	_add_button(box, "Save before session", _save)
	_add_button(box, "Study", func():
		_start_timed_session("study", _selected_subject(), _selected_duration())
	)
	_add_button(box, "Gaming (+35 mood)", func():
		_start_timed_session("gaming", 0, _selected_duration())
	)
	if GameManager.has_any_assignment():
		_add_button(box, "Do assignment (minimum 1 hour)", func():
			_start_timed_session("assignment", _selected_subject(), _selected_duration())
		)
	else:
		box.add_child(_label("There are currently no assignments.", 18))
	_add_button(box, "Close", _close_interaction)
	_focus_first_button(box)

func _show_door_menu() -> void:
	var box := _create_interaction_panel("DOOR", 360.0)
	box.add_child(_label("Available departures", 18))
	var due_events := GameManager.get_due_schedule_events()
	if due_events.is_empty():
		box.add_child(_label("No class, quiz, or exam starts in 30 minutes.", 18))
	else:
		for event in due_events:
			var subject_index := int(event.subject)
			var kind := str(event.kind)
			var duration := int(event.duration)
			var title := "Go to %s %s (%dh)" % [GameManager.subjects[subject_index], kind, duration]
			_add_button(box, title, func():
				GameManager.complete_schedule_event(subject_index, kind, duration)
				_close_interaction()
			)
	_add_button(box, "Go eat (+20 mood, 30 min)", func():
		GameManager.rest("eat")
		_close_interaction()
	)
	_add_button(box, "Close", _close_interaction)
	_focus_first_button(box)

func _focus_first_button(container: Node) -> void:
	for child in container.get_children():
		if child is Button:
			(child as Button).grab_focus()
			return

func _start_timed_session(mode: String, subject_index: int, minutes: int) -> void:
	if mode == "gaming" and GameManager.gaming_uses_today >= 3:
		GameManager.activity_message = "You have reached today's gaming limit (3 sessions)."
		_refresh_hud()
		return
	if mode == "assignment" and not GameManager.has_assignment_for_subject(subject_index):
		GameManager.activity_message = "There are currently no assignments for this subject."
		_refresh_hud()
		return
	if mode == "assignment" and minutes < 60:
		GameManager.activity_message = "An assignment needs at least 1 hour."
		_refresh_hud()
		return
	if mode in ["study", "assignment"] and GameManager.mood < 30:
		GameManager.activity_message = "You need at least 30 mood to start this session."
		_refresh_hud()
		return
	_close_interaction()
	session_mode = mode
	session_subject = subject_index
	session_duration_minutes = minutes
	session_remaining_seconds = float(minutes * 60)
	session_is_paused = false
	session_panel = PanelContainer.new()
	session_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	session_panel.position = Vector2(-250, -150)
	session_panel.custom_minimum_size = Vector2(500, 300)
	session_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(session_panel)
	var box := VBoxContainer.new()
	session_panel.add_child(box)
	if mode == "study":
		session_display_name = "Studying %s" % GameManager.subjects[subject_index]
	elif mode == "assignment":
		session_display_name = "Working on %s assignment" % GameManager.subjects[subject_index]
	else:
		session_display_name = "Gaming session"
	session_label = _label("%s\nTime remaining: %02d:%02d" % [session_display_name, int(minutes / 60), (minutes % 60)], 26)
	box.add_child(session_label)
	session_pause_button = Button.new()
	session_pause_button.text = "Pause timer"
	session_pause_button.pressed.connect(_toggle_session_pause)
	box.add_child(session_pause_button)
	session_stop_button = Button.new()
	session_stop_button.text = "Stop timer"
	session_stop_button.pressed.connect(_ask_stop_session)
	box.add_child(session_stop_button)
	GameManager.set_clock_paused(true)
	_set_player_locked(true)
	session_timer.wait_time = session_remaining_seconds
	session_timer.start()
	session_pause_button.grab_focus()

func _toggle_session_pause() -> void:
	if not is_instance_valid(session_panel):
		return
	if session_is_paused:
		session_is_paused = false
		session_timer.wait_time = session_remaining_seconds
		session_timer.start()
		session_pause_button.text = "Pause timer"
	else:
		session_remaining_seconds = session_timer.time_left
		session_timer.stop()
		session_is_paused = true
		session_pause_button.text = "Resume timer"
		session_label.text = "%s\nPaused — %02d:%02d remaining" % [session_display_name, int(session_remaining_seconds / 60), int(session_remaining_seconds) % 60]

func _ask_stop_session() -> void:
	if not is_instance_valid(session_panel) or not session_pause_button.visible:
		return
	session_remaining_seconds = session_timer.time_left if not session_is_paused else session_remaining_seconds
	session_timer.stop()
	session_is_paused = true
	session_pause_button.visible = false
	session_stop_button.visible = false
	session_label.text = "Are you sure you want to stop the session?"
	var box := session_panel.get_child(0) as VBoxContainer
	_add_button(box, "Yes — stop timer", _confirm_stop_session)
	_add_button(box, "No — continue session", _cancel_stop_session)
	(box.get_child(box.get_child_count() - 2) as Button).grab_focus()

func _cancel_stop_session() -> void:
	if not is_instance_valid(session_panel):
		return
	var box := session_panel.get_child(0) as VBoxContainer
	for i in range(box.get_child_count() - 1, 2, -1):
		box.get_child(i).queue_free()
	session_pause_button.visible = true
	session_stop_button.visible = true
	session_is_paused = false
	session_pause_button.grab_focus()
	session_pause_button.text = "Pause timer"
	session_timer.wait_time = session_remaining_seconds
	session_timer.start()

func _confirm_stop_session() -> void:
	var elapsed := int(floor((float(session_duration_minutes * 60) - session_remaining_seconds) / 60.0))
	GameManager.finish_stopped_session(session_mode, elapsed)
	_end_timed_session()

func _on_session_timeout() -> void:
	if session_mode == "study":
		GameManager.study(session_subject, session_duration_minutes)
	elif session_mode == "assignment":
		GameManager.do_assignment(session_subject, session_duration_minutes)
	else:
		GameManager.complete_gaming_session(session_duration_minutes)
	_end_timed_session()

func _end_timed_session() -> void:
	if session_timer:
		session_timer.stop()
	if is_instance_valid(session_panel):
		session_panel.queue_free()
	session_panel = null
	session_label = null
	session_pause_button = null
	session_stop_button = null
	session_mode = ""
	session_display_name = ""
	session_is_paused = false
	GameManager.set_clock_paused(false)
	_set_player_locked(false)
	_refresh_hud()

func _close_interaction() -> void:
	if is_instance_valid(interaction_panel):
		interaction_panel.queue_free()
	interaction_panel = null
	subject_picker = null
	duration_picker = null
	active_interactable = ""
	_set_player_locked(status_panel.visible)
	GameManager.set_clock_paused(status_panel.visible)

func _set_player_locked(locked: bool) -> void:
	if is_instance_valid(player) and player.has_method("set_movement_locked"):
		player.set_movement_locked(locked)

func _toggle_status() -> void:
	if is_instance_valid(interaction_panel):
		_close_interaction()
	status_panel.visible = not status_panel.visible
	_set_player_locked(status_panel.visible)
	GameManager.set_clock_paused(status_panel.visible)
	_update_status()

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(session_panel):
		if event.is_action_pressed("ui_cancel"):
			_ask_stop_session()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_toggle_status()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(interaction_panel):
			_close_interaction()
		else:
			_toggle_status()
		get_viewport().set_input_as_handled()

func _open_options() -> void:
	GameManager.return_to_gameplay = true
	get_tree().change_scene_to_file("res://OptionsMenu/options_menu.tscn")

func _load() -> void:
	GameManager.set_clock_paused(true)
	GameManager.return_to_gameplay = true
	get_tree().change_scene_to_file("res://LoadGame/load_game.tscn")

func _save_and_leave() -> void:
	GameManager.save_game()
	GameManager.set_clock_paused(true)
	GameManager.return_to_gameplay = false
	get_tree().change_scene_to_file("res://Start/main_menu.tscn")

func _save() -> void:
	GameManager.activity_message = "Game saved." if GameManager.save_game() else "Could not save the game."
	GameManager.state_changed.emit()

func _show_ending() -> void:
	var ipk := GameManager.calculate_ipk()
	var ending := "Worst ending — try again next semester."
	if ipk >= 3.6:
		ending = "Best ending — you're really committed!"
	elif ipk >= 3.0:
		ending = "Great ending — you did a good job!"
	elif ipk >= 2.0:
		ending = "Mid ending — maybe try harder next time."
	GameManager.activity_message = "Semester complete! IPK: %.2f. %s" % [ipk, ending]
	GameManager.clock_paused = true
	_set_player_locked(true)
	var ending_panel := PanelContainer.new()
	ending_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ending_panel.position = Vector2(-250, -150)
	ending_panel.custom_minimum_size = Vector2(500, 300)
	ending_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(ending_panel)
	var ending_box := VBoxContainer.new()
	ending_panel.add_child(ending_box)
	ending_box.add_child(_label("SEMESTER COMPLETE", 34))
	ending_box.add_child(_label("Your final IPK: %.2f / 4.00" % ipk, 28))
	ending_box.add_child(_label(ending, 22))
	_add_button(ending_box, "Return to main menu", func():
		GameManager.return_to_gameplay = false
		get_tree().change_scene_to_file("res://Start/main_menu.tscn")
	)
	_refresh_hud()
