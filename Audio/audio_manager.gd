extends Node

@onready var menu_music = $MenuMusic
@onready var game_music = $GameMusic

var current_music = ""

func _ready():
	menu_music.bus = "Music"
	game_music.bus = "Master"

func play_menu_music():
	if current_music == "menu":
		return

	game_music.stop()
	menu_music.play()
	current_music = "menu"

func play_game_music():
	print("FUNCTION CALLED")
	print("Stream: ", game_music.stream)
	print("Playing before: ", game_music.playing)

	menu_music.stop()
	game_music.play()

	print("Playing after: ", game_music.playing)
	current_music = "game"
	
#func play_game_music():
	#if current_music == "game":
		#return

	#menu_music.stop()
	#game_music.play()
	#current_music = "game"
