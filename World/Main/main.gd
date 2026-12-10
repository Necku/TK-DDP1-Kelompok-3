extends Node2D
## Main gameplay HUD and object-specific bedroom interactions.

const PANEL_TEXTURE := preload("res://UI/Assets/panel.png")
const GAME_FONT := preload("res://Start/stairsnslabs.ttf")
const INTERACTION_DISTANCE := 42.0
## Set to false to disable the developer menu (key 3) in a release build.
const DEV_MENU_ENABLED := true
const MENU_WIDTH := 440.0
## Time-of-day lighting keyframes: [minute of day, tint colour, lamp strength].
## Dim from 19:00 (dusk) until 06:00 (dawn).
const LIGHT_KEYS := [
	[0, Color(0.50, 0.52, 0.76), 1.0],
	[300, Color(0.50, 0.52, 0.76), 1.0],
	[330, Color(0.74, 0.68, 0.82), 0.6],
	[360, Color(1.0, 0.94, 0.86), 0.15],
	[390, Color(1.0, 1.0, 1.0), 0.0],
	[1080, Color(1.0, 1.0, 1.0), 0.0],
	[1140, Color(1.0, 0.88, 0.74), 0.15],
	[1200, Color(0.70, 0.60, 0.76), 0.6],
	[1260, Color(0.50, 0.52, 0.76), 1.0],
	[1440, Color(0.50, 0.52, 0.76), 1.0],
]
const DURATION_CHOICES := [["10 minutes", 10], ["30 minutes", 30], ["1 hour", 60], ["2 hours", 120]]

