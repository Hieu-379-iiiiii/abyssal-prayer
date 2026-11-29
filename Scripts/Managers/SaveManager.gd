
extends Node

signal save_completed(slot_id: int)
signal save_failed(slot_id: int, reason: String)
signal autosave_requested(reason: String)

const SAVE_DIRECTORY := "user://saves/"
const SLOT_COUNT := 3

var active_slot: int = -1


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(SAVE_DIRECTORY)
	)


# SLOT MANAGEMENT

func get_slot_path(slot_id: int) -> String:
	return SAVE_DIRECTORY + "slot_%02d.save" % slot_id


func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 1 and slot_id <= SLOT_COUNT


func slot_exists(slot_id: int) -> bool:
	if not is_valid_slot(slot_id):
		return false

	return FileAccess.file_exists(get_slot_path(slot_id))


func delete_slot(slot_id: int) -> void:
	if not is_valid_slot(slot_id):
		return

	var path := get_slot_path(slot_id)

	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(path)
		)

	if active_slot == slot_id:
		active_slot = -1


# SAVE / LOAD

func save_slot(slot_id: int, data: Dictionary) -> bool:
	if not is_valid_slot(slot_id):
		return false

	var save_data := data.duplicate(true)

	save_data["version"] = 1
	save_data["metadata"] = save_data.get("metadata", {})
	save_data["metadata"]["last_saved"] = Time.get_unix_time_from_system()

	var file := FileAccess.open(
		get_slot_path(slot_id),
		FileAccess.WRITE
	)

	if file == null:
		save_failed.emit(slot_id, "Could not open save file.")
		return false

	file.store_var(save_data)
	file.close()

	active_slot = slot_id

	save_completed.emit(slot_id)
	return true


func load_slot(slot_id: int, set_active: bool = true) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {}

	if not slot_exists(slot_id):
		return {}

	var file := FileAccess.open(
		get_slot_path(slot_id),
		FileAccess.READ
	)

	if file == null:
		return {}

	var data = file.get_var(false)
	file.close()

	if not data is Dictionary:
		return {}

	if data.get("version", 0) != 1:
		push_error("Unsupported save file version.")
		return {}
	if set_active:
		active_slot = slot_id
	return data


# SLOT INFORMATION

func get_slot_info(slot_id: int) -> Dictionary:
	if not slot_exists(slot_id):
		return {
			"exists": false,
			"slot_id": slot_id
		}

	var data := load_slot(slot_id, false)

	if data.is_empty():
		return {
			"exists": false,
			"slot_id": slot_id
		}

	var metadata: Dictionary = data.get("metadata", {})

	return {
		"exists": true,
		"slot_id": slot_id,
		"slot_name": metadata.get("slot_name", "Save Slot"),
		"last_saved": metadata.get("last_saved", 0),
		"playtime": metadata.get("playtime", 0.0),
		"scene": data.get("game", {}).get("scene", "")
	}


func get_all_slots() -> Array:
	var slots: Array = []

	for i in range(1, SLOT_COUNT + 1):
		slots.append(get_slot_info(i))

	return slots


# --------------------------------------------------
# AUTOSAVE REQUEST
# --------------------------------------------------

func request_autosave(reason: String = "Automatic Save") -> void:
	if active_slot == -1:
		return

	autosave_requested.emit(reason)
