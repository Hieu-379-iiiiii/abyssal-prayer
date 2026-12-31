extends Node

signal progress_changed(progress)
signal load_finished

var loading_screen : PackedScene = preload("res://Scenes/UI/Screens/LoadingScreen.tscn")
var loaded_resource: PackedScene
var scene_path: String
var progress: Array = []
var use_sub_threads : bool = false 

var pending_new_game_dialogue: String = ""
var pending_restore_data: Dictionary = {}

func _ready() -> void:
	set_process(false)

func load_scene(_scene_path: String) -> void:
	var destination_path := _scene_path
	if destination_path.begins_with("uid://"):
		destination_path = ResourceUID.get_id_path(ResourceUID.text_to_id(destination_path))
	if SceneLoader.pending_restore_data.is_empty():
		var current_scene = get_tree().current_scene
		if current_scene != null and current_scene.scene_file_path.begins_with("res://Scenes/Levels/"):
			var save_scene = destination_path if destination_path.begins_with("res://Scenes/Levels/") else ""
			var transition_data := SaveManager.build_game_data(save_scene)
			if SaveManager.is_valid_slot(SaveManager.active_slot):
				SaveManager.save_slot(SaveManager.active_slot, transition_data)
			if destination_path.begins_with("res://Scenes/Levels/"):
				SceneLoader.pending_restore_data = transition_data
	scene_path = _scene_path
	
	var new_load_screen = loading_screen.instantiate()
	add_child(new_load_screen)
	
	# Use CONNECT_ONE_SHOT so old connections don't linger
	progress_changed.connect(new_load_screen._on_progress_changed)
	load_finished.connect(new_load_screen._on_load_finished, CONNECT_ONE_SHOT)
	
	await new_load_screen.loading_screen_ready
	start_load()
	
func start_load() -> void:
	var state = ResourceLoader.load_threaded_request(scene_path, "", use_sub_threads)
	if state == OK:
		set_process(true)
		
func _process(_delta: float) -> void:
	var load_status = ResourceLoader.load_threaded_get_status(scene_path, progress)
	
	if progress.size() > 0:
		progress_changed.emit(progress[0])
	
	match load_status:
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, ResourceLoader.THREAD_LOAD_FAILED:
			set_process(false)
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			loaded_resource = ResourceLoader.load_threaded_get(scene_path)
			get_tree().change_scene_to_packed(loaded_resource)
			load_finished.emit()
			_try_start_new_game_dialogue()

func _try_start_new_game_dialogue() -> void:
	if pending_new_game_dialogue.is_empty():
		return

	var dialogue_path = pending_new_game_dialogue
	pending_new_game_dialogue = ""

	await get_tree().process_frame

	var attempts = 0
	while DialogueManager.dialogue_ui == null and attempts < 10:
		await get_tree().process_frame
		attempts += 1

	if not DialogueManager.start_dialogue(dialogue_path):
		push_warning("Failed to start New Game dialogue: " + dialogue_path)