var hud: CanvasLayer
var clock_label: Label
var mood_bar: ProgressBar
var message_label: Label
var interaction_hint: Label
var warning_label: Label
var warning_panel: PanelContainer
var status_panel: PanelContainer
var status_text: RichTextLabel
var progress_text: RichTextLabel
var calendar_grid: GridContainer
var calendar_week_label: Label
var status_pages: Dictionary = {}
var selected_calendar_week := 1
var master_volume_slider: HSlider
var music_volume_slider: HSlider
var display_ratio_picker: OptionButton
var last_weekend_warning_week := -1
var last_academic_warning_week := -1
var academic_event_active := false
var interaction_panel: PanelContainer
var subject_picker: OptionButton
var assignment_subject_picker: OptionButton
var duration_picker: OptionButton
var assignment_duration_picker: OptionButton
var gaming_duration_picker: OptionButton
var message_panel: PanelContainer
var status_first_tab: Button
var dev_panel: PanelContainer
var dev_name_labels: Array[Label] = []
var dev_kp_spins: Array[SpinBox] = []
var dev_assignment_spins: Array[SpinBox] = []
var dev_quiz_spins: Array[SpinBox] = []
var dev_midterm_spins: Array[SpinBox] = []
var dev_final_spins: Array[SpinBox] = []
var dev_week_spin: SpinBox
var dev_day_picker: OptionButton
var dev_hour_spin: SpinBox
var dev_mood_spin: SpinBox
var dev_status_label: Label
var ending_panel_node: PanelContainer
var night_tint: CanvasModulate
var lamp_light: PointLight2D
var monitor_light: PointLight2D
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
	_build_lighting()
	selected_calendar_week = GameManager.week
	session_timer = Timer.new()
	session_timer.one_shot = true
	session_timer.timeout.connect(_on_session_timeout)
	add_child(session_timer)
	room = get_node_or_null("Test") as Node2D
	player = get_node_or_null("Char") as CharacterBody2D
	# Keep the room's static tilemap behind the player at every Y position.
	# With root Y-sorting enabled, the room node's origin could otherwise sort
	# in front of the player when the player walked toward the top wall.
	if is_instance_valid(room):
		room.z_index = -1
		room.z_as_relative = false
	if is_instance_valid(player):
		player.z_index = 0
		player.z_as_relative = false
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
	root.theme = preload("res://UI/pixel_theme.tres")
	hud.add_child(root)

	var top := PanelContainer.new()
	top.position = Vector2(12, 12)
	top.custom_minimum_size = Vector2(330, 62)
	top.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(top)
	var top_box := VBoxContainer.new()
	top.add_child(top_box)
	clock_label = _label("Week 1 / 16  •  Monday  •  07:00", 14)
	top_box.add_child(clock_label)
	var mood_row := HBoxContainer.new()
	top_box.add_child(mood_row)
	mood_row.add_child(_label("MOOD", 12))
	mood_bar = ProgressBar.new()
	mood_bar.custom_minimum_size = Vector2(180, 12)
	mood_bar.max_value = 100
	mood_bar.show_percentage = false
	var mood_fill := StyleBoxFlat.new()
	mood_fill.bg_color = Color("d62828")
	mood_fill.set_border_width_all(1)
	mood_fill.border_color = Color("5a1a14")
	var mood_back := StyleBoxFlat.new()
	mood_back.bg_color = Color("8d8d8d")
	mood_back.set_border_width_all(1)
	mood_back.border_color = Color("5a1a14")
	mood_bar.add_theme_stylebox_override("fill", mood_fill)
	mood_bar.add_theme_stylebox_override("background", mood_back)
	mood_row.add_child(mood_bar)

	var bottom := PanelContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_top = -48
	bottom.offset_bottom = -8
	bottom.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(bottom)
	message_panel = bottom
	message_label = _label("", 13)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.clip_text = true
	bottom.add_child(message_label)
	interaction_hint = _label("", 12)
	interaction_hint.add_theme_color_override("font_color", Color.WHITE)
	interaction_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	interaction_hint.add_theme_constant_override("outline_size", 6)
	interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_hint.visible = false
	root.add_child(interaction_hint)
	warning_panel = PanelContainer.new()
	warning_panel.anchor_left = 0.5
	warning_panel.anchor_right = 0.5
	warning_panel.anchor_top = 0.0
	warning_panel.anchor_bottom = 0.0
	warning_panel.offset_left = -210
	warning_panel.offset_right = 210
	warning_panel.offset_top = 82
	warning_panel.offset_bottom = 132
	warning_panel.add_theme_stylebox_override("panel", _panel_style())
	warning_panel.visible = false
	root.add_child(warning_panel)
	warning_label = _label("", 12)
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning_label.custom_minimum_size = Vector2(0, 34)
	warning_panel.add_child(warning_label)

	status_panel = PanelContainer.new()
	status_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	# Larger pause menu: enough room for all seven calendar columns without
	# squeezing labels or clipping the week navigation.
	status_panel.position = Vector2(-560, -320)
	status_panel.custom_minimum_size = Vector2(1120, 640)
	status_panel.add_theme_stylebox_override("panel", _panel_style())
	status_panel.visible = false
	root.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	status_panel.add_child(status_box)
	status_box.add_child(_label("STUDENT MENU", 18))
	status_box.add_theme_constant_override("separation", 6)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	status_box.add_child(tabs)
	status_first_tab = _add_button(tabs, "Status", func(): _show_status_page("status"))
	_add_button(tabs, "Progress", func(): _show_status_page("progress"))
	_add_button(tabs, "Calendar", func(): _show_status_page("calendar"))
	_add_button(tabs, "Options", func(): _show_status_page("options"))

	var page_host := Control.new()
	page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_host.clip_contents = true
	status_box.add_child(page_host)

	var status_scroll := ScrollContainer.new()
	status_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_host.add_child(status_scroll)
	status_text = RichTextLabel.new()
	status_text.bbcode_enabled = true
	status_text.fit_content = true
	status_text.scroll_active = false
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_text.custom_minimum_size = Vector2(0, 0)
	status_text.add_theme_font_override("normal_font", GAME_FONT)
	status_text.add_theme_font_override("bold_font", GAME_FONT)
	status_text.add_theme_font_size_override("normal_font_size", 11)
	status_text.add_theme_constant_override("line_separation", 5)
	status_text.add_theme_color_override("default_color", Color(0.30, 0.10, 0.04))
	status_scroll.add_child(status_text)
	status_pages["status"] = status_scroll

	var progress_scroll := ScrollContainer.new()
	progress_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_host.add_child(progress_scroll)
	progress_text = RichTextLabel.new()
	progress_text.bbcode_enabled = true
	progress_text.fit_content = true
	progress_text.scroll_active = false
	progress_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	progress_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_text.custom_minimum_size = Vector2(0, 0)
	progress_text.add_theme_font_override("normal_font", GAME_FONT)
	progress_text.add_theme_font_override("bold_font", GAME_FONT)
	progress_text.add_theme_font_size_override("normal_font_size", 11)
	progress_text.add_theme_constant_override("line_separation", 5)
	progress_text.add_theme_color_override("default_color", Color(0.30, 0.10, 0.04))
	progress_scroll.add_child(progress_text)
	status_pages["progress"] = progress_scroll

	var calendar_page := VBoxContainer.new()
	calendar_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	calendar_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	calendar_page.clip_contents = true
	page_host.add_child(calendar_page)
	var calendar_nav := HBoxContainer.new()
	calendar_page.add_child(calendar_nav)
	_add_button(calendar_nav, "< Previous", func(): _change_calendar_week(-1))
	calendar_week_label = _label("WEEK 1 / 16", 15)
	calendar_week_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	calendar_nav.add_child(calendar_week_label)
	_add_button(calendar_nav, "Next >", func(): _change_calendar_week(1))
	var calendar_scroll := ScrollContainer.new()
	calendar_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	calendar_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	calendar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	calendar_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	calendar_page.add_child(calendar_scroll)
	calendar_grid = GridContainer.new()
	calendar_grid.columns = 7
	calendar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_grid.add_theme_constant_override("h_separation", 6)
	calendar_grid.add_theme_constant_override("v_separation", 6)
	calendar_scroll.add_child(calendar_grid)
	status_pages["calendar"] = calendar_page

	var options_page := VBoxContainer.new()
	options_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_host.add_child(options_page)
	options_page.add_child(_label("AUDIO", 16))
	options_page.add_child(_label("Master volume", 13))
	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0
	master_volume_slider.max_value = 100
	master_volume_slider.custom_minimum_size.y = 24
	master_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_volume_slider.value = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Master")) * 100.0
	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	options_page.add_child(master_volume_slider)
	options_page.add_child(_label("Music volume", 13))
	music_volume_slider = HSlider.new()
	music_volume_slider.min_value = 0
	music_volume_slider.max_value = 100
	music_volume_slider.custom_minimum_size.y = 24
	music_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var music_bus := AudioServer.get_bus_index("Music")
	music_volume_slider.value = AudioServer.get_bus_volume_linear(music_bus) * 100.0 if music_bus >= 0 else 100.0
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	options_page.add_child(music_volume_slider)
	options_page.add_child(_label("Display size", 13))
	display_ratio_picker = OptionButton.new()
	display_ratio_picker.add_item("1280 × 720  (16:9)")
	display_ratio_picker.add_item("1600 × 900  (16:9)")
	display_ratio_picker.add_item("1920 × 1080  (16:9)")
	display_ratio_picker.select(clampi(Global.display_ratio, 0, 2))
	display_ratio_picker.custom_minimum_size.y = 36
	display_ratio_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display_ratio_picker.item_selected.connect(_on_display_ratio_selected)
	options_page.add_child(display_ratio_picker)
	_add_button(options_page, "Save game", _save)
	_add_button(options_page, "Load game", _load)
	_add_button(options_page, "Save & leave", _save_and_leave)
	status_pages["options"] = options_page

	for page_name in status_pages:
		status_pages[page_name].visible = page_name == "status"
	_add_button(status_box, "Close (Esc)", _toggle_status)
	if DEV_MENU_ENABLED:
		_build_dev_menu(root)

