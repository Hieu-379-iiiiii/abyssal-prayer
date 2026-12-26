extends Control

signal slot_selected(slot_id: int)
signal back_pressed

const SAVE_SLOT_SCENE = preload("res://Scenes/UI/Screens/SaveSlot.tscn")

@onready var slots_container: VBoxContainer = $Panel/MarginContainer/VBoxContainer/Slots
@onready var back_button: Button = $Panel/MarginContainer/VBoxContainer/BackButton


func _ready() -> void:
	back_button.pressed.connect(func():
		back_pressed.emit()
	)


func refresh_slots() -> void:
	for child in slots_container.get_children():
		child.queue_free()

	for slot_data in SaveManager.get_all_slots():
		var slot: SaveSlot = SAVE_SLOT_SCENE.instantiate()

		slots_container.add_child(slot)

		slot.setup(slot_data)
		slot.slot_selected.connect(_on_slot_selected)


func _on_slot_selected(slot_id: int) -> void:
	slot_selected.emit(slot_id)
