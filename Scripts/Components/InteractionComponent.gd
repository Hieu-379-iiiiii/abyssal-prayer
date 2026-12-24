class_name InteractionComponent
extends Area2D

signal interaction_completed(stage: DialogueStage)

@export_group("Interaction")
@export var object_id: String = ""
@export var interaction_enabled: bool = true

@export_group("Dialogue")
@export_file("*.json") var block_dialogue_file: String = ""
@export var dialogue_stages: Array[DialogueStage] = []

@onready var prompt: Control = $InteractionPrompt

var player_in_range: bool = false


var awaiting_completion: bool = false
var pending_stage: DialogueStage = null
var pending_completion_flags: Array[String] = []


func _ready() -> void:
	prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.dialogue_completed.connect(_on_dialogue_completed)


func _on_dialogue_started() -> void:
	prompt.hide()


func _on_dialogue_ended() -> void:
	awaiting_completion = false
	pending_completion_flags.clear()
	pending_stage = null

	if player_in_range and interaction_enabled:
		prompt.show()


func _on_dialogue_completed() -> void:
	if not awaiting_completion:
		return
		
	for flag in pending_completion_flags:
		ProgressionManager.set_flag(flag)
		
	var completed_stage := pending_stage
	
	awaiting_completion = false
	pending_completion_flags.clear()
	pending_stage = null
	
	interaction_completed.emit(completed_stage)
	
	if completed_stage != null:
		if completed_stage.consume_required_items:
			for item_id in completed_stage.required_items:
				InventoryManager.remove_item(item_id, completed_stage.required_items[item_id])
		for item_id in completed_stage.reward_items:
			InventoryManager.add_item(item_id, completed_stage.reward_items[item_id])


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = true

	if interaction_enabled and not DialogueManager.is_active:
		prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = false
	prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not interaction_enabled:
		return

	if not player_in_range:
		return

	if DialogueManager.is_active:
		return

	if event.is_action_pressed("interact"):
		start_interaction()
		get_viewport().set_input_as_handled()


func start_interaction() -> void:
	var selected_stage: DialogueStage = null

	# Find the first stage whose conditions are satisfied.
	for stage in dialogue_stages:
		if stage == null:
			continue

		if stage.can_play():
			selected_stage = stage
			break

	# No matching stage: use Dialogue 0 if available.
	if selected_stage == null:
		if block_dialogue_file.is_empty():
			print("No available dialogue for: ", object_id)
			return

		DialogueManager.start_dialogue(block_dialogue_file)
		return

	if selected_stage.dialogue_file.is_empty():
		push_warning(
            "Dialogue file missing for stage %d: %s"
			% [selected_stage.dialogue_id, object_id]
		)
		return

	pending_stage = selected_stage
	pending_completion_flags = selected_stage.completion_flags.duplicate()
	awaiting_completion = true
	
	if not DialogueManager.start_dialogue(selected_stage.dialogue_file):
		awaiting_completion = false
		pending_completion_flags.clear()


func interact() -> void:
	#print("Interacting with: ", object_id)
	start_interaction()
