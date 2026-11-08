class_name GridS
extends Node2D

@export var width: int = 12
@export var height: int = 12
@export var cell_size: int = 128

# pgrid = placement
var pgrid: Dictionary = {} # Stores whatever is currently on the cell

func generateGrid():
	for x in width:
		for y in height:
			pgrid[Vector2(x, y)] = null # null cuz the space is empty
