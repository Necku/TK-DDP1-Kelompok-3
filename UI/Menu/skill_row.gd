@tool
extends HBoxContainer
## One skill row: name, icon slot, segmented bar, level number.

const SEG_RED := preload("res://UI/Assets/seg_red.png")
const SEG_GOLD := preload("res://UI/Assets/seg_gold.png")
const SEG_EMPTY := preload("res://UI/Assets/seg_empty.png")

@export var skill_name := "Skill":
	set(v):
		skill_name = v
		_refresh()
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
@export_range(0, 10) var level := 0:
	set(v):
		level = v
		_refresh()
@export var segments := 10:
	set(v):
		segments = v
		_refresh()



func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	$NameLabel.text = skill_name
	$Icon.texture = icon
	$LevelLabel.text = str(level)
	var bar := $Bar
	for c in bar.get_children():
		bar.remove_child(c)
		c.queue_free()
	for i in range(1, segments + 1):
		var gold := i % 5 == 0
		var seg := NinePatchRect.new()
		if i > level:
			seg.texture = SEG_EMPTY
		else:
			seg.texture = SEG_GOLD if gold else SEG_RED
		seg.patch_margin_left = 6
		seg.patch_margin_top = 6
		seg.patch_margin_right = 6
		seg.patch_margin_bottom = 6
		seg.custom_minimum_size = Vector2(36, 33) if gold else Vector2(21, 33)
		bar.add_child(seg)
	
