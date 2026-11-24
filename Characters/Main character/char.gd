extends CharacterBody2D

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

func player():
	pass
