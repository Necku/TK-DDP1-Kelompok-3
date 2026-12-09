extends CharacterBody2D

const CHARACTERS = [
	preload("res://CreateWorld/Alex.tres"),
	preload("res://CreateWorld/Amelia.tres"),
	preload("res://CreateWorld/Adam.tres"),
	preload("res://CreateWorld/Bob.tres")
]

@onready var anim = $AnimatedSprite2D

const sped = 100

func _physics_process(delta):
	player_movement(delta)

func player_movement(_delta):
	# m = move
	var dir = Input.get_vector("ml", "mr", "mu", "md")
	if dir:
		velocity = dir * sped
		if abs(dir.x) > abs(dir.y):
			anim.play("walk_right" if dir.x > 0 else "walk_left")
		else:
			anim.play("walk_down" if dir.y > 0 else "walk_up")

	else:
		velocity = Vector2.ZERO
		anim.stop()
	move_and_slide()

func _ready():
	anim.sprite_frames = CHARACTERS[Global.selected_character]
	anim.play("idle_down")

func player():
	pass
