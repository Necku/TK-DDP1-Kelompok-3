extends Control

signal tab_changed(index: int)
signal opened
signal closed

const TAB := preload("res://UI/Test/tab.png")
const TAB_ACTIVE := preload("res://UI/Test/tab_active.png")
const OPEN_ACTION := "open_inventory"

## If false, the menu is hidden when the game starts (the editor still shows it).
@export var start_open := false
@export var selected_tab := 0

@onready var _tabs: Array[Node] = $VBox/TabsMargin/Tabs.get_children()

func _ready() -> void:
	_ensure_input_action()
	for i in _tabs.size():
		_tabs[i].gui_input.connect(_on_tab_gui_input.bind(i))
	_select(selected_tab)
	visible = start_open

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("open_inventory"):
		toggle()

func open() -> void:
	if visible:
		return
	visible = true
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

# Registers "open_inventory" (key I) if it isn't already in your Input Map.
# If you define it in Project Settings > Input Map, that version is used instead.
func _ensure_input_action() -> void:
	if InputMap.has_action(OPEN_ACTION):
		return
	InputMap.add_action(OPEN_ACTION)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_I
	InputMap.action_add_event(OPEN_ACTION, ev)

func _on_tab_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(index)

func _select(index: int) -> void:
	selected_tab = index
	for i in _tabs.size():
		var tab := _tabs[i] as NinePatchRect
		var active := i == index
		tab.texture = TAB_ACTIVE if active else TAB
		tab.custom_minimum_size.y = 52 if active else 44
	tab_changed.emit(index)
