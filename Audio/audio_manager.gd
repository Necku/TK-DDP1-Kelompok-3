extends Node

@onready var menu_music = $MenuMusic
@onready var game_music = $GameMusic

var current_music = ""

func _ready():
	menu_music.bus = "Music"
	game_music.bus = "Music"


func play_menu_music():
	if current_music == "menu":
		return

	game_music.stop()
	menu_music.play()
	current_music = "menu"

func play_game_music():
	if current_music == "game" and game_music.playing:
		return
	menu_music.stop()
	game_music.play()
	current_music = "game"
