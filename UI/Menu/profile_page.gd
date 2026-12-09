@tool
extends HBoxContainer
## The Profile page. Change the properties below (Inspector or code) and the UI updates.
## Example from code:  skills_menu.profile_page.money = 900

@export var portrait: Texture2D:
	set(v):
		portrait = v
		_refresh()

# Variables
@export var player_name : String = "":
	set(v):
		player_name = v
		_refresh()
@export var university : String= "":
	set(v):
		university = v
		_refresh()
@export var major : String = "":
	set(v):
		major = v
		_refresh()
@export var semester := 2:
	set(v):
		semester = v
		_refresh()
@export var academic_year := "Year 1 (2026/2027)":
	set(v):
		academic_year = v
		_refresh()
@export var level := 12:
	set(v):
		level = v
		_refresh()
@export var current_exp := 3420:
	set(v):
		current_exp = v
		_refresh()
@export var exp_to_next := 4800:
	set(v):
		exp_to_next = v
		_refresh()
@export var money := 12540:
	set(v):
		money = v
		_refresh()
@export_group("Status")
@export_range(0, 100) var energy := 85:
	set(v):
		energy = v
		_refresh()
@export_range(0, 100) var hunger := 72:
	set(v):
		hunger = v
		_refresh()
@export_range(0, 100) var stress := 30:
	set(v):
		stress = v
		_refresh()

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	player_name = GameManager.character_name
	university = GameManager.university
	major = GameManager.major
	_refresh()

func _refresh() -> void:
	if not is_node_ready():
		return
	$Left/PortraitFrame/Portrait.texture = portrait
	$Left/NamePlate/NameLabel.text = player_name
	_set_line($Left/Info/UniversityLine, university)
	_set_line($Left/Info/MajorLine, major)
	_set_line($Left/Info/SemesterLine, "Semester %d" % semester)
	_set_line($Left/Info/YearLine, academic_year)
	$Right/TopRow/LevelLabel.text = "Level %d" % level
	$Right/TopRow/MoneyBox/MoneyMargin/MoneyRow/MoneyLabel.text = _commas(money)
	var exp_bar := $Right/ExpRow/ExpBar
	exp_bar.max_value = exp_to_next
	#exp_bar.value = current_exp
	exp_bar.override_text = "%s / %s" % [_commas(current_exp), _commas(exp_to_next)]
	$Right/StatusRows/Energy.value = energy
	$Right/StatusRows/Hunger.value = hunger
	$Right/StatusRows/Stress.value = stress

func _set_line(line: Node, text: String) -> void:
	var icon_node := line.get_node("Icon") as TextureRect
	icon_node.visible = icon_node.texture != null
	(line.get_node("Label") as Label).text = text

func _commas(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if n < 0 else "") + out
