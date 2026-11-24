class_name GridS
extends Node2D

@export var width: int = 12
@export var height: int = 12
@export var cell_size: int = 64

#region Debug stuff (temporary, for reference)
@export var show_debug: bool = true
var debug_container: Node2D
# Create debug visuals for one cell
func create_debug_cell(cell: Vector2i):
	if debug_container == null:
		debug_container = Node2D.new()
		debug_container.name = "DebugGrid"
		add_child(debug_container)

	var rect = ReferenceRect.new()
	rect.position = cell_to_position(cell)
	rect.size = Vector2(cell_size, cell_size)
	rect.editor_only = false
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_container.add_child(rect)

	var label = Label.new()
	label.position = cell_to_position(cell)
	label.text = str(cell)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_container.add_child(label)
#endregion

@export var tile_map: TileMapLayer

# Grid data (pgrid = placement)
var pgrid: Dictionary = {}

# Mouse interaction (Mainly for future feature)
var hovered_cell: Vector2i
var hovered_object = null

func _ready():
	generate_grid()

func generate_grid():
	pgrid.clear()
	
	for x in width:
		for y in height:
			pgrid[Vector2i(x, y)] = null
			
			##region continuation for the debug (test) stuff
			#var cell := Vector2i(x, y)
			#if show_debug:
				#create_debug_cell(cell)
			##endregion

# Translates the mouse's location into a grid coordinate
func get_cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(
		floori(pos.x / cell_size),
		floori(pos.y / cell_size)
	)

# Translates a grid coordinate into a position
func cell_to_position(cell: Vector2i) -> Vector2:
	return Vector2(cell * cell_size)

# Check if a cell has someting
func is_cell_occupied(cell: Vector2i) -> bool:
	return pgrid.get(cell) != null

# Check if a cell is inside a grid
func is_cell_valid(cell: Vector2i) -> bool:
	return (
		cell.x >= 0 and cell.x < width
		and cell.y >= 0 and cell.y < height
	)

##region future stuff
### Update mouse interaction
#func update_hover():
	#var mouse_pos = tile_map.to_local(get_global_mouse_position())
	#var new_cell = get_cell_at(mouse_pos)
	#if new_cell == hovered_cell:
		#return
	#hovered_cell = new_cell
	#hovered_object = pgrid.get(hovered_cell)
#
	#update_display()
#
#func update_display():
	#if not is_cell_valid(hovered_cell):
		#return
		#
	###obv not print, it's just for ref
	#if hovered_object == null:
		#print("Empty cell: ", hovered_cell)
	#else:
		#print("Occupied: ", hovered_cell)
		#print("Object: ", hovered_object.building_name) 
#
#func _process(_delta):
	#update_hover()
##endregion

# 
