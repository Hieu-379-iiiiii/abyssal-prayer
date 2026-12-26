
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

var player_in_range = false

var awaiting_completion = false
var pending_stage: DialogueStage = null
var pending_completion_flags: Array[String] = []


func _ready() -> void:
	prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.dialogue_completed.connect(_on_dialogue_completed)


# --------------------------------------------------
# Dialogue events
# --------------------------------------------------

func _on_dialogue_started() -> void:
	prompt.hide()


func _on_dialogue_ended() -> void:
	awaiting_completion = false
	pending_stage = null
	pending_completion_flags.clear()

	_update_prompt()


func _on_dialogue_completed() -> void:
	if not awaiting_completion:
		return

	var completed_stage = pending_stage

	# Apply progression flags.
	for flag in pending_completion_flags:
		ProgressionManager.set_flag(flag)

	# Clear pending state.
	awaiting_completion = false
	pending_stage = null
	pending_completion_flags.clear()

	# Notify listeners.
	interaction_completed.emit(completed_stage)

	# Apply stage rewards and costs.
	if completed_stage == null:
		return

	_apply_stage_items(completed_stage)


func _apply_stage_items(stage: DialogueStage) -> void:
	if stage.consume_required_items:
		for item_id in stage.required_items:
			InventoryManager.remove_item(
				item_id,
				stage.required_items[item_id]
			)

	for item_id in stage.reward_items:
		InventoryManager.add_item(
			item_id,
			stage.reward_items[item_id]
		)


# --------------------------------------------------
# Player detection
# --------------------------------------------------

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = true
	_update_prompt()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_in_range = false
	prompt.hide()


func _update_prompt() -> void:
	var should_show = (
		player_in_range
		and interaction_enabled
		and not DialogueManager.is_active
	)

	prompt.visible = should_show


# --------------------------------------------------
# Input
# --------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return

	if not interaction_enabled or not player_in_range:
		return

	if DialogueManager.is_active:
		return

	start_interaction()
	get_viewport().set_input_as_handled()



# Interaction


func start_interaction() -> void:
	var stage = _get_available_stage()

	# No available stage: play fallback dialogue.
	if stage == null:
		_start_block_dialogue()
		return

	# Validate dialogue file.
	if stage.dialogue_file.is_empty():
		push_warning(
			"Missing dialogue file for stage %d: %s"
			% [stage.dialogue_id, object_id]
		)
		return

	# Prepare completion data.
	pending_stage = stage
	pending_completion_flags = stage.completion_flags.duplicate()
	awaiting_completion = true

	# Start dialogue.
	if not DialogueManager.start_dialogue(stage.dialogue_file):
		_clear_pending_interaction()


func _get_available_stage() -> DialogueStage:
	for stage in dialogue_stages:
		if stage != null and stage.can_play():
			return stage

	return null


func _start_block_dialogue() -> void:
	if block_dialogue_file.is_empty():
		print("No available dialogue for: ", object_id)
		return

	DialogueManager.start_dialogue(block_dialogue_file)


func _clear_pending_interaction() -> void:
	awaiting_completion = false
	pending_stage = null
	pending_completion_flags.clear()


func interact() -> void:
	start_interaction()
