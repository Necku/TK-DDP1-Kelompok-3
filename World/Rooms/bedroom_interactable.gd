extends Area2D
## Proximity target for bedroom interactions. The bed and door have no art in
## the room tileset yet, so they are drawn as placeholders. The computer uses
## the room's existing desk, so only a small monitor is drawn on top of it.
@export_enum("Bed", "Computer", "Door") var interaction_type: String = "Bed"

func _ready() -> void:
	add_to_group("bedroom_interactable")
	monitoring = true
	monitorable = true
	queue_redraw()

func _draw() -> void:
	match interaction_type:
		"Bed":
			draw_rect(Rect2(-22, -13, 44, 30), Color("5a2d1c"))
			draw_rect(Rect2(-19, -10, 38, 24), Color("c58b55"))
			draw_rect(Rect2(-17, -9, 13, 10), Color("f2d7a5"))
			draw_rect(Rect2(-2, -8, 19, 19), Color("9e4b35"))
			draw_rect(Rect2(-22, 13, 44, 3), Color("32180f"))
		"Computer":
			# Monitor + keyboard resting on the desk art.
			draw_rect(Rect2(-9, -15, 18, 13), Color("302b35"))
			draw_rect(Rect2(-7, -13, 14, 9), Color("79b9b0"))
			draw_rect(Rect2(-6, 1, 12, 3), Color("d7b77c"))
		"Door":
			draw_rect(Rect2(-18, -5, 36, 22), Color("60351e"))
			draw_rect(Rect2(-15, -5, 30, 20), Color("b9783c"))
			draw_circle(Vector2(10, 5), 2, Color("f5d37b"))
