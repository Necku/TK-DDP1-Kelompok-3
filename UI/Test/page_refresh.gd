class_name PageRefresh
extends Control
## Base for pages made of sections: refresh() refreshes every section inside.


func refresh() -> void:
	_refresh_children(self)


func _refresh_children(node: Node) -> void:
	for child in node.get_children():
		if child.has_method("refresh"):
			child.call("refresh")
		else:
			_refresh_children(child)
