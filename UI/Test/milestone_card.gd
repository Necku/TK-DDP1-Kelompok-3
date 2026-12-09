@tool
extends NinePatchRect
## One achievement / milestone card.

const PLATE := preload("res://UI/Test/plate.png")
const PLATE_DONE := preload("res://UI/Test/plate_done.png")
const CHECK_ON := preload("res://UI/Test/check_on.png")
const CHECK_OFF := preload("res://UI/Test/check_off.png")

@export var title := "Milestone":
	set(v):
		title = v
		_refresh()
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
@export var done := false:
	set(v):
		done = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	texture = PLATE_DONE if done else PLATE
	$Margin/VBox/Icon.texture = icon
	$Margin/VBox/Icon.visible = icon != null
	$Margin/VBox/Title.text = title
	$Margin/VBox/Check.texture = CHECK_ON if done else CHECK_OFF
