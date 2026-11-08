extends Node2D

# pgrid = placement
# GridS = system
@onready var pgrid = $GridS

func _ready():
	pgrid.generate_grid()
