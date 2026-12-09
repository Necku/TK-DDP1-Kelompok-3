extends VBoxContainer
## A titled list showing one kind of data from StudentData.
## kind: knowledge, quizzes, deadlines, grades or results.

const KP_ROW := preload("res://UI/Test/status_row.tscn")
const RESULT_COLUMNS := [2.2, 2.0, 1.6, 1.2]
const RESULT_COLORS := {
	"Quiz": Color(0.25, 0.55, 0.95),
	"Assignment": Color(0.3, 0.75, 0.3),
	"Midterm": Color(0.65, 0.35, 0.9),
}

@export_enum("knowledge", "quizzes", "deadlines", "grades", "results") var kind := "knowledge"
@export var title := "Knowledge Points"
## Smaller rows, used in the compare view.
@export var compact := false

@onready var _header: Node = $Header
@onready var _rows: VBoxContainer = $Rows


func _ready() -> void:
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	_header.title = title
	UIKit.clear(_rows)
	_rows.add_theme_constant_override("separation", 0 if compact else 2)
	match kind:
		"knowledge":
			_build_knowledge()
		"quizzes":
			_build_quizzes()
		"deadlines":
			_build_deadlines()
		"grades":
			_build_grades()
		"results":
			_build_results()


func _fs(n: int) -> int:
	return n - 2 if compact else n


func _build_knowledge() -> void:
	for s in StudentData.subjects:
		var row := KP_ROW.instantiate()
		row.status_name = s["name"]
		row.value = s["kp"]
		row.max_value = s["kp_max"]
		row.bar_color = s["color"]
		row.font_size = _fs(18)
		row.name_width = 130
		row.value_width = 76
		row.bar_height = 20 if compact else 24
		_rows.add_child(row)


func _build_quizzes() -> void:
	var total := 0
	for q in StudentData.quizzes:
		total += int(q["required_kp"])
		_add_list_row(q["title"], "Required: %d KP" % q["required_kp"], q["date"], Color(0.85, 0.2, 0.2))
	if not StudentData.quizzes.is_empty():
		_rows.add_child(UIKit.label("Total required: %d KP" % total, _fs(18), UIKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT))


func _build_deadlines() -> void:
	for d in StudentData.deadlines:
		_add_list_row(d["title"], "", d["date"], UIKit.TEXT)


func _build_grades() -> void:
	for s in StudentData.subjects:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name_label := UIKit.label(s["name"], _fs(18))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(UIKit.badge(s["grade"], UIKit.grade_color(s["grade"]), _fs(18)))
		var pct := UIKit.label("%.1f%%" % s["percent"], _fs(18), UIKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		pct.custom_minimum_size = Vector2(80, 0)
		row.add_child(pct)
		_rows.add_child(row)
		if not compact:
			_rows.add_child(UIKit.line())


func _build_results() -> void:
	_add_table_row(["Type", "Subject", "Score", "Date"], UIKit.TEXT_DIM, Color(0, 0, 0, 0))
	_rows.add_child(UIKit.line())
	for r in StudentData.results:
		var dot_color: Color = RESULT_COLORS.get(r["type"], UIKit.TEXT_DIM)
		var score := "%d / %d" % [r["score"], r["max"]]
		_add_table_row([r["type"], r["subject"], score, r["date"]], UIKit.TEXT, dot_color)
		_rows.add_child(UIKit.line())


func _add_list_row(title_text: String, sub: String, right: String, right_color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UIKit.label(title_text, _fs(18)))
	if sub != "":
		texts.add_child(UIKit.label(sub, _fs(14), UIKit.TEXT_DIM))
	row.add_child(texts)
	var right_label := UIKit.label(right, _fs(18), right_color, HORIZONTAL_ALIGNMENT_RIGHT)
	right_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right_label)
	_rows.add_child(row)
	_rows.add_child(UIKit.line())


func _add_table_row(cells: Array, text_color: Color, dot_color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 28)
	for i in cells.size():
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_stretch_ratio = RESULT_COLUMNS[i]
		if i == 0 and dot_color.a > 0.0:
			cell.add_child(UIKit.dot(dot_color, 14))
		cell.add_child(UIKit.label(str(cells[i]), 16, text_color))
		row.add_child(cell)
	_rows.add_child(row)
