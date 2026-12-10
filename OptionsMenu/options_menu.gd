extends Control

@onready var master_slider = $TileMap/Volume
@onready var ratio_option = $TileMap/OptionButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var music_bus = AudioServer.get_bus_index("Music")
	master_slider.value = AudioServer.get_bus_volume_linear(music_bus) * 100
	ratio_option.select(Global.display_ratio)
# Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_back_pressed() -> void:
	if GameManager.return_to_gameplay:
		GameManager.return_to_gameplay = false
		get_tree().change_scene_to_file("res://World/Main/Main.tscn")
	else:
		get_tree().change_scene_to_file("res://Start/main_menu.tscn")
	

# Replace with function body.


func _on_volume_value_changed(value: float) -> void:
	var music_bus = AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_linear(music_bus, value / 100.0)


func _on_option_button_item_selected(index: int) -> void:
	Global.display_ratio = index
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	GameManager.apply_window_size(sizes[clampi(index, 0, sizes.size() - 1)])
