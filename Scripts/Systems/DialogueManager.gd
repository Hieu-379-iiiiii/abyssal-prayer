extends Node

signal dialogue_started
signal dialogue_ended
signal dialogue_completed
signal line_changed(line: Dictionary)
signal player_control_changed(locked: bool)

var is_active: bool = false

var dialogue_data: Array = []
var current_line_index: int = 0

var dialogue_ui: DialogueUI = null


func register_ui(ui: DialogueUI) -> void:
	dialogue_ui = ui


func start_dialogue(file_path: String) -> bool:
	if is_active:
		return false

	if dialogue_ui == null:
		push_warning("DialogueUI is not registered!")
		return false

	if not FileAccess.file_exists(file_path):
		push_error("Dialogue file not found: " + file_path)
		return false

	var file := FileAccess.open(file_path, FileAccess.READ)

	if file == null:
		push_error("Could not open dialogue file: " + file_path)
		return false

	var json := JSON.new()
	var error := json.parse(file.get_as_text())

	if error != OK:
		push_error(
			"JSON Error in %s at line %d: %s" % [
				file_path,
				json.get_error_line(),
				json.get_error_message()
			]
		)
		return false

	var data = json.data

	if not data is Dictionary:
		push_error("Dialogue JSON must contain an object.")
		return false
		
	if not data.has("lines") or not data["lines"] is Array:
		push_error("Dialogue JSON must contain a lines array.")
		return false

	if data["lines"].is_empty():
		push_warning("Dialogue contains no lines: " + file_path)
		return false

	for line in data["lines"]:
		if not line is Dictionary:
			push_error("Invalid dialogue line in: " + file_path)
			return false

		if not line.has("text"):
			push_error("Dialogue line is missing text in: " + file_path)
			return false

	dialogue_data = data["lines"]
	current_line_index = 0
	is_active = true

	player_control_changed.emit(true)

	dialogue_started.emit()
	display_current_line()
	
	return true


func display_current_line() -> void:
	if current_line_index >= dialogue_data.size():
		end_dialogue(true)
		return

	var line: Dictionary = dialogue_data[current_line_index]

	dialogue_ui.show_line(line)
	line_changed.emit(line)


func advance_dialogue() -> void:
	if not is_active:
		return

	if dialogue_ui.is_typing:
		dialogue_ui.skip_typing()
		return

	current_line_index += 1
	display_current_line()


func skip_typing() -> void:
	if not is_active:
		return

	dialogue_ui.skip_typing()


func end_dialogue(completed: bool = false) -> void:
	if not is_active:
		return
	
	is_active = false
	
	dialogue_data.clear()
	current_line_index = 0
	
	dialogue_ui.hide_dialogue()
	
	
	if completed:
		dialogue_completed.emit()
		
	dialogue_ended.emit()
	
	await get_tree().create_timer(0.2).timeout
	player_control_changed.emit(false)
