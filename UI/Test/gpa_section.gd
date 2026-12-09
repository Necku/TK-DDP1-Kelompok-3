extends VBoxContainer


func _ready() -> void:
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	$Box/Columns/Semester/Value.text = "%.2f" % StudentData.semester_gpa
	$Box/Columns/Cumulative/Value.text = "%.2f" % StudentData.cumulative_gpa
