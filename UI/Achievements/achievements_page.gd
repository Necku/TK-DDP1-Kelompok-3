extends VBoxContainer
## Achievements page: stats line, progress bar, filter dropdown, search and a scrolling list.
## From code:
##   achievements_page.set_achievements([{"title": "A", "description": "B", "unlocked": false, "date": ""}])
##   achievements_page.unlock("First Exam")

# 70% of the work was done by by Claude (Most code, a few logic,
# 										 debugging and documenting)

const ROW_SCENE := preload("res://UI/Achievements/achievement_row.tscn")
const TAB := preload("res://UI/Assets/tab.png")
const TAB_ACTIVE := preload("res://UI/Assets/tab_active.png")
const PLATE := preload("res://UI/Assets/plate.png")
const TEXT_COLOR := Color(0.34, 0.09, 0.05, 1.0)
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const FILTER_NAMES := ["All achievements", "Unlocked achievements", "Locked achievements"]

@export var play_time_hours := 24.5:
	set(v):
		play_time_hours = v
		_refresh_summary()
@export var recent_play_time_hours := 2.5:
	set(v):
		recent_play_time_hours = v
		_refresh_summary()

# Each entry: title, description, unlocked (bool), date (text shown when unlocked).
var achievements: Array[Dictionary] = [
	{"title": "Enrolled", "description": "Get accepted and enroll at your university.", "unlocked": true, "date": "Aug 14, 2026 08:30"},
	{"title": "First Exam", "description": "Take your first exam.", "unlocked": true, "date": "Oct 20, 2026 10:15"},
	{"title": "GPA 3.5+", "description": "Reach a GPA of 3.5 or higher.", "unlocked": false, "date": ""},
	{"title": "Join Org.", "description": "Join a student organization.", "unlocked": false, "date": ""},
	{"title": "Semester 2", "description": "Start your second semester.", "unlocked": false, "date": ""},
	{"title": "Graduate", "description": "Graduate from university.", "unlocked": false, "date": ""},
]

var _filter_mode := 0
var _query := ""

@onready var _stats_label: Label = $StatsLabel
@onready var _progress_label: Label = $ProgressBox/Margin/VBox/ProgressLabel
@onready var _progress_bar: Control = $ProgressBox/Margin/VBox/ProgressBar
@onready var _header: Label = $ControlsRow/ListHeader
@onready var _filter: OptionButton = $ControlsRow/FilterButton
@onready var _search: LineEdit = $ControlsRow/SearchEdit
@onready var _list: VBoxContainer = $Scroll/List

func _ready() -> void:
	for filter_name in FILTER_NAMES:
		_filter.add_item(filter_name)
	_filter.item_selected.connect(_on_filter_selected)
	_search.text_changed.connect(_on_search_changed)
	_style_popup()
	_refresh_summary()
	_rebuild()

func set_achievements(list: Array) -> void:
	achievements.assign(list)
	_refresh_summary()
	_rebuild()

func unlock(title: String, date_text := "") -> void:
	for a in achievements:
		if a.get("title", "") == title:
			a["unlocked"] = true
			a["date"] = date_text if date_text != "" else _now_text()
			break
	_refresh_summary()
	_rebuild()

func _now_text() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%s %d, %d %02d:%02d" % [MONTHS[d["month"] - 1], d["day"], d["year"], d["hour"], d["minute"]]

func _unlocked_count() -> int:
	var n := 0
	for a in achievements:
		if a.get("unlocked", false):
			n += 1
	return n

func _refresh_summary() -> void:
	if not is_node_ready():
		return
	var total := achievements.size()
	var unlocked := _unlocked_count()
	var pct := 0
	if total > 0:
		pct = roundi(100.0 * unlocked / total)
	_stats_label.text = "Achievements: %d / %d   |   Play time: %.1f hours - past 2 weeks: %.1f hours" % [unlocked, total, play_time_hours, recent_play_time_hours]
	_progress_label.text = "%d of %d achievements unlocked (%d%%)" % [unlocked, total, pct]
	_progress_bar.max_value = maxf(total, 1)
	_progress_bar.value = unlocked

func _rebuild() -> void:
	if not is_node_ready():
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var shown := 0
	for a in achievements:
		var is_unlocked: bool = a.get("unlocked", false)
		var a_title := str(a.get("title", ""))
		var a_desc := str(a.get("description", ""))
		if _filter_mode == 1 and not is_unlocked:
			continue
		if _filter_mode == 2 and is_unlocked:
			continue
		if _query != "" and not (a_title.to_lower().contains(_query) or a_desc.to_lower().contains(_query)):
			continue
		var row := ROW_SCENE.instantiate()
		row.title = a_title
		row.description = a_desc
		row.unlocked = is_unlocked
		row.date_text = str(a.get("date", ""))
		_list.add_child(row)
		shown += 1
	if shown == 0:
		var empty := Label.new()
		empty.text = "No achievements found."
		empty.add_theme_color_override("font_color", TEXT_COLOR)
		empty.add_theme_font_size_override("font_size", 18)
		_list.add_child(empty)
	_header.text = "%s (%d)" % [FILTER_NAMES[_filter_mode], shown]

func _on_filter_selected(index: int) -> void:
	_filter_mode = index
	_rebuild()

func _on_search_changed(new_text: String) -> void:
	_query = new_text.strip_edges().to_lower()
	_rebuild()

func _style_popup() -> void:
	var popup := _filter.get_popup()
	popup.add_theme_stylebox_override("panel", _style(PLATE, 9.0))
	popup.add_theme_stylebox_override("hover", _style(TAB_ACTIVE, 9.0))
	popup.add_theme_color_override("font_color", TEXT_COLOR)
	popup.add_theme_color_override("font_hover_color", TEXT_COLOR)
	popup.add_theme_font_size_override("font_size", 18)
	popup.add_theme_constant_override("v_separation", 8)

func _style(tex: Texture2D, margin: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	return sb
