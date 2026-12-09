extends Control

const FONT = preload("res://Start/Orange Kid.otf")
const PANEL_TEXTURE = preload("res://UI/Assets/panel.png")

func _ready() -> void:
	_build_screen()

func _panel_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PANEL_TEXTURE
	style.texture_margin_left = 14
	style.texture_margin_top = 14
	style.texture_margin_right = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

func _label(text_value: String, size: int = 24) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.30, 0.10, 0.04))
	return label

func _button(text_value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(300, 54)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 23)
	button.pressed.connect(callback)
	return button

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = Color(0.16, 0.15, 0.13)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-245, -260)
	panel.custom_minimum_size = Vector2(490, 520)
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_label("CHOOSE A SAVE FILE", 34))
	box.add_child(_label("Select a slot to continue or create a new game.", 18))

	for slot in range(1, 4):
		var slot_box := VBoxContainer.new()
		var info := GameManager.get_slot_summary(slot)
		var title := "SAVE SLOT %d — EMPTY" % slot
		if info.get("exists", false):
			title = "SAVE SLOT %d — %s | WEEK %s" % [
				slot,
				str(info.get("character_name", "Player")),
				str(info.get("week", 1))
			]
		slot_box.add_child(_label(title, 20))

		var actions := HBoxContainer.new()
		actions.alignment = BoxContainer.ALIGNMENT_CENTER
		var load_button := _button("Load", func(): _load_slot(slot))
		load_button.custom_minimum_size.x = 130
		load_button.disabled = not info.get("exists", false)
		actions.add_child(load_button)
		var new_button := _button("New Game", func(): _new_slot(slot))
		new_button.custom_minimum_size.x = 150
		actions.add_child(new_button)
		slot_box.add_child(actions)
		box.add_child(slot_box)

	box.add_child(_button("Back", func():
		if GameManager.return_to_gameplay:
			GameManager.return_to_gameplay = false
			get_tree().change_scene_to_file("res://World/Main/Main.tscn")
		else:
			get_tree().change_scene_to_file("res://Start/main_menu.tscn")
	))

func _new_slot(slot: int) -> void:
	GameManager.selected_slot = slot
	GameManager.reset_for_new_game()
	get_tree().change_scene_to_file("res://Setup/setup_flow.tscn")

func _load_slot(slot: int) -> void:
	if GameManager.load_slot(slot):
		get_tree().change_scene_to_file("res://World/Main/Main.tscn")
