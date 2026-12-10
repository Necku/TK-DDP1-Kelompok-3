extends Node2D
## Bedroom scene: removes the decorative wall door and builds collision for the
## real furniture tiles (the furniture TileSet has no physics layer of its own).

const TILE := 16
## Decorative door tiles on the top wall (x -3..-2, y -6..-5 on the decor layer).
const DECOR_DOOR_CELLS: Array[Vector2i] = [
	Vector2i(-3, -6), Vector2i(-2, -6), Vector2i(-3, -5), Vector2i(-2, -5),
]
## Floor rugs sit on the decor layer but must stay walkable.
const RUG_RECTS: Array[Rect2i] = [
	Rect2i(-5, 0, 3, 4), Rect2i(2, 0, 3, 4), Rect2i(-1, 1, 2, 2),
]
## Decor cells at or below this row are floor-standing furniture (rows above it
## are wall decoration and already sit inside the walls' collision).
const FURNITURE_MIN_ROW := -4

func _ready() -> void:
	_remove_top_wall_door()
	_build_furniture_collision()
	AudioManager.play_game_music()

func _decor_layer() -> TileMapLayer:
	return get_node_or_null("TileMap/Layer0/Layer1") as TileMapLayer

func _remove_top_wall_door() -> void:
	# The art has a decorative door on the top wall; the usable door is the
	# bottom placeholder in Main.tscn. Erase exactly the door's four tiles so
	# the neighbouring windows stay intact.
	var decor := _decor_layer()
	if decor == null:
		return
	for cell in DECOR_DOOR_CELLS:
		decor.erase_cell(cell)

func _is_rug_cell(cell: Vector2i) -> bool:
	for rect in RUG_RECTS:
		if rect.has_point(cell):
			return true
	return false

func _build_furniture_collision() -> void:
	var decor := _decor_layer()
	if decor == null:
		return
	var body := StaticBody2D.new()
	body.name = "FurnitureCollision"
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body)
	for cell in decor.get_used_cells():
		if cell.y < FURNITURE_MIN_ROW or _is_rug_cell(cell):
			continue
		var shape := RectangleShape2D.new()
		shape.size = Vector2(TILE, TILE)
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = to_local(decor.to_global(decor.map_to_local(cell)))
		body.add_child(collider)
