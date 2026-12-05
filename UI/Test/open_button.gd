extends Button
## Drop this scene anywhere and assign `menu` to your SkillsMenu node in the Inspector.

@export var menu: Control


func _ready() -> void:
	pressed.connect(_on_pressed)
	if menu == null:
		push_warning("OpenButton: 'menu' is not assigned.")

func _on_pressed() -> void:
	if menu:
		menu.open()
