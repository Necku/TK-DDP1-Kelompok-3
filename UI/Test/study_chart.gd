extends Control
## Weekly bar chart drawn in code. Call set_values() with hours for Mon..Sun.

const DAYS := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const BAR_COLOR := Color(0.62, 0.35, 0.9)
const BAR_DARK := Color(0.35, 0.15, 0.55)
const AXIS_COLOR := Color(0.34, 0.09, 0.05)
const GRID_COLOR := Color(0.78, 0.42, 0.12, 0.35)

var values: Array[float] = []
var max_hours := 3.0
var font_size := 14


func _ready() -> void:
	resized.connect(queue_redraw)


func set_values(v: Array) -> void:
	values.assign(v)
	var top := 3.0
	for x in values:
		top = maxf(top, ceilf(x))
	max_hours = top
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var left := 38.0
	var bottom := 22.0
	var plot := Rect2(left, 6.0, size.x - left - 4.0, size.y - bottom - 6.0)
	if plot.size.x <= 0.0 or plot.size.y <= 0.0:
		return
	for hour in range(0, int(max_hours) + 1):
		var gy := plot.end.y - plot.size.y * float(hour) / max_hours
		draw_line(Vector2(plot.position.x, gy), Vector2(plot.end.x, gy), GRID_COLOR, 2.0)
		draw_string(font, Vector2(0.0, gy + 5.0), "%dh" % hour, HORIZONTAL_ALIGNMENT_RIGHT, left - 8.0, font_size, AXIS_COLOR)
	var slot := plot.size.x / DAYS.size()
	var bar_w := slot * 0.55
	for i in DAYS.size():
		var v := values[i] if i < values.size() else 0.0
		var bar_h := plot.size.y * clampf(v / max_hours, 0.0, 1.0)
		var bx := plot.position.x + slot * i + (slot - bar_w) / 2.0
		var r := Rect2(bx, plot.end.y - bar_h, bar_w, bar_h)
		draw_rect(r, BAR_COLOR)
		draw_rect(r, BAR_DARK, false, 2.0)
		draw_string(font, Vector2(plot.position.x + slot * i, size.y - 4.0), DAYS[i], HORIZONTAL_ALIGNMENT_CENTER, slot, font_size, AXIS_COLOR)
	draw_line(plot.position, Vector2(plot.position.x, plot.end.y), AXIS_COLOR, 2.0)
	draw_line(Vector2(plot.position.x, plot.end.y), plot.end, AXIS_COLOR, 2.0)
