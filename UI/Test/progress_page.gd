extends PageRefresh

signal compare_requested


func _ready() -> void:
	($Right/TopRow/CompareButton as Button).pressed.connect(func(): compare_requested.emit())
