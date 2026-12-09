extends VBoxContainer

@onready var _date_label: Label = $NavRow/DateLabel
@onready var _events: VBoxContainer = $Events
@onready var _legend: HBoxContainer = $Legend


func _ready() -> void:
	($NavRow/PrevButton as Button).pressed.connect(_step.bind(-1))
	($NavRow/NextButton as Button).pressed.connect(_step.bind(1))
	_legend.add_theme_constant_override("separation", 12)
	for type_name in StudentData.EVENT_COLORS:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.add_child(UIKit.dot(StudentData.EVENT_COLORS[type_name], 14))
		item.add_child(UIKit.label(str(type_name).capitalize(), 14, UIKit.TEXT_DIM))
		_legend.add_child(item)
	refresh()


func _step(delta: int) -> void:
	if StudentData.calendar.is_empty():
		return
	StudentData.calendar_index = clampi(StudentData.calendar_index + delta, 0, StudentData.calendar.size() - 1)
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	UIKit.clear(_events)
	if StudentData.calendar.is_empty():
		_date_label.text = "No schedule"
		return
	StudentData.calendar_index = clampi(StudentData.calendar_index, 0, StudentData.calendar.size() - 1)
	var day: Dictionary = StudentData.calendar[StudentData.calendar_index]
	_date_label.text = day["label"]
	var events: Array = day["events"]
	if events.is_empty():
		_events.add_child(UIKit.label("Nothing scheduled.", 16, UIKit.TEXT_DIM))
	for e in events:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var time_label := UIKit.label(e["time"], 16, UIKit.TEXT_DIM)
		time_label.custom_minimum_size = Vector2(56, 0)
		row.add_child(time_label)
		row.add_child(UIKit.dot(StudentData.EVENT_COLORS.get(e["type"], UIKit.TEXT_DIM), 16))
		var title_label := UIKit.label(e["title"], 18)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title_label)
		_events.add_child(row)
		_events.add_child(UIKit.line())