func _calendar_card_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("ffd08a")
	style.border_color = Color("a94f20")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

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

func _focus_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(2)
	style.border_color = Color.WHITE
	return style

func _add_button(parent: Node, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 28
	button.add_theme_font_override("font", GAME_FONT)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("focus", _focus_style())
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _process(_delta: float) -> void:
	_check_calendar_notifications()
	if academic_event_active:
		if is_instance_valid(interaction_hint):
			interaction_hint.visible = false
		return
	if is_instance_valid(session_panel) and not session_is_paused and session_timer and not session_timer.is_stopped():
		var remaining := int(ceil(session_timer.time_left))
		session_label.text = "%s\nTime remaining: %02d:%02d" % [session_display_name, int(remaining / 60), remaining % 60]
	_update_interaction_hint()

func _update_interaction_hint() -> void:
	if not is_instance_valid(interaction_hint):
		return
	if is_instance_valid(interaction_panel) or is_instance_valid(session_panel) or status_panel.visible:
		interaction_hint.visible = false
		return
	var target := _nearest_interactable_node()
	if target == null:
		interaction_hint.visible = false
		return
	interaction_hint.text = "Press E to interact with %s" % str(target.get("interaction_type"))
	interaction_hint.reset_size()
	# Place the prompt over the object itself (world position -> screen position).
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * target.global_position
	var hint_pos := screen_pos - interaction_hint.size / 2.0
	hint_pos.x = clampf(hint_pos.x, 6.0, 1280.0 - interaction_hint.size.x - 6.0)
	hint_pos.y = clampf(hint_pos.y, 6.0, 720.0 - interaction_hint.size.y - 6.0)
	interaction_hint.position = hint_pos
	interaction_hint.visible = true

func _make_light(color: Color, radius: float, pos: Vector2) -> PointLight2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var light := PointLight2D.new()
	light.texture = texture
	light.texture_scale = radius * 2.0 / 256.0
	light.color = color
	light.energy = 0.0
	light.position = pos
	return light

func _build_lighting() -> void:
	# Tints the world only; the HUD lives on its own CanvasLayer and is unaffected.
	night_tint = CanvasModulate.new()
	night_tint.name = "DayNightTint"
	add_child(night_tint)
	lamp_light = _make_light(Color(1.0, 0.82, 0.52), 150.0, Vector2(0, 8))
	lamp_light.name = "RoomLamp"
	add_child(lamp_light)
	monitor_light = _make_light(Color(0.55, 0.9, 1.0), 48.0, Vector2(24, -40))
	monitor_light.name = "MonitorGlow"
	add_child(monitor_light)
	_update_lighting()

func _update_lighting() -> void:
	if not is_instance_valid(night_tint):
		return
	var minute := clampi(GameManager.minute_of_day, 0, 1440)
	var tint := Color.WHITE
	var strength := 0.0
	for i in range(LIGHT_KEYS.size() - 1):
		var from_key: Array = LIGHT_KEYS[i]
		var to_key: Array = LIGHT_KEYS[i + 1]
		if minute >= int(from_key[0]) and minute <= int(to_key[0]):
			var t := float(minute - int(from_key[0])) / float(maxi(1, int(to_key[0]) - int(from_key[0])))
			var from_color: Color = from_key[1]
			var to_color: Color = to_key[1]
			tint = from_color.lerp(to_color, t)
			strength = lerpf(float(from_key[2]), float(to_key[2]), t)
			break
	night_tint.color = tint
	lamp_light.energy = strength * 0.85
	monitor_light.energy = strength * 0.6

func _refresh_hud() -> void:
	if not is_instance_valid(clock_label):
		return
	clock_label.text = "Week %d / 16  •  %s  •  %s" % [GameManager.week, GameManager.day_name(), GameManager.clock_text()]
	mood_bar.value = GameManager.mood
	_update_lighting()
	message_label.text = GameManager.activity_message
	if is_instance_valid(message_panel):
		message_panel.visible = not GameManager.activity_message.is_empty()
	_update_status()

func _update_status() -> void:
	if not is_instance_valid(status_text):
		return
	var report := "[b]STUDENT PROFILE[/b]\nName: %s\nWeek %d / 16 — %s %s\nMood: %d / 100\nEstimated IPK: %.2f / 4.00\n\n[b]KNOWLEDGE POINTS[/b]\n" % [GameManager.character_name, GameManager.week, GameManager.day_name(), GameManager.clock_text(), GameManager.mood, GameManager.calculate_ipk()]
	for i in range(4):
		report += "%s: %d KP\n" % [GameManager.subjects[i], GameManager.knowledge[i]]
	report += "\n[b]CLASS SCHEDULE[/b]\n"
	for session in GameManager.class_schedule:
		report += "%s %02d:00 — %s (%dh)\n" % [GameManager.day_name_for(int(session.day)), int(session.hour), GameManager.subjects[int(session.subject)], int(session.duration)]
	report += "\n[b]UPCOMING ACADEMIC EVENTS[/b]\n"
	for quiz_week in [2, 4, 6, 10, 12, 14]:
		if quiz_week >= GameManager.week:
			report += "Quiz week %d — target for 90: %d KP\n" % [quiz_week, GameManager.quiz_requirement(quiz_week)]
			break
	if GameManager.week <= 8:
		report += "Midterm exams: Week 8\n"
	if GameManager.week <= 16:
		report += "Final exams: Week 16\n"
	status_text.text = report

	var progress := "[b]ACADEMIC PROGRESS[/b]\nCurrent semester: Week %d of 16\nEstimated IPK: %.2f / 4.00\nTotal assignments completed: %d\nSelf-study time: %d minutes\n\n[b]SUBJECT RESULTS[/b]\n" % [GameManager.week, GameManager.calculate_ipk(), GameManager.total_assignments, GameManager.self_study_minutes]
	for i in range(4):
		progress += "[b]%s[/b] — %d KP\nAssignment: %.0f | Quiz: %.0f | Midterm: %.0f | Final: %.0f\nWeighted subject grade: %.1f / 100\n\n" % [GameManager.subjects[i], GameManager.knowledge[i], GameManager.assignment_grades[i], GameManager.quiz_grades[i], GameManager.midterm_grades[i], GameManager.final_grades[i], GameManager.subject_grade(i)]
	progress += "[b]GRADE HISTORY[/b]\n"
	if GameManager.grade_history.is_empty():
		progress += "No grades recorded yet.\n"
	for record in GameManager.grade_history:
		progress += "Week %d — %s / %s: %.0f\n" % [int(record.get("week", 1)), str(record.get("subject", "")), str(record.get("type", "")), float(record.get("grade", 0.0))]
	progress += "\n[b]ASSIGNMENT TRACKER[/b]\n"
	if not GameManager.has_any_assignment():
		progress += "There are currently no assignments.\n"
	for task in GameManager.assignment_tasks:
		var task_status := "Completed" if bool(task.get("completed", false)) else "Due"
		progress += "%s — release W%d, due W%d — %s\n" % [GameManager.subjects[int(task.get("subject", 0))], int(task.get("release_week", 1)), int(task.get("due_week", 1)), task_status]
	progress_text.text = progress

func _show_status_page(page_name: String) -> void:
	for key in status_pages:
		status_pages[key].visible = key == page_name
	if page_name == "calendar":
		_render_calendar()

func _change_calendar_week(amount: int) -> void:
	selected_calendar_week = clampi(selected_calendar_week + amount, 1, 16)
	_render_calendar()

func _calendar_label(text: String, size: int) -> Label:
	var label := _label(text, size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Give autowrap a real width to wrap against; without it the label can
	# collapse to a sliver and the card looks empty.
	label.custom_minimum_size = Vector2(100, 0)
	return label

func _render_calendar() -> void:
	if not is_instance_valid(calendar_grid):
		return
	# A save with a missing/empty schedule should never produce a blank calendar.
	GameManager.ensure_class_schedule()
	selected_calendar_week = clampi(selected_calendar_week, 1, 16)
	calendar_week_label.text = "WEEK %d / 16%s" % [selected_calendar_week, "  (CURRENT)" if selected_calendar_week == GameManager.week else ""]
	# Remove cards immediately (not queue_free) so quick week changes never
	# leave stale controls in the grid.
	for child in calendar_grid.get_children():
		calendar_grid.remove_child(child)
		child.free()
	var schedule: Array = GameManager.class_schedule
	var exam_week := selected_calendar_week == 8 or selected_calendar_week == 16
	var day_names := ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
	for day_index in range(1, 8):
		var day_panel := PanelContainer.new()
		day_panel.custom_minimum_size = Vector2(130, 330)
		day_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day_panel.clip_contents = true
		day_panel.add_theme_stylebox_override("panel", _calendar_card_style())
		calendar_grid.add_child(day_panel)
		var day_box := VBoxContainer.new()
		day_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day_box.add_theme_constant_override("separation", 6)
		day_panel.add_child(day_box)
		var day_title := _calendar_label(day_names[day_index - 1], 13)
		day_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		day_box.add_child(day_title)
		day_box.add_child(HSeparator.new())
		if day_index > 5:
			day_box.add_child(_calendar_label("WEEKEND\nNo classes", 11))
		else:
			var events: Array[Dictionary] = []
			for session in schedule:
				if not (session is Dictionary) or int(session.get("day", -1)) != day_index:
					continue
				var subject_id := int(session.get("subject", -1))
				if subject_id < 0 or subject_id >= GameManager.subjects.size():
					continue
				var duration := int(session.get("duration", 1))
				var event_name := "Class"
				if duration == 1:
					if selected_calendar_week == 8:
						event_name = "Midterm"
						duration = 2
					elif selected_calendar_week == 16:
						event_name = "Final"
						duration = 2
					elif selected_calendar_week in [2, 4, 6, 10, 12, 14]:
						event_name = "Quiz"
				elif exam_week:
					# Regular 2-hour classes do not run in midterm/final weeks.
					continue
				events.append({"hour": int(session.get("hour", 8)), "duration": duration, "name": event_name, "subject": GameManager.subjects[subject_id]})
			events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.hour) < int(b.hour))
			for event in events:
				day_box.add_child(_calendar_label("%02d:00-%02d:00\n%s\n%s" % [int(event.hour), int(event.hour) + int(event.duration), event.name, event.subject], 11))
			var has_due := false
			if day_index == 5:
				for task in GameManager.assignment_tasks:
					var task_subject := int(task.get("subject", -1))
					if int(task.get("due_week", -1)) == selected_calendar_week and task_subject >= 0 and task_subject < GameManager.subjects.size() and not bool(task.get("completed", false)):
						day_box.add_child(_calendar_label("DUE: %s" % GameManager.subjects[task_subject], 11))
						has_due = true
			if events.is_empty() and not has_due:
				day_box.add_child(_calendar_label("No scheduled events", 11))
		if selected_calendar_week == GameManager.week and day_index == GameManager.day:
			day_panel.modulate = Color(1.0, 0.88, 0.62)

