extends PageRefresh

signal back_requested


func _ready() -> void:
	($TopRow/BackButton as Button).pressed.connect(func(): back_requested.emit())
