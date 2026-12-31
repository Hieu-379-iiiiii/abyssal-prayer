extends Control

const GAME_SCENE = "res://Scenes/Levels/Cathedral_basement.tscn"

@onready var main_menu: Control = $Control
@onready var save_slot_list: Control = $SaveSlotList
@onready var overwrite_dialog: ConfirmationDialog = $OverwriteConfirmation
@onready var continue_button: Button = $Control/HBoxContainer/VBoxContainer/Start

var pending_slot_id: int = -1


func _ready() -> void:
	save_slot_list.hide()
	overwrite_dialog.hide()
	continue_button.disabled = SaveManager.get_latest_slot_id() == -1

	save_slot_list.slot_selected.connect(_on_slot_selected)
	save_slot_list.back_pressed.connect(_on_slot_back_pressed)

	overwrite_dialog.confirmed.connect(_on_overwrite_confirmed)


# MAIN MENU

func _on_start_pressed() -> void:
	var slot_id := SaveManager.get_latest_slot_id()
	if slot_id < 0:
		return
	var data := SaveManager.load_slot(slot_id)
	var game_data: Dictionary = data.get("game", {})
	var saved_scene := str(game_data.get("scene", ""))
	if saved_scene.is_empty() or not ResourceLoader.exists(saved_scene):
		push_warning("The selected save has no valid gameplay scene.")
		return
	SaveManager.active_slot = slot_id
	GameManager.player_global_pos = game_data.get("position", Vector2.ZERO)
	SceneLoader.pending_restore_data = data
	SceneLoader.load_scene(saved_scene)


func _on_newgame_pressed() -> void:
	#debug_ui(get_tree().current_scene)

	main_menu.hide()
	save_slot_list.show()
	save_slot_list.refresh_slots()



func _on_setting_pressed() -> void:
	pass


func _on_quit_pressed() -> void:
	get_tree().quit()

# SAVE SLOT SELECTION

func _on_slot_selected(slot_id: int) -> void:
	var slot_data := SaveManager.get_slot_info(slot_id)

	pending_slot_id = slot_id

	if slot_data.get("exists", false):
		# Occupied slot: ask for confirmation.
		overwrite_dialog.title = "Overwrite Save"
		overwrite_dialog.dialog_text = (
			"Are you sure you want to overwrite Save Slot %02d?"
			% slot_id
		)

		overwrite_dialog.popup_centered()
	else:
		
		GameManager.player_global_pos = Vector2(0, -195)
		_start_new_game(slot_id)


func _on_slot_back_pressed() -> void:
	save_slot_list.hide()
	main_menu.show()


# NEW GAME

func _on_overwrite_confirmed() -> void:
	if pending_slot_id == -1:
		return

	_start_new_game(pending_slot_id)


func _start_new_game(slot_id: int) -> void:
	if not SaveManager.is_valid_slot(slot_id):
		return

	# Clear previous save data.
	SaveManager.delete_slot(slot_id)
	SaveManager.active_slot = slot_id

	# Reset story progression.
	ProgressionManager.reset_progression()
	InventoryManager.load_save_data({})
	SceneLoader.pending_restore_data.clear()
	# Start the game.
	SceneLoader.pending_new_game_dialogue = GameManager.NEW_GAME_DIALOGUE_PATH
	SceneLoader.load_scene(GAME_SCENE)
	
	

#
#func debug_ui(node: Node, depth: int = 0) -> void:
	#var indent := "  ".repeat(depth)
#
	#if node is Control:
		#var control := node as Control
		#print(
			#indent,
			#node.name,
			#" | Type: ", node.get_class(),
			#" | Size: ", control.size,
			#" | Min Size: ", control.custom_minimum_size,
			#" | Visible: ", control.visible
		#)
	#else:
		#print(indent, node.name, " | Type: ", node.get_class())
#
	#for child in node.get_children():
		#debug_ui(child, depth + 1)