func _on_master_volume_changed(value: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_linear(bus, value / 100.0)

func _on_music_volume_changed(value: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_volume_linear(bus, value / 100.0)

func _on_display_ratio_selected(index: int) -> void:
	Global.display_ratio = index
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sizes[clampi(index, 0, sizes.size() - 1)])

func _check_calendar_notifications() -> void:
	if academic_event_active or not is_instance_valid(warning_panel):
		return
	# Academic reminders are daily-start events: they appear on Monday after
	# the midnight rollover, once per relevant week, and pause play until E.
	if GameManager.day != 1 or GameManager.week == last_academic_warning_week:
		return
	var event_text := ""
	if GameManager.week in [1, 3, 5, 9, 11, 13]:
		event_text = "QUIZ REMINDER\nQuiz week is coming up. Review your knowledge points and prepare."
	elif GameManager.week == 7:
		event_text = "MIDTERM REMINDER\nMidterm exams begin this week. Check your class schedule."
	elif GameManager.week == 15:
		event_text = "FINAL EXAM REMINDER\nFinal exams begin this week. Check your class schedule."
	if not event_text.is_empty():
		last_academic_warning_week = GameManager.week
		_show_academic_event(event_text)

func _show_academic_event(event_text: String) -> void:
	academic_event_active = true
	warning_panel.anchor_left = 0.5
	warning_panel.anchor_right = 0.5
	warning_panel.anchor_top = 0.5
	warning_panel.anchor_bottom = 0.5
	warning_panel.offset_left = -220
	warning_panel.offset_right = 220
	warning_panel.offset_top = -64
	warning_panel.offset_bottom = 64
	warning_panel.visible = true
	warning_label.text = event_text + "\n\nPress E to acknowledge and continue"
	warning_label.custom_minimum_size = Vector2(390, 92)
	_set_player_locked(true)
	GameManager.set_clock_paused(true)

func _dismiss_academic_event() -> void:
	academic_event_active = false
	warning_panel.visible = false
	warning_label.custom_minimum_size = Vector2(0, 34)
	var should_stay_locked := status_panel.visible or is_instance_valid(interaction_panel) or is_instance_valid(session_panel)
	_set_player_locked(should_stay_locked)
	GameManager.set_clock_paused(should_stay_locked)

func _selected_subject() -> int:
	if not is_instance_valid(subject_picker):
		return 0
	return clampi(subject_picker.selected, 0, max(0, GameManager.subjects.size() - 1))

func _style_picker(picker: OptionButton) -> void:
	picker.add_theme_font_override("font", GAME_FONT)
	picker.add_theme_font_size_override("font_size", 13)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size.y = 30
	picker.add_theme_stylebox_override("focus", _focus_style())
	var popup := picker.get_popup()
	popup.add_theme_font_override("font", GAME_FONT)
	popup.add_theme_font_size_override("font_size", 13)

func _make_duration_picker(choices: Array, default_index: int) -> OptionButton:
	var picker := OptionButton.new()
	_style_picker(picker)
	for choice in choices:
		picker.add_item(str(choice[0]), int(choice[1]))
	picker.select(clampi(default_index, 0, choices.size() - 1))
	return picker

func _menu_label(text: String, size: int = 13) -> Label:
	var label := _label(text, size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A real width keeps long text wrapping inside the panel instead of
	# stretching the panel past the screen edge.
	label.custom_minimum_size = Vector2(MENU_WIDTH - 40.0, 0)
	return label

func _section_header(parent: Node, text: String) -> void:
	parent.add_child(HSeparator.new())
	parent.add_child(_label(text, 14))

func _selected_duration() -> int:
	if not is_instance_valid(duration_picker):
		return 60
	return int(duration_picker.get_selected_id())

func _nearest_interactable_node() -> Node2D:
	if not is_instance_valid(player):
		return null
	var nearest: Node2D = null
	var nearest_distance := INTERACTION_DISTANCE
	var player_feet := player.global_position + Vector2(0, 7)
	for target in get_tree().get_nodes_in_group("bedroom_interactable"):
		if not is_instance_valid(target):
			continue
		var distance := player_feet.distance_to(target.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = target
	return nearest

func _nearest_interactable() -> String:
	var target := _nearest_interactable_node()
	return "" if target == null else str(target.get("interaction_type"))

func _on_player_interact() -> void:
	if academic_event_active:
		return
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

func _create_interaction_panel(title: String) -> VBoxContainer:
	interaction_panel = PanelContainer.new()
	# Controls added straight to the CanvasLayer do not inherit the HUD theme.
	interaction_panel.theme = preload("res://UI/pixel_theme.tres")
	interaction_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	# Size to the content and grow outwards so the panel stays centred.
	interaction_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	interaction_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	interaction_panel.custom_minimum_size = Vector2(MENU_WIDTH, 0)
	interaction_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(interaction_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	interaction_panel.add_child(box)
	box.add_child(_label(title, 20))
	_set_player_locked(true)
	GameManager.set_clock_paused(true)
	return box

func _show_bed_menu() -> void:
	var box := _create_interaction_panel("BED")
	box.add_child(_menu_label("Do you want to sleep?", 14))
	if GameManager.slept_today:
		box.add_child(_menu_label("You've already slept today. You can sleep again after midnight.", 12))
	else:
		if GameManager.sleep_has_schedule_overlap():
			box.add_child(_menu_label("Warning: sleeping overlaps a scheduled class or exam.", 12))
		_add_button(box, "Yes — Sleep (+50 mood, 6 hours)", func():
			GameManager.rest("sleep")
			_close_interaction()
		)
	_add_button(box, "No — Not now", _close_interaction)
	_focus_first_button(box)

func _no_assignment_text() -> String:
	var text := "There are currently no assignments."
	# Assignments are released at the start of every odd week (up to week 15).
	var next_week := GameManager.week + 1 if GameManager.week % 2 == 0 else GameManager.week + 2
	if next_week <= 15:
		text += " The next ones are released in week %d." % next_week
	return text

func _show_computer_menu() -> void:
	var box := _create_interaction_panel("COMPUTER")
	_add_button(box, "Save before session", _save)

	_section_header(box, "STUDY")
	subject_picker = OptionButton.new()
	_style_picker(subject_picker)
	for i in range(GameManager.subjects.size()):
		subject_picker.add_item(GameManager.subjects[i], i)
	duration_picker = _make_duration_picker(DURATION_CHOICES, 1)
	var study_row := HBoxContainer.new()
	study_row.add_theme_constant_override("separation", 6)
	box.add_child(study_row)
	study_row.add_child(subject_picker)
	study_row.add_child(duration_picker)
	_add_button(box, "Study", func():
		_start_timed_session("study", _selected_subject(), _selected_duration())
	)

	_section_header(box, "ASSIGNMENT")
	var assignment_ready := false
	if GameManager.has_any_assignment():
		assignment_subject_picker = OptionButton.new()
		_style_picker(assignment_subject_picker)
		for i in range(GameManager.subjects.size()):
			if GameManager.has_assignment_for_subject(i):
				assignment_subject_picker.add_item(GameManager.subjects[i], i)
		assignment_ready = assignment_subject_picker.item_count > 0
	if assignment_ready:
		# Assignments need at least one hour, so only offer 1 h and 2 h.
		assignment_duration_picker = _make_duration_picker(DURATION_CHOICES.slice(2), 0)
		var assignment_row := HBoxContainer.new()
		assignment_row.add_theme_constant_override("separation", 6)
		box.add_child(assignment_row)
		assignment_row.add_child(assignment_subject_picker)
		assignment_row.add_child(assignment_duration_picker)
		_add_button(box, "Do assignment (minimum 1 hour)", func():
			if is_instance_valid(assignment_subject_picker) and assignment_subject_picker.item_count > 0:
				var assignment_subject := assignment_subject_picker.get_selected_id()
				var minutes := maxi(60, int(assignment_duration_picker.get_selected_id()))
				_start_timed_session("assignment", assignment_subject, minutes)
		)
	else:
		if is_instance_valid(assignment_subject_picker):
			assignment_subject_picker.free()
		assignment_subject_picker = null
		box.add_child(_menu_label(_no_assignment_text(), 12))

	_section_header(box, "GAMING")
	gaming_duration_picker = _make_duration_picker(DURATION_CHOICES, 1)
	box.add_child(gaming_duration_picker)
	_add_button(box, "Gaming (+35 mood)", func():
		if is_instance_valid(gaming_duration_picker):
			_start_timed_session("gaming", 0, int(gaming_duration_picker.get_selected_id()))
	)

	box.add_child(HSeparator.new())
	_add_button(box, "Close", _close_interaction)
	_focus_first_button(box)

func _show_door_menu() -> void:
	var box := _create_interaction_panel("DOOR")
	var due_events := GameManager.get_due_schedule_events()
	if due_events.is_empty():
		box.add_child(_menu_label("Nothing to check in for right now. Classes, quizzes and exams open 30 minutes before they start.", 12))
	else:
		box.add_child(_menu_label("Available departures", 13))
		for event in due_events:
			var subject_index := int(event.subject)
			var kind := str(event.kind)
			var duration := int(event.duration)
			var title := "Go to %s %s (%dh)" % [GameManager.subjects[subject_index], kind, duration]
			_add_button(box, title, func():
				GameManager.complete_schedule_event(subject_index, kind, duration)
				_close_interaction()
			)
	var eats_left := GameManager.MAX_EATS_PER_DAY - GameManager.eating_uses_today
	if eats_left > 0:
		_add_button(box, "Go eat (+20 mood, 30 min) [%d left today]" % eats_left, func():
			GameManager.rest("eat")
			_close_interaction()
		)
	else:
		box.add_child(_menu_label("You've already eaten %d times today. You can eat again after midnight." % GameManager.MAX_EATS_PER_DAY, 12))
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
	session_panel.theme = preload("res://UI/pixel_theme.tres")
	session_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	session_panel.position = Vector2(-210, -115)
	session_panel.custom_minimum_size = Vector2(420, 230)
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
	session_label = _label("%s\nTime remaining: %02d:%02d" % [session_display_name, int(minutes / 60), (minutes % 60)], 18)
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
	assignment_subject_picker = null
	duration_picker = null
	assignment_duration_picker = null
	gaming_duration_picker = null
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
	if status_panel.visible and is_instance_valid(status_first_tab):
		status_first_tab.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if DEV_MENU_ENABLED and is_instance_valid(dev_panel):
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_3 or event.keycode == KEY_KP_3):
			if dev_panel.visible:
				_close_dev_menu()
			elif _can_open_dev_menu():
				_open_dev_menu()
			get_viewport().set_input_as_handled()
			return
		if dev_panel.visible:
			if event.is_action_pressed("ui_cancel"):
				_close_dev_menu()
			get_viewport().set_input_as_handled()
			return
	if academic_event_active:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
			_dismiss_academic_event()
			get_viewport().set_input_as_handled()
		return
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
	_show_status_page("options")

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
	if is_instance_valid(ending_panel_node):
		ending_panel_node.free()
	var ending_panel := PanelContainer.new()
	ending_panel_node = ending_panel
	ending_panel.theme = preload("res://UI/pixel_theme.tres")
	ending_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ending_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ending_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	ending_panel.custom_minimum_size = Vector2(MENU_WIDTH, 0)
	ending_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(ending_panel)
	var ending_box := VBoxContainer.new()
	ending_panel.add_child(ending_box)
	ending_box.add_theme_constant_override("separation", 8)
	ending_box.add_child(_label("SEMESTER COMPLETE", 21))
	ending_box.add_child(_menu_label("Your final IPK: %.2f / 4.00" % ipk, 17))
	ending_box.add_child(_menu_label(ending, 13))
	var menu_button := _add_button(ending_box, "Return to main menu", func():
		GameManager.return_to_gameplay = false
		get_tree().change_scene_to_file("res://Start/main_menu.tscn")
	)
	menu_button.grab_focus.call_deferred()
	_refresh_hud()

# ---------------------------------------------------------------- dev menu
func _dev_spin(min_value: float, max_value: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = 1
	spin.custom_minimum_size = Vector2(96, 28)
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin

func _build_dev_menu(root: Control) -> void:
	dev_panel = PanelContainer.new()
	dev_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dev_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dev_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dev_panel.custom_minimum_size = Vector2(740, 0)
	dev_panel.add_theme_stylebox_override("panel", _panel_style())
	dev_panel.visible = false
	root.add_child(dev_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	dev_panel.add_child(box)
	box.add_child(_label("DEV MENU  (3 or Esc to close)", 18))

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for header in ["Subject", "Knowledge", "Assignment", "Quiz", "Midterm", "Final"]:
		grid.add_child(_label(header, 12))
	for i in range(GameManager.SUBJECT_COUNT):
		var name_label := _label("", 12)
		name_label.custom_minimum_size.x = 110
		name_label.clip_text = true
		dev_name_labels.append(name_label)
		grid.add_child(name_label)
		var kp_spin := _dev_spin(0, 99999)
		var assignment_spin := _dev_spin(0, 100)
		var quiz_spin := _dev_spin(0, 100)
		var midterm_spin := _dev_spin(0, 100)
		var final_spin := _dev_spin(0, 100)
		dev_kp_spins.append(kp_spin)
		dev_assignment_spins.append(assignment_spin)
		dev_quiz_spins.append(quiz_spin)
		dev_midterm_spins.append(midterm_spin)
		dev_final_spins.append(final_spin)
		for spin in [kp_spin, assignment_spin, quiz_spin, midterm_spin, final_spin]:
			grid.add_child(spin)

	box.add_child(HSeparator.new())
	var time_grid := GridContainer.new()
	time_grid.columns = 8
	time_grid.add_theme_constant_override("h_separation", 6)
	box.add_child(time_grid)
	time_grid.add_child(_label("Week", 12))
	dev_week_spin = _dev_spin(1, GameManager.SEMESTER_WEEKS)
	time_grid.add_child(dev_week_spin)
	time_grid.add_child(_label("Day", 12))
	dev_day_picker = OptionButton.new()
	_style_picker(dev_day_picker)
	for day_number in range(1, 8):
		dev_day_picker.add_item(GameManager.day_name_for(day_number), day_number)
	time_grid.add_child(dev_day_picker)
	time_grid.add_child(_label("Hour", 12))
	dev_hour_spin = _dev_spin(0, 23)
	time_grid.add_child(dev_hour_spin)
	time_grid.add_child(_label("Mood", 12))
	dev_mood_spin = _dev_spin(0, 100)
	time_grid.add_child(dev_mood_spin)

	dev_status_label = _label("Edit values, then press Apply.", 11)
	box.add_child(dev_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	box.add_child(buttons)
	var apply_button := _add_button(buttons, "Apply", _dev_apply)
	apply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var apply_close := _add_button(buttons, "Apply & close", func():
		_dev_apply()
		_close_dev_menu()
	)
	apply_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var end_button := _add_button(buttons, "Show ending", _dev_show_ending)
	end_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_button := _add_button(buttons, "Close", _close_dev_menu)
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _can_open_dev_menu() -> bool:
	return not academic_event_active and not is_instance_valid(interaction_panel) and not is_instance_valid(session_panel) and not status_panel.visible

func _dev_load_values() -> void:
	for i in range(GameManager.SUBJECT_COUNT):
		dev_name_labels[i].text = GameManager.subjects[i]
		dev_kp_spins[i].value = GameManager.knowledge[i]
		dev_assignment_spins[i].value = GameManager.assignment_grades[i]
		dev_quiz_spins[i].value = GameManager.quiz_grades[i]
		dev_midterm_spins[i].value = GameManager.midterm_grades[i]
		dev_final_spins[i].value = GameManager.final_grades[i]
	dev_week_spin.value = GameManager.week
	dev_day_picker.select(clampi(GameManager.day - 1, 0, 6))
	dev_hour_spin.value = int(GameManager.minute_of_day / 60)
	dev_mood_spin.value = GameManager.mood

func _open_dev_menu() -> void:
	_dev_load_values()
	dev_status_label.text = "Edit values, then press Apply."
	dev_panel.visible = true
	_set_player_locked(true)
	GameManager.set_clock_paused(true)
	dev_kp_spins[0].get_line_edit().grab_focus.call_deferred()

func _close_dev_menu() -> void:
	dev_panel.visible = false
	var keep_locked := status_panel.visible or GameManager.semester_done
	_set_player_locked(keep_locked)
	GameManager.set_clock_paused(keep_locked)

func _spin_values(spins: Array[SpinBox]) -> Array:
	var values: Array = []
	for spin in spins:
		values.append(spin.value)
	return values

func _dev_apply() -> void:
	GameManager.dev_apply_state(
		_spin_values(dev_kp_spins), _spin_values(dev_assignment_spins), _spin_values(dev_quiz_spins),
		_spin_values(dev_midterm_spins), _spin_values(dev_final_spins),
		int(dev_week_spin.value), dev_day_picker.get_selected_id(), int(dev_hour_spin.value), int(dev_mood_spin.value))
	selected_calendar_week = GameManager.week
	GameManager.activity_message = "Dev values applied."
	GameManager.state_changed.emit()
	if is_instance_valid(dev_status_label):
		dev_status_label.text = "Applied. IPK is now %.2f." % GameManager.calculate_ipk()

func _dev_show_ending() -> void:
	_dev_apply()
	_close_dev_menu()
	GameManager.dev_end_semester()
