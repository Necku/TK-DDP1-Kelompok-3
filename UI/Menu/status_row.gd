@tool
extends HBoxContainer
## One status line: icon, name, bar, "value / max".

@export var status_name := "Energy":
	set(v):
		status_name = v
		_refresh()
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
@export var value := 100.0:
	set(v):
		value = v
		_refresh()
@export var max_value := 100.0:
	set(v):
		max_value = v
		_refresh()
@export var bar_color := Color(0.3, 0.78, 0.2, 1.0):
	set(v):
		bar_color = v
		_refresh()
		
func _ready() -> void:
	_refresh()

func _refresh() -> void:
	if not is_node_ready():
		return
	$NameLabel.text = status_name
	$Icon.texture = icon
	$Icon.visible = icon != null
	$ValueLabel.text = "%d / %d" % [int(value), int(max_value)]
	var bar := $Bar
	bar.max_value = max_value
	bar.value = value
	bar.fill_color = bar_color
