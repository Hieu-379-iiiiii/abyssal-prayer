class_name Door
extends Node2D

@export_group("Destination")
@export_file("*.tscn") var target_scene_path: String = ""
@export var new_global_pos : Vector2 = Vector2.ZERO

@export_group("Transition")
@export var transition_enabled: bool = true

# Empty means every successfully completed dialogue triggers transition.
@export var transition_dialogue_ids: Array[int] = []

@onready var interaction: InteractionComponent = $InteractionComponent

var is_transitioning: bool = false


func _ready() -> void:
	interaction.interaction_completed.connect(
		_on_interaction_completed
	)


func _on_interaction_completed(stage: DialogueStage) -> void:
	if is_transitioning:
		return

	if not transition_enabled:
		return

	if stage == null:
		return

	# Check whether this particular dialogue should transition.
	if not transition_dialogue_ids.is_empty():
		if not transition_dialogue_ids.has(stage.dialogue_id):
			return

	enter_door()


func enter_door() -> void:
	if is_transitioning:
		return

	if target_scene_path.is_empty():
		push_warning("Door has no destination scene assigned!")
		return

	if not ResourceLoader.exists(target_scene_path):
		push_error(
			"Destination scene does not exist: " + target_scene_path
		)
		return

	is_transitioning = true

	# Prevent further interactions during loading.
	interaction.interaction_enabled = false
	interaction.prompt.hide()

	#print("Entering scene: ", target_scene_path)
	
	GameManager.player_global_pos = new_global_pos
	SceneLoader.load_scene(target_scene_path)
