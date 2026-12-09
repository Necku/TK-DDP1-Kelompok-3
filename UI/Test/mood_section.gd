extends VBoxContainer


func _ready() -> void:
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	var mood_max := maxf(StudentData.mood_max, 1)
	var ratio := StudentData.mood / mood_max
	var bar := $Row/Bar
	bar.max_value = mood_max
	bar.value = StudentData.mood
	if ratio >= 0.6:
		bar.fill_color = Color(0.3, 0.78, 0.2)
	elif ratio >= 0.3:
		bar.fill_color = Color(0.98, 0.78, 0.1)
	else:
		bar.fill_color = Color(0.9, 0.25, 0.25)
	$Row/ValueLabel.text = "%d / %d" % [StudentData.mood, StudentData.mood_max]
	$NotePanel/NoteLabel.text = StudentData.mood_note
