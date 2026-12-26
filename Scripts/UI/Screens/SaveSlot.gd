class_name SaveSlot
extends PanelContainer

signal slot_selected(slot_id: int)

@onready var slot_title: Label = $MarginContainer/HBoxContainer/VBoxContainer/SlotTitle
@onready var slot_status: Label = $MarginContainer/HBoxContainer/VBoxContainer/SlotStatus
@onready var scene_name: Label = $MarginContainer/HBoxContainer/VBoxContainer/SceneName
@onready var last_saved: Label = $MarginContainer/HBoxContainer/VBoxContainer/LastSaved
@onready var playtime: Label = $MarginContainer/HBoxContainer/VBoxContainer/Playtime

@export var slot_id: int = 1

var is_occupied: bool = false


func _ready() -> void:
	gui_input.connect(_on_gui_input)


func setup(data: Dictionary) -> void:
	slot_id = data.get("slot_id", slot_id)
	is_occupied = data.get("exists", false)

	slot_title.text = "Save Slot %02d" % slot_id

	if not is_occupied:
		_show_empty_slot()
		return

	_show_occupied_slot(data)


func _show_empty_slot() -> void:
	slot_status.text = "Empty"
	scene_name.text = "No saved data"
	last_saved.text = ""
	playtime.text = ""


func _show_occupied_slot(data: Dictionary) -> void:
	slot_status.text = "Saved"

	scene_name.text = data.get("scene", "Unknown Scene")

	var timestamp: float = data.get("last_saved", 0)

	if timestamp > 0:
		var date = Time.get_datetime_dict_from_unix_time(
			int(timestamp)
		)

		last_saved.text = "Last saved: %04d-%02d-%02d" % [
			date.year,
			date.month,
			date.day
		]
	else:
		last_saved.text = "Last saved: Unknown"

	playtime.text = "Playtime: " + format_playtime(
		data.get("playtime", 0.0)
	)


func format_playtime(seconds: float) -> String:
	var total = int(seconds)

	@warning_ignore("integer_division")
	var hours = total / 3600
	@warning_ignore("integer_division")
	var minutes = (total % 3600) / 60
	var remaining = total % 60

	return "%02d:%02d:%02d" % [
		hours,
		minutes,
		remaining
	]


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			slot_selected.emit(slot_id)
