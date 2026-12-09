@tool
extends HBoxContainer
## A plate with a title and a line, used above each section.

@export var title := "Section":
	set(v):
		title = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	$Plate/Label.text = title
