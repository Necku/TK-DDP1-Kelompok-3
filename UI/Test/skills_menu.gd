extends Control

signal tab_changed(index: int)
signal achievements_toggled(shown: bool)
signal opened
signal closed

const TAB := preload("res://UI/Test/tab.png")
const TAB_ACTIVE := preload("res://UI/Test/tab_active.png")
const OPEN_ACTION := "open_inventory"

## false, so that the menu is hidden when the game starts
@export var start_open := false
@export var selected_tab := 0

@onready var _tabs: Array[Node] = $VBox/TabsMargin/TabRow/Tabs.get_children()
@onready var _achievements_button: Button = $VBox/TabsMargin/TabRow/AchievementsButton
@onready var _close_button: TextureButton = $VBox/TabsMargin/TabRow/CloseButton
@onready var skills_page: Control = $VBox/Panel/Margin/SkillsPage
@onready var profile_page: Control = $VBox/Panel/Margin/ProfilePage
@onready var status_page: Control = $VBox/Panel/Margin/StatusPage
@onready var progress_page: Control = $VBox/Panel/Margin/ProgressPage
@onready var compare_page: Control = $VBox/Panel/Margin/ComparePage
@onready var achievements_page: Control = $VBox/Panel/Margin/AchievementsPage

# Page shown by each tab (the 5th tab has no page yet, so it shows nothing).
@onready var _tab_pages: Array[Control] = [skills_page, profile_page, status_page, progress_page]


func _ready() -> void:
	add_to_group("skills_menu") # lets the Open button find this menu
	for i in _tabs.size():
		var tab := _tabs[i] as Control
		# NinePatchRect ignores the mouse by default, so tabs must be told to accept clicks.
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.gui_input.connect(_on_tab_gui_input.bind(i))
	_achievements_button.toggled.connect(_on_achievements_toggled)
	_close_button.pressed.connect(close)
	progress_page.connect("compare_requested", _on_compare_requested)
	compare_page.connect("back_requested", _on_compare_back)
	_select(selected_tab)
	visible = start_open


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("open_inventory"):
		# Typing "i" in the search box must not close the menu.
		if visible and get_viewport().gui_get_focus_owner() is LineEdit:
			return
		toggle()


func open() -> void:
	if visible:
		return
	visible = true
	_refresh_visible_page()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _on_tab_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(index)


func _select(index: int) -> void:
	selected_tab = index
	_achievements_button.set_pressed_no_signal(false)
	_update_tabs(index)
	_show_page(_tab_pages[index] if index < _tab_pages.size() else null)
	tab_changed.emit(index)


func _on_achievements_toggled(on: bool) -> void:
	if on:
		_update_tabs(-1)
		_show_page(achievements_page)
	else:
		_select(selected_tab)
	achievements_toggled.emit(on)


func _on_compare_requested() -> void:
	_show_page(compare_page)


func _on_compare_back() -> void:
	_show_page(progress_page)


func _update_tabs(active_index: int) -> void:
	for i in _tabs.size():
		var tab := _tabs[i] as NinePatchRect
		var active := i == active_index
		tab.texture = TAB_ACTIVE if active else TAB
		tab.custom_minimum_size.y = 52 if active else 44
	_achievements_button.custom_minimum_size.y = 52 if _achievements_button.button_pressed else 44


func _show_page(page: Control) -> void:
	for p in [skills_page, profile_page, status_page, progress_page, compare_page, achievements_page]:
		p.visible = p == page
	if page != null and page.has_method("refresh"):
		page.call("refresh")


# Pages that show StudentData are refreshed when the menu opens.
func _refresh_visible_page() -> void:
	for p in [status_page, progress_page, compare_page]:
		if p.visible:
			p.call("refresh")
