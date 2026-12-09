extends VBoxContainer
## One row of the achievements list: title, description, unlock date.

@export var title := "":
	set(v):
		title = v
		_refresh()
@export var description := "":
	set(v):
		description = v
		_refresh()
@export var unlocked := false:
	set(v):
		unlocked = v
		_refresh()
@export var date_text := "":
	set(v):
		date_text = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	$Content/Texts/Title.text = title
	$Content/Texts/Description.text = description
	if unlocked and date_text != "":
		$Content/DateLabel.text = "Unlocked: " + date_text
	else:
		$Content/DateLabel.text = ""
	$Content.modulate = Color(1, 1, 1, 1) if unlocked else Color(1, 1, 1, 0.55)
