extends Button
## Opens the SkillsMenu and hides itself while the menu is open.
## If `menu` isn't assigned, it finds the menu automatically.

@export var menu: Control


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE # so Space/Enter in-game won't press it
	pressed.connect(_on_pressed)
	_bind_menu.call_deferred()


func _bind_menu() -> void:
	if menu == null:
		menu = get_tree().get_first_node_in_group("skills_menu") as Control
	if menu == null:
		push_warning("OpenButton: no SkillsMenu found. Assign 'menu' in the Inspector.")
		return
	menu.connect("opened", hide)
	menu.connect("closed", show)
	visible = not menu.visible


func _on_pressed() -> void:
	if menu:
		menu.call("open")
