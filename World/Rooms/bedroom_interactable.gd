extends Area2D
## Visible placeholder prop and proximity target for bedroom interactions.
@export_enum("Bed", "Computer", "Door") var interaction_type: String = "Bed"

func _ready() -> void:
	add_to_group("bedroom_interactable")
	monitoring = true
	monitorable = true
	queue_redraw()

func _draw() -> void:
	# Temporary pixel-art placeholders; replace the drawing with sprites when assets exist.
	match interaction_type:
		"Bed":
			draw_rect(Rect2(-22, -13, 44, 30), Color("5a2d1c"))
			draw_rect(Rect2(-19, -10, 38, 24), Color("c58b55"))
			draw_rect(Rect2(-17, -9, 13, 10), Color("f2d7a5"))
			draw_rect(Rect2(-2, -8, 19, 19), Color("9e4b35"))
			draw_rect(Rect2(-22, 13, 44, 3), Color("32180f"))
		"Computer":
			draw_rect(Rect2(-23, -12, 46, 25), Color("68432b"))
			draw_rect(Rect2(-10, -19, 20, 15), Color("302b35"))
			draw_rect(Rect2(-8, -17, 16, 10), Color("79b9b0"))
			draw_rect(Rect2(-7, 5, 14, 4), Color("d7b77c"))
		"Door":
			draw_rect(Rect2(-18, -5, 36, 22), Color("60351e"))
			draw_rect(Rect2(-15, -5, 30, 20), Color("b9783c"))
			draw_circle(Vector2(10, 5), 2, Color("f5d37b"))
