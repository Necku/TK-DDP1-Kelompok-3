extends VBoxContainer

@export var chart_height := 130

@onready var _week: Label = $TopRow/WeekLabel
@onready var _chart: Control = $Chart


func _ready() -> void:
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	_chart.custom_minimum_size.y = chart_height
	_chart.set_values(StudentData.study_hours)
	var total := 0.0
	for h in StudentData.study_hours:
		total += h
	var whole := int(total)
	var minutes := roundi((total - whole) * 60.0)
	if minutes >= 60:
		whole += 1
		minutes = 0
	_week.text = "This Week:  %dh %02dm" % [whole, minutes]
