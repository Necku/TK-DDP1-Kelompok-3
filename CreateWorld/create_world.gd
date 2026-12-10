extends Control

@onready var character_preview = $TileMap/TileMapLayer2/TextureRect
@onready var character_choice = $Sprite2D4/OptionButton

var current_character = 0
var current_direction = 3

var characters = [
	preload("res://Characters/Characters_free/Alex_idle_16x16.png"),
	preload("res://Characters/Characters_free/Amelia_idle_16x16.png"),
	preload("res://Characters/Characters_free/Adam_idle_16x16.png"),
	preload("res://Characters/Characters_free/Bob_idle_16x16.png")
]

func _ready():
	character_choice.clear()
	character_choice.add_item("Alex")
	character_choice.add_item("Amelia")
	character_choice.add_item("Adam")
	character_choice.add_item("Bob")

	update_character_preview()


func update_character_preview():
	var atlas = AtlasTexture.new()
	atlas.atlas = characters[current_character]

	var sheet_size = characters[current_character].get_size()
	var frame_width = sheet_size.x / 4

	atlas.region = Rect2(
		current_direction * frame_width,
		0,
		frame_width,
		sheet_size.y
	)

	character_preview.texture = atlas

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://LoadGame/load_game.tscn") # Replace with function body.


func _on_left_pressed() -> void:
	current_direction = (current_direction + 1) % 4
	update_character_preview() # Replace with function body.


func _on_right_pressed() -> void:
	current_direction = (current_direction + 3) % 4
	update_character_preview() # Replace with function body.


func _on_option_button_item_selected(index: int) -> void:
	current_character = index
	update_character_preview()# Replace with function body.

@onready var name_input = $Sprite2D3/PlayerName
@onready var university_input = $Sprite2D/University
@onready var major_input = $Sprite2D2/Major


func _on_create_pressed() -> void:
	GameManager.character_name = name_input.text
	GameManager.university = university_input.text
	GameManager.major = major_input.text
	GameManager.character_style = ["Alex", "Adam", "Amelia", "Bob"][current_character]
	GameManager.character_style = ["Alex", "Adam", "Amelia", "Bob"][$Sprite2D4/OptionButton.selected]

	get_tree().change_scene_to_file("res://World/Main/Main.tscn")# Replace with function body.
