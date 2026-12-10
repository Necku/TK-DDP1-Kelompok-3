@tool
extends NinePatchRect
## Pixel-art progress bar. Resizes with the node.
## Set value / max_value and fill_color. Turn on show_text for an overlay.

const INSET := 6

@export var value := 50.0:
	set(v):
		value = v
		_refresh()
@export var max_value := 100.0:
	set(v):
		max_value = v
		_refresh()
@export var fill_color := Color(0.3, 0.78, 0.2, 1.0):
	set(v):
		fill_color = v
		_refresh()
@export var show_text := false:
	set(v):
		show_text = v
		_refresh()
## Leave empty to show "value / max_value".
@export var override_text := "":
	set(v):
		override_text = v
		_refresh()

func _ready() -> void:
	resized.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if not is_node_ready():
		return
	var ratio := 0.0
	if max_value > 0.0:
		ratio = clampf(value / max_value, 0.0, 1.0)
	var fill := $Fill as Control
	fill.visible = ratio > 0.0
	fill.position = Vector2(INSET, INSET)
	fill.size = Vector2(maxf(0.0, (size.x - INSET * 2.0) * ratio), maxf(0.0, size.y - INSET * 2.0))
	fill.self_modulate = fill_color
	var label := $Label as Label
	label.visible = show_text
	if override_text != "":
		label.text = override_text
	else:
		label.text = "%d / %d" % [int(value), int(max_value)]
